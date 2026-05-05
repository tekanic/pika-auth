require "spec"
require "../src/pika-auth"

# Minimal helper to build a fake HTTP::Server::Context for specs.
def build_context(
  method : String = "GET",
  path : String = "/",
  headers : HTTP::Headers = HTTP::Headers.new,
  query : String = ""
) : HTTP::Server::Context
  uri = URI.parse("http://localhost#{path}#{query.empty? ? "" : "?#{query}"}")
  request = HTTP::Request.new(method, "#{path}#{query.empty? ? "" : "?#{query}"}", headers)
  response = HTTP::Server::Response.new(IO::Memory.new)
  HTTP::Server::Context.new(request, response)
end
