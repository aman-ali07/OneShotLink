# frozen_string_literal: true

module Onetime
  module Web
    # The OpenAPI 3.1 description of this service's HTTP surface.
    #
    # Hand-maintained alongside API.md: it is intentionally explicit rather than
    # generated, because the contract (v1 legacy shape vs v3 native JSON) is the
    # thing worth pinning. `spec/integration/openapi_spec.rb` asserts every
    # documented path/method is actually mounted and that the document parses.
    module OpenApi
      module_function

      def document
        {
          "openapi" => "3.1.0",
          "info" => {
            "title" => "OneShotLink API",
            "version" => VERSION,
            "description" => "Create a single-use secret, share the link, and let it be revealed exactly once. All responses carry X-Request-Id. AUTH_MODE=full makes every /api route return 501 not_configured."
          },
          "servers" => [{ "url" => "/" }],
          "tags" => [
            { "name" => "meta", "description" => "Health and configuration" },
            { "name" => "guest", "description" => "Anonymous secret lifecycle (v3)" },
            { "name" => "owner", "description" => "Session-scoped secret lifecycle (v3)" },
            { "name" => "account", "description" => "Simple-mode accounts" },
            { "name" => "requests", "description" => "Incoming secret requests (v3)" },
            { "name" => "webhooks", "description" => "Signed event delivery (v3)" },
            { "name" => "legacy", "description" => "v1 compatibility surface" }
          ],
          "paths" => paths,
          "components" => components
        }
      end

      def paths
        routes = {
          "/health" => {
            "get" => op(
              "meta",
              "Liveness and Redis health",
              responses: {
                "200" => json_ref("HealthOk"),
                "429" => rate_limited,
                "503" => json_ref("HealthDegraded")
              }
            )
          },
          "/api/v3/health" => {
            "get" => op(
              "meta",
              "Liveness and Redis health (versioned)",
              responses: {
                "200" => json_ref("HealthOk"), "429" => rate_limited,
                "503" => json_ref("HealthDegraded")
              }
            )
          },
          "/metrics" => {
            "get" => op(
              "meta",
              "Prometheus exposition; requires METRICS_ENABLED and a bearer scrape token",
              security: [{ bearerAuth: [] }],
              responses: {
                "200" => {
                  "description" => "Prometheus text exposition",
                  "content" => { "text/plain" => { "schema" => { "type" => "string" } } }
                },
                "404" => json_ref("Error"),
                "429" => rate_limited
              }
            )
          },
          "/api/v3/openapi.json" => {
            "get" => op(
              "meta",
              "This machine-readable API description",
              responses: {
                "200" => {
                  "description" => "OpenAPI 3.1 document",
                  "content" => { "application/json" => { "schema" => { "type" => "object" } } }
                },
                "429" => rate_limited
              }
            )
          },
          "/api/v3/config" => {
            "get" => op(
              "meta",
              "Public configuration for the UI",
              responses: { "200" => json_ref("PublicConfig"), "429" => rate_limited }
            )
          },
          "/api/v3/requests" => {
            "post" => op(
              "requests",
              "Create a public link that accepts one secret",
              body: "CreateRequestRequest",
              security: [{ cookie: [] }],
              responses: {
                "201" => json_ref("CreateRequestResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            ),
            "get" => op(
              "requests",
              "List the signed-in customer's incoming requests",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("RequestList"),
                "401" => json_ref("Error"),
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/requests/{key}" => {
            "get" => op(
              "requests",
              "Describe a request without revealing any submitted secret",
              params: [key_param],
              responses: {
                "200" => json_ref("RequestPreview"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/requests/{key}/respond" => {
            "post" => op(
              "requests",
              "Submit the one answer to an incoming request",
              params: [key_param],
              body: "RequestSubmit",
              responses: {
                "201" => json_ref("RequestSubmitResponse"),
                "404" => json_ref("Error"),
                "403" => json_ref("Error"),
                "409" => json_ref("Error"),
                "413" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/requests/{key}/reveal" => {
            "post" => op(
              "requests",
              "Reveal the submitted secret once (owner only)",
              params: [key_param],
              body: "RevealRequest",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          # Static-path body-key aliases: the opaque capability is carried in
          # the JSON body so a CDN never logs it in a request path. Each mirrors
          # the responses, rate limits and security of its path-based twin.
          "/api/v3/requests/preview" => {
            "post" => op(
              "requests",
              "Describe a request by body key without revealing any submitted secret (static-path alias of GET .../requests/{key})",
              body: "KeyBody",
              responses: {
                "200" => json_ref("RequestPreview"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/requests/respond" => {
            "post" => op(
              "requests",
              "Submit the one answer to an incoming request by body key (static-path alias of POST .../requests/{key}/respond)",
              body: "KeySecretBody",
              responses: {
                "201" => json_ref("RequestSubmitResponse"),
                "404" => json_ref("Error"),
                "403" => json_ref("Error"),
                "409" => json_ref("Error"),
                "413" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/requests/reveal" => {
            "post" => op(
              "requests",
              "Reveal the submitted secret once by body key (static-path alias of POST .../requests/{key}/reveal)",
              body: "KeyBody",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/webhooks" => {
            "post" => op(
              "webhooks",
              "Register a signed webhook endpoint (the signing secret is returned once)",
              body: "WebhookCreateRequest",
              security: [{ cookie: [] }],
              responses: {
                "201" => json_ref("WebhookCreated"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            ),
            "get" => op(
              "webhooks",
              "List the signed-in customer's webhook endpoints",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("WebhookList"),
                "401" => json_ref("Error"),
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/webhooks/{id}" => {
            "delete" => op(
              "webhooks",
              "Remove a webhook endpoint",
              params: [id_param],
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("Ok"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/webhooks/{id}/deliveries" => {
            "get" => op(
              "webhooks",
              "List recent delivery attempts for one of the signed-in customer's endpoints",
              params: [id_param],
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("WebhookDeliveryList"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/guest/conceal" => {
            "post" => op(
              "guest",
              "Create a secret",
              body: "ConcealRequest",
              responses: {
                "201" => json_ref("ConcealResponse"),
                "413" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,

                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/guest/secret/{key}" => {
            "get" => op(
              "guest",
              "Describe a secret without consuming it (link previews are safe; reveal is POST)",
              params: [key_param],
              responses: {
                "200" => json_ref("PeekResponse"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,

                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/guest/secret/{key}/reveal" => {
            "post" => op(
              "guest",
              "Reveal a secret exactly once (consumes it — as do the owner reveal alias and the frozen v1 GET)",
              params: [key_param],
              body: "RevealRequest",
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,

                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/guest/secret/preview" => {
            "post" => op(
              "guest",
              "Describe a secret by body key without consuming it (static-path alias of GET .../secret/{key})",
              body: "KeyBody",
              responses: {
                "200" => json_ref("PeekResponse"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/guest/secret/reveal" => {
            "post" => op(
              "guest",
              "Reveal a secret exactly once by body key (static-path alias of POST .../secret/{key}/reveal)",
              body: "KeyPassphraseBody",
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/secret/conceal" => {
            "post" => op(
              "owner",
              "Create a secret owned by the signed-in customer",
              body: "ConcealRequest",
              security: [{ cookie: [] }],
              responses: {
                "201" => json_ref("ConcealResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "413" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/secret/{key}" => {
            "get" => op(
              "owner",
              "Describe a secret as the signed-in owner without consuming it",
              params: [key_param],
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("PeekResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            ),
            "delete" => op(
              "owner",
              "Burn an unrevealed secret; the payload is deleted and never returned",
              params: [key_param],
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("BurnResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/secret/{key}/reveal" => {
            "post" => op(
              "owner",
              "Reveal a secret exactly once as the signed-in owner",
              params: [key_param],
              body: "RevealRequest",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/secret/reveal" => {
            "post" => op(
              "owner",
              "Reveal a secret exactly once as the signed-in owner by body key (static-path alias of POST .../secret/{key}/reveal)",
              body: "KeyPassphraseBody",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("RevealResponse"),
                "401" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/secret/burn" => {
            "post" => op(
              "owner",
              "Burn an unrevealed secret by body key without returning it (static-path alias of DELETE .../secret/{key})",
              body: "KeyBody",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("BurnResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "404" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/signup" => {
            "post" => op(
              "account",
              "Create an account (simple mode)",
              body: "CredentialsRequest",
              responses: {
                "201" => json_ref("AccountResponse"),
                "403" => json_ref("Error"),
                "409" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "501" => json_ref("Error"),

                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/signin" => {
            "post" => op(
              "account",
              "Sign in (simple mode)",
              body: "CredentialsRequest",
              responses: {
                "200" => json_ref("AccountResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "429" => rate_limited,

                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/signout" => {
            "post" => op(
              "account",
              "Sign out and destroy the session",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("OkResponse"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/account/me" => {
            "get" => op(
              "account",
              "Current customer",
              security: [{ cookie: [] }],
              responses: { "200" => json_ref("AccountResponse"), "401" => json_ref("Error"), "503" => json_ref("Error") }
            )
          },
          "/api/v3/account/receipts" => {
            "get" => op(
              "account",
              "Owner receipt list",
              security: [{ cookie: [] }],
              responses: { "200" => json_ref("ReceiptsResponse"), "401" => json_ref("Error"), "503" => json_ref("Error") }
            )
          },
          "/api/v3/account/password" => {
            "post" => op(
              "account",
              "Change password; revokes all other sessions",
              body: "PasswordChangeRequest",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("OkResponse"),
                "401" => json_ref("Error"),
                "422" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v3/account" => {
            "delete" => op(
              "account",
              "Delete the account, its sessions and its receipts; live secrets expire on their own TTL",
              body: "PasswordConfirmRequest",
              security: [{ cookie: [] }],
              responses: {
                "200" => json_ref("OkResponse"),
                "401" => json_ref("Error"),
                "403" => json_ref("Error"),
                "429" => rate_limited,
                "503" => json_ref("Error")
              }
            )
          },
          "/api/v1/share" => {
            "post" => op(
              "legacy",
              "Create a secret (v1 legacy shape)",
              body: "LegacyConcealRequest",
              form_body: "LegacyConcealRequest",
              responses: {
                "200" => json_ref("LegacyConcealResponse"),
                "413" => json_ref("LegacyError"),
                "422" => json_ref("LegacyError"),
                "429" => rate_limited(version: "v1"),
                "503" => json_ref("LegacyError")
              }
            )
          },
          "/api/v1/secret/{key}" => {
            "get" => op(
              "legacy",
              "Reveal a secret (v1 GET — CONSUMES it; not link-preview safe). HEAD is refused with 405 and Allow: GET, POST.",
              params: [key_param],
              responses: {
                "200" => json_ref("LegacyRevealResponse"),
                "401" => json_ref("LegacyError"),
                "404" => json_ref("LegacyError"),
                "422" => json_ref("LegacyError"),
                "429" => rate_limited(version: "v1"),
                "503" => json_ref("LegacyError")
              }
            ),
            "post" => op(
              "legacy",
              "Reveal a secret (v1 POST — consumes it; v3 splits GET preview from POST reveal)",
              params: [key_param],
              responses: {
                "200" => json_ref("LegacyRevealResponse"),
                "401" => json_ref("LegacyError"),
                "404" => json_ref("LegacyError"),
                "422" => json_ref("LegacyError"),
                "429" => rate_limited(version: "v1"),
                "503" => json_ref("LegacyError")
              }
            )
          }
        }

        # Every operation can emit 500 internal_error. Full-mode 501 is a
        # guard on /api paths only; /health and /metrics never return it.
        routes.each_with_object({}) do |(path, methods), out|
          out[path] = methods.transform_values do |operation|
            responses = operation.fetch("responses").dup
            responses.delete("501") unless path.start_with?("/api/")
            responses["500"] = json_ref(path.start_with?("/api/v1/") ? "LegacyError" : "Error")
            operation.merge("responses" => responses)
          end
        end
      end

      def op(tag, summary, responses:, params: nil, body: nil, form_body: nil, security: nil)
        # Every cookie-secured route goes through require_accounts!, which is
        # 403 when accounts are disabled and 501 in AUTH_MODE=full. Generated
        # clients need to see those outcomes on each such operation.
        # Full mode fails closed for every /api path, not just cookie routes.
        responses = responses.merge("501" => json_ref(tag == "legacy" ? "LegacyError" : "Error"))
        if security&.include?({ cookie: [] })
          responses = responses.merge("403" => json_ref("Error"))
        end
        operation = {
          "tags" => [tag],
          "summary" => summary,
          "responses" => responses
        }
        operation["parameters"] = params if params
        operation["security"] = security if security
        content = {}
        content["application/json"] = { "schema" => { "$ref" => "#/components/schemas/#{body}" } } if body
        content["application/x-www-form-urlencoded"] = { "schema" => { "$ref" => "#/components/schemas/#{form_body}" } } if form_body
        operation["requestBody"] = { "required" => true, "content" => content } unless content.empty?
        operation
      end

      def key_param
        {
          "name" => "key",
          "in" => "path",
          "required" => true,
          "schema" => { "type" => "string", "maxLength" => 128 }
        }
      end

      def id_param
        {
          "name" => "id",
          "in" => "path",
          "required" => true,
          "schema" => { "type" => "string", "maxLength" => 128 }
        }
      end

      # Schema positions must contain a bare $ref, not a Response Object. Using
      # json_ref here would hide the referenced model from generated clients.
      def schema_ref(name)
        { "$ref" => "#/components/schemas/#{name}" }
      end

      def json_ref(name)
        {
          "description" => name,
          "content" => { "application/json" => { "schema" => { "$ref" => "#/components/schemas/#{name}" } } }
        }
      end

      def rate_limited(version: "v3")
        # The v1 error handler always emits {"message": ...}, even for 429/503.
        schema = version == "v1" ? "LegacyError" : "Error"
        {
          "description" => "Rate limited",
          "headers" => {
            "Retry-After" => { "schema" => { "type" => "integer" } },
            "X-RateLimit-Limit" => { "schema" => { "type" => "integer" } },
            "X-RateLimit-Remaining" => { "schema" => { "type" => "integer" } },
            "X-RateLimit-Reset" => { "schema" => { "type" => "integer" } }
          },
          "content" => { "application/json" => { "schema" => { "$ref" => "#/components/schemas/#{schema}" } } }
        }
      end

      def components
        {
          "securitySchemes" => {
            "cookie" => { "type" => "apiKey", "in" => "cookie", "name" => "ots_session" },
            "bearerAuth" => {
              "type" => "http", "scheme" => "bearer",
              "description" => "METRICS_TOKEN for the /metrics scrape endpoint"
            }
          },
          "schemas" => {
            "Error" => {
              "type" => "object",
              "required" => %w[error],
              "properties" => {
                "error" => {
                  "type" => "object",
                  "required" => %w[code message request_id],
                  "properties" => {
                    "code" => {
                      "type" => "string",
                      "enum" => %w[
                        internal_error validation_error not_found unauthorized forbidden
                        conflict email_taken invalid_credentials rate_limited
                        passphrase_required invalid_passphrase payload_too_large
                        not_configured service_unavailable
                      ]
                    },
                    "message" => { "type" => "string" },
                    "request_id" => { "type" => "string" }
                  }
                }
              }
            },
            "LegacyError" => {
              "type" => "object",
              "required" => %w[message],
              "properties" => { "message" => { "type" => "string" } }
            },
            "HealthOk" => {
              "type" => "object",
              "properties" => {
                "status" => { "type" => "string", "enum" => %w[ok degraded] },
                "redis" => { "type" => "string", "enum" => %w[ok error] },
                "version" => { "type" => "string" }
              }
            },
            # The degraded response is a health body, not the v3 Error envelope.
            "HealthDegraded" => {
              "type" => "object",
              "required" => %w[status redis version],
              "properties" => {
                "status" => { "type" => "string", "enum" => ["degraded"] },
                "redis" => { "type" => "string", "enum" => ["error"] },
                "version" => { "type" => "string" }
              }
            },
            "PublicConfig" => {
              "type" => "object",
              "properties" => {
                "ttl_options" => { "type" => "array", "items" => { "type" => "integer" } },
                "default_ttl" => { "type" => "integer" },
                "auth_mode" => { "type" => "string", "enum" => %w[disabled simple full] },
                "ui_enabled" => { "type" => "boolean" },
                "max_secret_bytes" => { "type" => "integer" },
                "max_file_bytes" => { "type" => "integer" },
                "version" => { "type" => "string" }
              }
            },
            "Ok" => {
              "type" => "object",
              "properties" => { "ok" => { "type" => "boolean" } }
            },
            "WebhookCreateRequest" => {
              "type" => "object",
              "required" => %w[url events],
              "properties" => {
                "url" => { "type" => "string", "format" => "uri" },
                "events" => {
                  "type" => "array",
                  "items" => { "type" => "string" }
                }
              }
            },
            "Webhook" => {
              "type" => "object",
              "properties" => {
                "id" => { "type" => "string" },
                "url" => { "type" => "string" },
                "events" => { "type" => "array", "items" => { "type" => "string" } },
                "enabled" => { "type" => "boolean" },
                "created_at" => { "type" => "integer" }
              }
            },
            "WebhookCreated" => {
              "allOf" => [
                schema_ref("Webhook"),
                {
                  "type" => "object",
                  "properties" => {
                    "signing_secret" => {
                      "type" => "string",
                      "description" => "Returned once; rotate by deleting and recreating the endpoint."
                    }
                  }
                }
              ]
            },
            "WebhookList" => {
              "type" => "object",
              "properties" => { "webhooks" => { "type" => "array", "items" => schema_ref("Webhook") } }
            },
            "WebhookDelivery" => {
              "type" => "object",
              "properties" => {
                "id" => { "type" => "string" },
                "event" => { "type" => "string" },
                "status" => { "type" => "string", "enum" => %w[queued delivered retrying failed skipped] },
                "attempts" => { "type" => "integer" },
                "response_code" => { "type" => %w[integer null] },
                "created_at" => { "type" => "integer" }
              }
            },
            "WebhookDeliveryList" => {
              "type" => "object",
              "properties" => { "deliveries" => { "type" => "array", "items" => schema_ref("WebhookDelivery") } }
            },
            "CreateRequestRequest" => {
              "type" => "object",
              "properties" => {
                "label" => { "type" => "string", "maxLength" => 120 },
                "ttl" => { "type" => "integer" }
              }
            },
            "RequestMetadata" => {
              "type" => "object",
              "properties" => {
                "label" => { "type" => "string" },
                "created_at" => { "type" => "integer" },
                "ttl" => { "type" => "integer" }
              }
            },
            "CreateRequestResponse" => {
              "type" => "object",
              "properties" => {
                "request_key" => { "type" => "string" },
                "metadata" => schema_ref("RequestMetadata"),
                "links" => {
                  "type" => "object",
                  "properties" => { "request" => { "type" => "string" } }
                }
              }
            },
            "RequestPreview" => {
              "type" => "object",
              "properties" => {
                "fulfilled" => { "type" => "boolean" },
                "metadata" => schema_ref("RequestMetadata")
              }
            },
            "RequestItem" => {
              "allOf" => [
                schema_ref("RequestMetadata"),
                {
                  "type" => "object",
                  "properties" => {
                    "request_key" => { "type" => "string" },
                    "fulfilled" => { "type" => "boolean" }
                  }
                }
              ]
            },
            "RequestList" => {
              "type" => "object",
              "properties" => { "requests" => { "type" => "array", "items" => schema_ref("RequestItem") } }
            },
            "RequestSubmit" => {
              "type" => "object",
              "required" => %w[secret],
              "properties" => { "secret" => { "type" => "string", "minLength" => 1 } }
            },
            "RequestSubmitResponse" => {
              "type" => "object",
              "properties" => {
                "ok" => { "type" => "boolean" },
                "label" => { "type" => "string" }
              }
            },
            # v1 is a frozen contract: no file support, no kind/filename fields.
            "LegacyConcealRequest" => {
              "type" => "object",
              "required" => %w[secret],
              "properties" => {
                "secret" => { "type" => "string", "minLength" => 1 },
                "ttl" => { "type" => "integer" },
                "passphrase" => { "type" => "string", "minLength" => 8, "maxLength" => 256 }
              }
            },
            "ConcealRequest" => {
              "type" => "object",
              "required" => %w[secret],
              "properties" => {
                "secret" => { "type" => "string", "minLength" => 1 },
                "ttl" => { "type" => "integer" },
                "passphrase" => { "type" => "string", "minLength" => 8, "maxLength" => 256,
                                  "description" => "Optional access gate. 8-256 bytes; an empty string means no passphrase (D-014)." },
                "kind" => {
                  "type" => "string", "enum" => %w[text file], "default" => "text",
                  "description" => "kind=file expects a strict base64 payload and a filename; decoded bytes must fit max_file_bytes."
                },
                "filename" => {
                  "type" => "string", "minLength" => 1, "maxLength" => 255,
                  "description" => "Required for kind=file. No path separators or control characters."
                }
              }
            },
            "RevealRequest" => {
              "type" => "object",
              "properties" => {
                "passphrase" => { "type" => "string", "maxLength" => 256 }
              }
            },
            # Request bodies for the static-path aliases: the capability key
            # moves from the path into the JSON body. Kept separate from the
            # path-based schemas so the frozen v3 path contracts do not change.
            # maxLength mirrors the source ceilings (Ids::MAX_KEY_BYTES and
            # ConcealSecret::MAX_PASSPHRASE_BYTES) so docs cannot drift from the
            # limits the routes actually enforce.
            "KeyBody" => {
              "type" => "object",
              "required" => %w[key],
              "properties" => {
                "key" => {
                  "type" => "string", "minLength" => 1, "maxLength" => 128,
                  "description" => "At most 128 bytes (Ids::MAX_KEY_BYTES); maxLength counts characters, the server enforces bytes."
                }
              }
            },
            "KeyPassphraseBody" => {
              "type" => "object",
              "required" => %w[key],
              "properties" => {
                "key" => {
                  "type" => "string", "minLength" => 1, "maxLength" => 128,
                  "description" => "At most 128 bytes (Ids::MAX_KEY_BYTES); maxLength counts characters, the server enforces bytes."
                },
                "passphrase" => {
                  "type" => "string", "maxLength" => 256,
                  "description" => "At most 256 bytes; maxLength counts characters, the server enforces bytes."
                }
              }
            },
            "KeySecretBody" => {
              "type" => "object",
              "required" => %w[key secret],
              "properties" => {
                "key" => {
                  "type" => "string", "minLength" => 1, "maxLength" => 128,
                  "description" => "At most 128 bytes (Ids::MAX_KEY_BYTES); maxLength counts characters, the server enforces bytes."
                },
                "secret" => { "type" => "string", "minLength" => 1 }
              }
            },
            "ConcealResponse" => {
              "type" => "object",
              "properties" => {
                "secret_key" => { "type" => "string" },
                "receipt" => {
                  "type" => "object",
                  "properties" => {
                    "identifier" => { "type" => "string" },
                    "secret_ttl" => { "type" => "integer" },
                    "passphrase_required" => { "type" => "boolean" },
                    "kind" => { "type" => "string" }
                  }
                },
                "links" => {
                  "type" => "object",
                  "properties" => { "secret" => { "type" => "string" } }
                }
              }
            },
            "RevealResponse" => {
              "type" => "object",
              "properties" => {
                "secret_value" => {
                  "type" => "string",
                  "description" => "Plaintext for kind=text; strict base64 of the original bytes for kind=file."
                },
                "metadata" => {
                  "type" => "object",
                  "properties" => {
                    "kind" => { "type" => "string" },
                    "filename" => { "type" => %w[string null] },
                    "label" => { "type" => "string" },
                    "created_at" => { "type" => "integer" },
                    "ttl" => { "type" => "integer" }
                  }
                }
              }
            },
            "PeekResponse" => {
              "type" => "object",
              "properties" => {
                "passphrase_required" => { "type" => "boolean" },
                "metadata" => {
                  "type" => "object",
                  "properties" => {
                    "kind" => { "type" => "string" },
                    "filename" => { "type" => %w[string null] },
                    "created_at" => { "type" => "integer" },
                    "ttl" => { "type" => "integer" }
                  }
                }
              }
            },
            "CredentialsRequest" => {
              "type" => "object",
              "required" => %w[email password],
              "properties" => {
                "email" => { "type" => "string", "format" => "email" },
                "password" => { "type" => "string", "minLength" => 12, "maxLength" => 256 }
              }
            },
            "PasswordChangeRequest" => {
              "type" => "object",
              "required" => %w[current_password new_password],
              "properties" => {
                "current_password" => { "type" => "string" },
                "new_password" => { "type" => "string", "minLength" => 12, "maxLength" => 256 }
              }
            },
            "PasswordConfirmRequest" => {
              "type" => "object",
              "required" => %w[password],
              "properties" => {
                "password" => { "type" => "string" }
              }
            },
            "AccountResponse" => {
              "type" => "object",
              "properties" => {
                "customer" => {
                  "type" => "object",
                  "properties" => {
                    "id" => { "type" => "string" },
                    "email" => { "type" => "string" },
                    "role" => { "type" => "string" },
                    "created_at" => { "type" => "integer" }
                  }
                }
              }
            },
            "ReceiptsResponse" => {
              "type" => "object",
              "properties" => {
                "receipts" => {
                  "type" => "array",
                  "items" => {
                    "type" => "object",
                    "properties" => {
                      "identifier" => { "type" => "string" },
                      "secret_ttl" => { "type" => "integer" },
                      "created_at" => { "type" => "integer" },
                      "passphrase_required" => { "type" => "boolean" },
                      "kind" => { "type" => "string" },
                      "status" => { "type" => "string", "enum" => %w[new previewed revealed burned] },
                      "secret_url" => { "type" => "string" }
                    }
                  }
                }
              }
            },
            "BurnResponse" => {
              "type" => "object",
              "required" => %w[ok metadata],
              "properties" => {
                "ok" => { "type" => "boolean" },
                "metadata" => {
                  "type" => "object",
                  "properties" => {
                    "identifier" => { "type" => "string" },
                    "status" => { "type" => "string", "enum" => %w[burned] }
                  }
                }
              }
            },
            "OkResponse" => {
              "type" => "object",
              "properties" => { "ok" => { "type" => "boolean" } }
            },
            "LegacyConcealResponse" => {
              "type" => "object",
              "properties" => {
                "secret_key" => { "type" => "string" },
                "receipt" => { "type" => "object" }
              }
            },
            "LegacyRevealResponse" => {
              "type" => "object",
              "properties" => {
                "secret_value" => { "type" => "string" },
                "metadata" => { "type" => "object" }
              }
            }
          }
        }
      end
    end
  end
end
