require "../../spec_helper"

describe Pika::Auth::Strategies::ApiKey do
  validator = ->(key : String) { key == "mykey" }

  describe "#credentials (header mode)" do
    strategy = Pika::Auth::Strategies::ApiKey.new(validator)

    it "reads the key from the default X-API-Key header" do
      headers = HTTP::Headers{"X-API-Key" => "mykey"}
      env = build_context(headers: headers)
      strategy.credentials(env).should eq("mykey")
    end

    it "returns nil when the header is absent" do
      env = build_context
      strategy.credentials(env).should be_nil
    end
  end

  describe "#credentials (query param mode)" do
    strategy = Pika::Auth::Strategies::ApiKey.new(validator, header: nil, query_param: "api_key")

    it "reads the key from the query parameter" do
      env = build_context(path: "/resource", query: "api_key=mykey")
      strategy.credentials(env).should eq("mykey")
    end

    it "returns nil when the query param is absent" do
      env = build_context(path: "/resource")
      strategy.credentials(env).should be_nil
    end
  end

  describe "#credentials (header takes priority)" do
    strategy = Pika::Auth::Strategies::ApiKey.new(validator, header: "X-API-Key", query_param: "api_key")

    it "prefers the header value over the query param" do
      headers = HTTP::Headers{"X-API-Key" => "mykey"}
      env = build_context(path: "/resource", headers: headers, query: "api_key=other")
      strategy.credentials(env).should eq("mykey")
    end

    it "falls back to the query param when header is absent" do
      env = build_context(path: "/resource", query: "api_key=mykey")
      strategy.credentials(env).should eq("mykey")
    end
  end

  describe "#authenticate!" do
    strategy = Pika::Auth::Strategies::ApiKey.new(validator)

    it "passes for a valid key" do
      headers = HTTP::Headers{"X-API-Key" => "mykey"}
      env = build_context(headers: headers)
      strategy.authenticate!(env)  # must not raise
    end

    it "raises UnauthorizedError for an invalid key" do
      headers = HTTP::Headers{"X-API-Key" => "bad"}
      env = build_context(headers: headers)
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end

    it "raises UnauthorizedError when no key is provided" do
      env = build_context
      expect_raises(Pika::UnauthorizedError) { strategy.authenticate!(env) }
    end
  end
end
