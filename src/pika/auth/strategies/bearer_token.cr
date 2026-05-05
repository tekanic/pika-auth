module Pika
  module Auth
    module Strategies
      # Bearer token authentication.
      # Reads the token from the Authorization header: `Authorization: Bearer <token>`
      # The validator block receives the raw token string and must return true to allow the request.
      class BearerToken < Strategy
        def initialize(@validator : Proc(String, Bool))
        end

        def credentials(env : HTTP::Server::Context) : String?
          header = env.request.headers["Authorization"]?
          return nil unless header && header.starts_with?("Bearer ")
          header[7..]
        end

        def authenticate!(env : HTTP::Server::Context) : Nil
          token = credentials(env)
          raise Pika::UnauthorizedError.new unless token && @validator.call(token)
        end
      end
    end
  end
end
