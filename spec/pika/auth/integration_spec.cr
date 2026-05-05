require "../../spec_helper"

# Integration specs: Pika::Auth.check! routing logic

describe "Pika::Auth.check!" do
  # Reset shared state between each spec
  before_each do
    Pika::Auth::STRATEGIES.clear
    Pika::Auth::PUBLIC_PATHS.clear
    Pika::Auth::PATH_STRATEGIES.clear
  end

  it "passes when no default strategy is set" do
    env = build_context(path: "/anything")
    Pika::Auth.check!(env, nil)  # must not raise
  end

  it "runs the default strategy on unmatched paths" do
    Pika::Auth.register(:bearer, Pika::Auth::Strategies::BearerToken.new(->(t : String) { t == "tok" }))
    env = build_context(path: "/protected")
    expect_raises(Pika::UnauthorizedError) { Pika::Auth.check!(env, :bearer) }
  end

  it "skips auth for registered public paths" do
    Pika::Auth.register(:bearer, Pika::Auth::Strategies::BearerToken.new(->(t : String) { t == "tok" }))
    Pika::Auth::PUBLIC_PATHS << "/health"
    env = build_context(path: "/health")
    Pika::Auth.check!(env, :bearer)  # must not raise
  end

  it "skips auth for sub-paths of public paths" do
    Pika::Auth.register(:bearer, Pika::Auth::Strategies::BearerToken.new(->(t : String) { t == "tok" }))
    Pika::Auth::PUBLIC_PATHS << "/public"
    env = build_context(path: "/public/docs")
    Pika::Auth.check!(env, :bearer)  # must not raise
  end

  it "uses the per-path strategy override instead of the default" do
    Pika::Auth.register(:bearer, Pika::Auth::Strategies::BearerToken.new(->(t : String) { false }))
    Pika::Auth.register(:key, Pika::Auth::Strategies::ApiKey.new(->(k : String) { k == "good" }))
    Pika::Auth::PATH_STRATEGIES["/admin"] = :key

    # Valid API key — should pass even though bearer default always fails
    headers = HTTP::Headers{"X-API-Key" => "good"}
    env = build_context(path: "/admin", headers: headers)
    Pika::Auth.check!(env, :bearer)  # must not raise

    # No key — should fail with the key strategy
    env2 = build_context(path: "/admin")
    expect_raises(Pika::UnauthorizedError) { Pika::Auth.check!(env2, :bearer) }
  end

  it "raises when the strategy name is registered but the instance is missing" do
    env = build_context(path: "/protected")
    expect_raises(Pika::UnauthorizedError) { Pika::Auth.check!(env, :missing) }
  end
end
