require "../../spec_helper"

private def b64(value : String) : String
  Base64.strict_encode(value)
end

describe Pika::Auth::Strategies::Basic do
  validator = ->(u : String, p : String) { u == "admin" && p == "pass" }
  strategy = Pika::Auth::Strategies::Basic.new(validator)

  describe "#credentials" do
    it "returns the raw base64 payload from a valid header" do
      encoded = b64("admin:pass")
      headers = HTTP::Headers{"Authorization" => "Basic #{encoded}"}
      env = build_context(headers: headers)
      strategy.credentials(env).should eq(encoded)
    end

    it "returns nil when the header is absent" do
      env = build_context
      strategy.credentials(env).should be_nil
    end

    it "returns nil when the scheme is not Basic" do
      headers = HTTP::Headers{"Authorization" => "Bearer token"}
      env = build_context(headers: headers)
      strategy.credentials(env).should be_nil
    end
  end

  describe "#authenticate!" do
    it "passes for valid credentials" do
      headers = HTTP::Headers{"Authorization" => "Basic #{b64("admin:pass")}"}
      env = build_context(headers: headers)
      strategy.authenticate!(env)  # must not raise
    end

    it "raises UnauthorizedError for wrong password" do
      headers = HTTP::Headers{"Authorization" => "Basic #{b64("admin:wrong")}"}
      env = build_context(headers: headers)
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "raises UnauthorizedError for wrong username" do
      headers = HTTP::Headers{"Authorization" => "Basic #{b64("user:pass")}"}
      env = build_context(headers: headers)
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "raises UnauthorizedError when the header is absent" do
      env = build_context
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "raises UnauthorizedError for malformed base64" do
      headers = HTTP::Headers{"Authorization" => "Basic not-valid-base64!!!"}
      env = build_context(headers: headers)
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "handles passwords that contain colons" do
      headers = HTTP::Headers{"Authorization" => "Basic #{b64("admin:p:a:s:s")}"}
      env = build_context(headers: headers)
      validator2 = ->(u : String, p : String) { u == "admin" && p == "p:a:s:s" }
      strategy2 = Pika::Auth::Strategies::Basic.new(validator2)
      strategy2.authenticate!(env)  # must not raise
    end
  end
end
