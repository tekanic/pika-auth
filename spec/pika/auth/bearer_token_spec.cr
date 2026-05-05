require "../../spec_helper"

describe Pika::Auth::Strategies::BearerToken do
  validator = ->(token : String) { token == "secret" }
  strategy = Pika::Auth::Strategies::BearerToken.new(validator)

  describe "#credentials" do
    it "extracts the token from a valid Authorization header" do
      headers = HTTP::Headers{"Authorization" => "Bearer secret"}
      env = build_context(headers: headers)
      strategy.credentials(env).should eq("secret")
    end

    it "returns nil when the header is absent" do
      env = build_context
      strategy.credentials(env).should be_nil
    end

    it "returns nil when the scheme is not Bearer" do
      headers = HTTP::Headers{"Authorization" => "Basic dXNlcjpwYXNz"}
      env = build_context(headers: headers)
      strategy.credentials(env).should be_nil
    end

    it "returns an empty string for 'Bearer '" do
      headers = HTTP::Headers{"Authorization" => "Bearer "}
      env = build_context(headers: headers)
      strategy.credentials(env).should eq("")
    end
  end

  describe "#authenticate!" do
    it "passes for a valid token" do
      headers = HTTP::Headers{"Authorization" => "Bearer secret"}
      env = build_context(headers: headers)
      strategy.authenticate!(env)  # must not raise
    end

    it "raises UnauthorizedError for an invalid token" do
      headers = HTTP::Headers{"Authorization" => "Bearer wrong"}
      env = build_context(headers: headers)
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "raises UnauthorizedError when the header is absent" do
      env = build_context
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end
  end
end
