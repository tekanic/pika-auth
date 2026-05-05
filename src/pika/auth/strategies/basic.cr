module Pika
  module Auth
    module Strategies
      # HTTP Basic authentication.
      # Reads credentials from the Authorization header: `Authorization: Basic <base64(user:pass)>`
      # The validator block receives the username and password and must return true to allow the request.
      class Basic < Strategy
        def initialize(@validator : Proc(String, String, Bool))
        end

        def credentials(env : HTTP::Server::Context) : String?
          header = env.request.headers["Authorization"]?
          return nil unless header && header.starts_with?("Basic ")
          header[6..]
        end

        def authenticate!(env : HTTP::Server::Context) : Nil
          encoded = credentials(env)
          unless encoded
            raise Pika::UnauthorizedError.new
          end
          decoded = Base64.decode_string(encoded) rescue nil
          unless decoded && decoded.includes?(":")
            raise Pika::UnauthorizedError.new
          end
          sep = decoded.index(":").not_nil!
          username = decoded[0...sep]
          password = decoded[(sep + 1)..]
          raise Pika::UnauthorizedError.new unless @validator.call(username, password)
        end
      end
    end
  end
end
