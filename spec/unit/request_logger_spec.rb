# frozen_string_literal: true

RSpec.describe Onetime::Web::RequestLogger do
  def log_for(path)
    messages = []
    logger = Object.new
    logger.define_singleton_method(:info) { |message| messages << message }
    app = ->(_env) { [200, { "X-Request-Id" => "req-1" }, []] }
    described_class.new(app, logger: logger).call(
      "REQUEST_METHOD" => "GET", "PATH_INFO" => path
    )
    messages.fetch(0)
  end

  # The hygiene contract: none of the sensitive values, no body, no query
  # string (neither its values nor its parameter names) in the emitted line.
  def expect_no_leakage(line, values)
    values.each { |value| expect(line).not_to include(value) }
    expect(line).not_to include("body=")
    expect(line).not_to include("?")
    expect(line).not_to include("key=")
    expect(line).not_to include("token=")
  end

  it "logs method, path, status, duration, and request id" do
    line = log_for("/health")
    expect(line).to include("method=GET", "path=/health", "status=200", "request_id=req-1")
  end

  it "redacts secret keys in API and UI paths" do
    expect(log_for("/api/v3/guest/secret/abcdef123456")).to include("path=/api/v3/guest/secret/<redacted>")
    expect(log_for("/api/v1/secret/abcdef123456")).to include("path=/api/v1/secret/<redacted>")
    expect(log_for("/api/v3/guest/secret/abcdef123456/reveal")).to include("/secret/<redacted>/reveal")
    expect(log_for("/secret/abcdef123456")).to include("path=/secret/<redacted>")
    expect(log_for("/api/v3/guest/secret/abcdef123456")).not_to include("abcdef123456")
  end

  it "redacts incoming request keys as well as secret keys" do
    expect(log_for("/api/v3/requests/reqkey123456")).to include("path=/api/v3/requests/<redacted>")
    expect(log_for("/api/v3/requests/reqkey123456/reveal")).to include("/requests/<redacted>/reveal")
    expect(log_for("/request/reqkey123456")).to include("path=/request/<redacted>")
    expect(log_for("/api/v3/requests/reqkey123456")).not_to include("reqkey123456")
  end

  it "skips asset noise but still logs API errors" do
    messages = []
    logger = Object.new
    logger.define_singleton_method(:info) { |message| messages << message }
    app = ->(_env) { [200, {}, []] }
    middleware = described_class.new(app, logger: logger)
    middleware.call("REQUEST_METHOD" => "GET", "PATH_INFO" => "/assets/app.js")
    middleware.call("REQUEST_METHOD" => "GET", "PATH_INFO" => "/api/v3/config")
    expect(messages.length).to eq(1)
    expect(messages.first).to include("path=/api/v3/config")
  end

  it "never logs the request body or query string, even when they carry a capability" do
    messages = []
    logger = Object.new
    logger.define_singleton_method(:info) { |message| messages << message }
    app = ->(_env) { [200, { "X-Request-Id" => "req-1" }, []] }

    secret = "super-secret-value-xyz"
    passphrase = "correct-horse-battery-staple"
    body_key = "bodyCapabilityKEY123456"
    query_capability = "queryCapability987654321"
    sensitive = [secret, passphrase, body_key, query_capability]

    body = JSON.generate(secret: secret, passphrase: passphrase, key: body_key)
    described_class.new(app, logger: logger).call(
      "REQUEST_METHOD" => "POST",
      "PATH_INFO" => "/api/v3/guest/secret/reveal",
      "rack.input" => StringIO.new(body),
      "QUERY_STRING" => "key=#{query_capability}&token=#{query_capability}"
    )

    expect_no_leakage(messages.fetch(0), sensitive)

    # Negative control: the checks above must reject a line that does leak.
    # This line is never logged; it only proves the assertions have teeth.
    leaky = "request method=POST path=/api/v3/guest/secret/<redacted> status=200 " \
            "body=#{body} query=key=#{query_capability}"
    expect { expect_no_leakage(leaky, sensitive) }
      .to raise_error(RSpec::Expectations::ExpectationNotMetError)
  end
end
