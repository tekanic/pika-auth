require "./auth/strategy"
require "./auth/strategies/bearer_token"
require "./auth/strategies/api_key"
require "./auth/strategies/basic"

module Pika
  module Auth
    # Registry: strategy_name => Strategy instance
    STRATEGIES = {} of Symbol => Pika::Auth::Strategy

    # Paths that bypass auth entirely (public_resource)
    PUBLIC_PATHS = [] of String

    # Per-path strategy overrides: path_prefix => strategy_name
    PATH_STRATEGIES = {} of String => Symbol

    # Register a named strategy instance.
    def self.register(name : Symbol, strategy : Pika::Auth::Strategy)
      STRATEGIES[name] = strategy
    end

    # Authenticate the request against the applicable strategy.
    # Call this from Pika's before hook.
    def self.check!(env : HTTP::Server::Context, default : Symbol?) : Nil
      path = env.request.path

      # Public paths skip all auth
      return if PUBLIC_PATHS.any? { |p| path == p || path.starts_with?("#{p}/") }

      # Resolve which strategy to use
      strategy_name = PATH_STRATEGIES
        .select { |prefix, _| path == prefix || path.starts_with?("#{prefix}/") }
        .min_by? { |prefix, _| -prefix.size }
        .try(&.[1]) || default

      return unless strategy_name

      strategy = STRATEGIES[strategy_name]?
      raise Pika::UnauthorizedError.new("Unknown auth strategy: #{strategy_name}") unless strategy

      strategy.authenticate!(env)
    end

    macro included
      # Class-level default strategy name (nil = no auth)
      @@_pika_auth_default : Symbol? = nil

      # Set the class-level default authentication strategy.
      #
      #   auth :bearer do |token|
      #     token == ENV["API_TOKEN"]
      #   end
      macro auth(name, &block)
        \{% raise "auth block is required" unless block %}
        \{% strategy_type = name.id.camelcase %}
        \{% if strategy_type.id == "Bearer" %}
          \{% strategy_type = "BearerToken" %}
        \{% end %}
        Pika::Auth.register(
          :\{{ name }},
          Pika::Auth::Strategies::\{{ strategy_type.id }}.new(->(
            \{% if strategy_type.id == "Basic" %}
              __u : String, __p : String
            \{% else %}
              __cred : String
            \{% end %}
          ) {
            \{% if strategy_type.id == "Basic" %}
              __u = __u; __p = __p
              \{{ block.body }}
            \{% else %}
              __cred = __cred
              \{{ block.body }}
            \{% end %}
          })
        )
        @@_pika_auth_default = :\{{ name }}
      end

      # Declare a resource that requires no authentication.
      # Wraps the standard `resource` macro and registers the path as public.
      macro public_resource(name, &block)
        \{% path = "/#{name}" %}
        Pika::Auth::PUBLIC_PATHS << \{{ path }}
        resource(\{{ name }}) \{{ block }}
      end

      # Override the auth strategy for a specific resource.
      #
      #   resource_auth :admin, :bearer do |token|
      #     AdminToken.valid?(token)
      #   end
      macro resource_auth(name, strategy, &block)
        \{% raise "resource_auth block is required" unless block %}
        \{% strategy_type = strategy.id.camelcase %}
        \{% if strategy_type.id == "Bearer" %}
          \{% strategy_type = "BearerToken" %}
        \{% end %}
        \{% override_name = "__auth_#{name}_#{strategy}".id %}
        Pika::Auth.register(
          :\{{ override_name }},
          Pika::Auth::Strategies::\{{ strategy_type.id }}.new(->(
            \{% if strategy_type.id == "Basic" %}
              __u : String, __p : String
            \{% else %}
              __cred : String
            \{% end %}
          ) {
            \{% if strategy_type.id == "Basic" %}
              __u = __u; __p = __p
              \{{ block.body }}
            \{% else %}
              __cred = __cred
              \{{ block.body }}
            \{% end %}
          })
        )
        Pika::Auth::PATH_STRATEGIES["/\{{ name }}"] = :\{{ override_name }}
        resource(\{{ name }}) \{{ block.body }}
      end

      before do |env|
        Pika::Auth.check!(env, @@_pika_auth_default)
      end
    end
  end
end
