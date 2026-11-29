# frozen_string_literal: true

# The static-path body-key aliases let the SPA keep the opaque capability out
# of CDN-logged request paths. These examples exercise them against the real
# app (Rack + Redis DB 15 via spec_helper), not a stub of the HTTP surface.
RSpec.describe "Body-key aliases (static-path POSTs)" do
  ALIAS_JSON_HEADERS = { "CONTENT_TYPE" => "application/json" }.freeze
  # Cookie-authenticated aliases need a same-origin proof; the base URL is set
  # to example.org by with_env below, matching requests_spec.rb.
  REQ_HEADERS = {
    "CONTENT_TYPE" => "application/json",
    "HTTP_ORIGIN" => "http://example.org"
  }.freeze
  ALIAS_PASSWORD = "correct horse battery alias"

  let(:unknown_key) { "unknown-key-alias-000000000000" }

  def post_json(path, body, headers = ALIAS_JSON_HEADERS)
    post path, JSON.generate(body), headers
  end

  def create_guest_secret(secret:, passphrase: nil)
    body = { secret: secret, ttl: 1800 }
    body[:passphrase] = passphrase if passphrase
    post_json("/api/v3/guest/conceal", body)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch("secret_key")
  end

  def object_exists?(key)
    Onetime::Store.redis.exists?(Onetime::Models::Secret.object_key(key))
  end

  # Compare status + typed code + message, never request_id (unique per call).
  def error_envelope
    body = JSON.parse(last_response.body)
    [last_response.status, body.dig("error", "code"), body.dig("error", "message")]
  end

  def with_env(vars)
    full = vars.merge("HOST" => "example.org", "SSL" => "false")
    old = full.keys.to_h { |key| [key, ENV[key]] }
    full.each { |key, value| ENV[key] = value }
    yield
  ensure
    old.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end

  def signup(email = "owner@example.com")
    post_json("/api/v3/signup", { email: email, password: ALIAS_PASSWORD }, REQ_HEADERS)
    expect(last_response.status).to eq(201)
  end

  def create_request(label: "Alias request")
    post_json("/api/v3/requests", { label: label, ttl: 1800 }, REQ_HEADERS)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch("request_key")
  end

  def create_owned_secret(secret:)
    post_json("/api/v3/secret/conceal", { secret: secret, ttl: 1800 }, REQ_HEADERS)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch("secret_key")
  end

  describe "guest secret aliases" do
    it "previews by body key without consuming the secret" do
      key = create_guest_secret(secret: "alias-preview-value")

      2.times do
        post_json("/api/v3/guest/secret/preview", { key: key })
        expect(last_response.status).to eq(200)
        body = JSON.parse(last_response.body)
        expect(body).not_to have_key("secret_value")
        expect(body["passphrase_required"]).to be(false)
        expect(body.dig("metadata", "kind")).to eq("text")
      end

      # Both previews left the record intact: the path route can still reveal it.
      post_json("/api/v3/guest/secret/#{key}/reveal", {})
      expect(last_response.status).to eq(200)
      expect(JSON.parse(last_response.body)["secret_value"]).to eq("alias-preview-value")

      post_json("/api/v3/guest/secret/preview", { key: key })
      expect(last_response.status).to eq(404)
    end

    it "reveals once with a passphrase and leaves the record intact on a wrong guess" do
      key = create_guest_secret(secret: "alias-gated-value", passphrase: "open-sesame")

      post_json("/api/v3/guest/secret/reveal", { key: key, passphrase: "wrong" })
      expect(last_response.status).to eq(401)
      expect(JSON.parse(last_response.body).dig("error", "code")).to eq("invalid_passphrase")
      expect(object_exists?(key)).to be(true)

      post_json("/api/v3/guest/secret/reveal", { key: key, passphrase: "open-sesame" })
      expect(last_response.status).to eq(200)
      expect(JSON.parse(last_response.body)["secret_value"]).to eq("alias-gated-value")

      post_json("/api/v3/guest/secret/reveal", { key: key, passphrase: "open-sesame" })
      expect(last_response.status).to eq(404)
      expect(JSON.parse(last_response.body).dig("error", "code")).to eq("not_found")
    end
  end

  describe "incoming-request aliases" do
    it "previews, accepts one answer and reveals it once by body key" do
      with_env("AUTH_MODE" => "simple") do
        signup
        key = create_request

        post_json("/api/v3/requests/preview", { key: key }, REQ_HEADERS)
        expect(last_response.status).to eq(200)
        body = JSON.parse(last_response.body)
        expect(body.dig("metadata", "label")).to eq("Alias request")
        expect(body).not_to have_key("secret_value")

        post_json("/api/v3/requests/respond", { key: key, secret: "alias-answer" }, REQ_HEADERS)
        expect(last_response.status).to eq(201)
        expect(JSON.parse(last_response.body)["ok"]).to be(true)

        post_json("/api/v3/requests/respond", { key: key, secret: "second-answer" }, REQ_HEADERS)
        expect(last_response.status).to eq(409)
        expect(JSON.parse(last_response.body).dig("error", "code")).to eq("conflict")

        post_json("/api/v3/requests/reveal", { key: key }, REQ_HEADERS)
        expect(last_response.status).to eq(200)
        body = JSON.parse(last_response.body)
        expect(body["secret_value"]).to eq("alias-answer")
        expect(body.dig("metadata", "label")).to eq("Alias request")

        post_json("/api/v3/requests/reveal", { key: key }, REQ_HEADERS)
        expect(last_response.status).to eq(404)
      end
    end
  end

  describe "owner aliases" do
    it "reveals an owner secret by body key exactly once" do
      # The owner reveal alias allows anonymous access in the default mode.
      key = create_guest_secret(secret: "owner-alias-reveal")
      post_json("/api/v3/secret/reveal", { key: key })
      expect(last_response.status).to eq(200)
      expect(JSON.parse(last_response.body)["secret_value"]).to eq("owner-alias-reveal")

      post_json("/api/v3/secret/reveal", { key: key })
      expect(last_response.status).to eq(404)
    end

    it "burns an unrevealed secret without returning it" do
      with_env("AUTH_MODE" => "simple") do
        signup
        key = create_owned_secret(secret: "alias-burn-value")

        post_json("/api/v3/secret/burn", { key: key }, REQ_HEADERS)
        expect(last_response.status).to eq(200)
        body = JSON.parse(last_response.body)
        expect(body["ok"]).to be(true)
        expect(body.dig("metadata", "status")).to eq("burned")
        expect(body).not_to have_key("secret_value")
        expect(object_exists?(key)).to be(false)

        # The burned capability is spent on both the path route and the alias.
        post_json("/api/v3/guest/secret/#{key}/reveal", {})
        expect(last_response.status).to eq(404)
        post_json("/api/v3/secret/burn", { key: key }, REQ_HEADERS)
        expect(last_response.status).to eq(404)
      end
    end
  end

  describe "rate-limit scopes on aliases" do
    it "applies the reveal budget to the guest aliases" do
      with_env("RATE_LIMIT_REVEAL" => "1") do
        key = create_guest_secret(secret: "alias-rate")
        post_json("/api/v3/guest/secret/preview", { key: key })
        expect(last_response.status).to eq(200)
        expect(last_response.headers["X-RateLimit-Limit"]).to eq("1")

        post_json("/api/v3/guest/secret/preview", { key: key })
        expect(last_response.status).to eq(429)
        expect(last_response.headers["Retry-After"]).not_to be_nil
        expect(JSON.parse(last_response.body).dig("error", "code")).to eq("rate_limited")
      end
    end

    it "applies the burn budget to the burn alias" do
      with_env("AUTH_MODE" => "simple", "RATE_LIMIT_BURN" => "1") do
        signup
        first = create_owned_secret(secret: "burn-rate-one")
        second = create_owned_secret(secret: "burn-rate-two")

        post_json("/api/v3/secret/burn", { key: first }, REQ_HEADERS)
        expect(last_response.status).to eq(200)
        expect(last_response.headers["X-RateLimit-Limit"]).to eq("1")

        post_json("/api/v3/secret/burn", { key: second }, REQ_HEADERS)
        expect(last_response.status).to eq(429)
        expect(JSON.parse(last_response.body).dig("error", "code")).to eq("rate_limited")
        # The 429 fired before the burn, so the second secret is still intact.
        expect(object_exists?(second)).to be(true)
      end
    end
  end

  describe "unknown-key envelope parity with the path routes" do
    it "returns the same domain 404 envelope for the public aliases and their path routes" do
      pairs = [
        [-> { post_json("/api/v3/guest/secret/preview", { key: unknown_key }) },
         -> { get "/api/v3/guest/secret/#{unknown_key}" }],
        [-> { post_json("/api/v3/guest/secret/reveal", { key: unknown_key }) },
         -> { post_json("/api/v3/guest/secret/#{unknown_key}/reveal", {}) }],
        [-> { post_json("/api/v3/secret/reveal", { key: unknown_key }) },
         -> { post_json("/api/v3/secret/#{unknown_key}/reveal", {}) }],
        [-> { post_json("/api/v3/requests/preview", { key: unknown_key }) },
         -> { get "/api/v3/requests/#{unknown_key}" }],
        [-> { post_json("/api/v3/requests/respond", { key: unknown_key, secret: "x" }) },
         -> { post_json("/api/v3/requests/#{unknown_key}/respond", { secret: "x" }) }]
      ]

      pairs.each do |via_alias, via_path|
        via_alias.call
        alias_envelope = error_envelope
        via_path.call
        expect(error_envelope).to eq(alias_envelope)

        expect(alias_envelope).to eq(
          [404, "not_found", "The secret is gone, expired, or was already viewed."]
        )
      end
    end

    it "returns the same domain 404 envelope for the owner-only aliases and their path routes" do
      with_env("AUTH_MODE" => "simple") do
        signup

        post_json("/api/v3/secret/burn", { key: unknown_key }, REQ_HEADERS)
        burn_alias = error_envelope
        delete "/api/v3/secret/#{unknown_key}", nil, REQ_HEADERS
        expect(error_envelope).to eq(burn_alias)
        expect(burn_alias).to eq([404, "not_found", "The secret is gone, expired, or was already viewed."])

        post_json("/api/v3/requests/reveal", { key: unknown_key }, REQ_HEADERS)
        reveal_alias = error_envelope
        post_json("/api/v3/requests/#{unknown_key}/reveal", {}, REQ_HEADERS)
        expect(error_envelope).to eq(reveal_alias)
        expect(reveal_alias).to eq([404, "not_found", "The secret is gone, expired, or was already viewed."])
      end
    end
  end
end
