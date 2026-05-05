module Pika
  module Auth
    module Strategies
      # API key authentication.
      # Reads the key from a request header and/or a query parameter.
      # If both are configured, the header is checked first.
      # The validator block receives the raw key string and must return true to allow the request.
      class ApiKey < Strategy
        def initialize(
          @validator : Proc(String, Bool),
          @header : String? = "X-API-Key",
          @query_param : String? = nil
        )
        end

        def credentials(env : HTTP::Server::Context) : String?
          if h = @header
            value = env.request.headers[h]?
            return value if value
          end
          if q = @query_param
            env.request.query_params[q]?
          end
        end

        def authenticate!(env : HTTP::Server::Context) : Nil
          key = credentials(env)
          raise Pika::UnauthorizedError.new unless key && @validator.call(key)
        end
      end
    end
  end
end
