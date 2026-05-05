module Pika
  module Auth
    # Abstract base class for all authentication strategies.
    # Subclasses implement `authenticate!` which raises Pika::UnauthorizedError on failure.
    abstract class Strategy
      # Extract the credential from the request (token, key, decoded basic string, etc.).
      # Returns nil if the credential is absent.
      abstract def credentials(env : HTTP::Server::Context) : String?

      # Authenticate the request. Raises Pika::UnauthorizedError if auth fails.
      abstract def authenticate!(env : HTTP::Server::Context) : Nil
    end
  end
end
