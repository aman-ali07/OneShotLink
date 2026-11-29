# Backend implementation record — 2026-11-24

**Scope:** verify and finish the backend capabilities named in the implementation brief, using the existing Roda/Ruby/Redis architecture. **No mock APIs, no placeholders, no framework rewrite.** Baseline HEAD `b5fe5a6`; application code changes in this pass are additive hardening only — the working consume/auth/API paths were preserved.

**Five parallel `.claude/`-persona reviewers** (database, API, business logic, validation/logging, backend testing) audited the current source. Their consistent finding: **every named product capability is already implemented and spec-covered**; the remaining work is uncounted side effects, weak restore validation, and contract drift. Each status below is source- or command-evidenced, not prose-derived.

## 1. Capability verification (already implemented — not rewritten)

| Requirement | Status | Source evidence | Executed proof |
|---|---|---|---|
| Secret creation + encrypted storage | IMPLEMENTED | `logic/conceal_secret.rb:65-118`, `models/secret.rb:78-97,174-194`, `crypto.rb:15-44` | `spec/integration/secrets_api_spec.rb:32-95,146-159` |
| Retrieval + single-use enforcement | IMPLEMENTED | Lua GET/compare/DEL `store.rb:47-61`, `reveal_secret.rb:40-53` | 8-thread race → one 200, seven 404 (`secrets_api_spec.rb:183-196`) |
| Expiration | IMPLEMENTED | `SET … EX` `models/secret.rb:176,187,191`; no sweeper by decision D-008 | `spec/unit/index_spec.rb`, `ops_spec.rb:281-315` |
| Passphrase protection + attempt budget | IMPLEMENTED | Argon2id gate `conceal_secret.rb:77-87`; 5 guesses / 900 s `config.rb:46,49`, `reveal_secret.rb:83-103` | wrong guess leaves record intact; `Retry-After: 7` spec (`secrets_api_spec.rb:50-74,162-181`) |
| Destruction (owner burn) | IMPLEMENTED | `burn_secret.rb:17-40` — verify MAC, owner check, consume, wrapped cleanup | `spec/integration/receipt_lifecycle_spec.rb:48-168` |
| Authentication + access control | IMPLEMENTED (simple mode) | digests-only sessions `models/session.rb:35-47`; gates `app.rb:500-551`; full mode fails closed 501 | `spec/integration/accounts_spec.rb:45-61,160-212`, `secrets_api_spec.rb:455-461` |
| Required APIs (v1 frozen, v3 native) | IMPLEMENTED | guest/owner create, preview, reveal, burn, requests, webhooks, accounts `app.rb:692-1051` | `API.md`, `spec/integration/*`, `docs/SDK.md`, six verified examples |
| Migrations + validation + typed errors | IMPLEMENTED | `migrate.rb:21-83`, `config.rb:77-115`, `errors.rb:6-89`, `backup.rb:128-200` | `spec/unit/migration_spec.rb`, contract/error specs |
| Logging / redaction | IMPLEMENTED | `request_logger.rb:9-54`, `audit.rb:44-84` (daily HMAC IP, never raw) | `spec/unit/ops_spec.rb` |
| Indexes (Redis structures) | IMPLEMENTED | owner zsets `secret.rb:189-192`, `secret_request.rb:50-55`; email index `customer.rb:36-38`; webhook owner zset `webhook.rb:88` | `spec/integration/index_spec.rb` |

Deliberate, documented non-goals — **not** missing work: `AUTH_MODE=full` → 501 (D-003), view-count budgets (changes the one-time primitive), client-side encryption (D-012), multiple storage backends, 30–40 locale i18n, destruction email, public SaaS/multi-region.

## 2. Gaps closed in this pass (red → green)

Every spec below was executed **failing first**, then green after the fix. Logs are in `/tmp/opencode/` from this session.

| Gap | Fix (non-protected files) | Red → green evidence |
|---|---|---|
| `Webhook.emit` swallowed exceptions with a class-only log and no counter (B20) | `Metrics.best_effort_failure("webhook")` in `webhook.rb:170-173`; `"webhook"` added to `metrics.rb:16` | `webhook-red.log`: `2 examples, 2 failures` (counter expected 1, got 0) → `webhook-green.log`: `2 examples, 0 failures` |
| A malformed queue member aborted the entire `Webhook.claim` batch | per-item `filter_map` with a `JSON::ParserError` rescue; class-only log, member body never logged | same two specs: `JSON::ParserError` red → green |
| Passphrase-budget exhaustion produced no audit event | new `secret.passphrase_budget_exhausted` in `audit.rb` EVENTS; `Audit.record` in `reveal_secret.rb` rescue with `detail: "scope=passphrase"` — no capability or guessed value | `audit-red.log`: `expected: not nil, got: nil` → `audit-green.log`: `1 example, 0 failures` |
| Restore accepted a section/key mismatch and the `webhook:queue-evil` prefix escape | per-section key predicate in `backup.rb` (`section_key_allowed?`, `restorable_key?`); error messages no longer echo capability-bearing key names | `backup-red.log`: `2 examples, 2 failures` → `spec/unit/ops_spec.rb`: `29 examples, 0 failures`; `qa_defect_regression_spec.rb` fixture moved to its correct section so it still tests the TTL guard |
| CLI reveal still used the key-in-path route | `cli_api.rb` now POSTs `/api/v3/guest/secret/reveal` with `{"key":…}`; removed the orphaned `CGI` require | `cli-red.log`: `expected "/api/v3/guest/secret/reveal", got "/api/v3/guest/secret/key-123/reveal"` → `cli_api_spec.rb`: `6 examples, 0 failures` |
| OpenAPI omitted the seven mounted body-key aliases and `RevealResponse.metadata.label` | aliases + `label` added to `openapi.rb`; `openapi_spec.rb` gained a reverse mounted⇒documented gate with negative control | `openapi_spec.rb` (88 added lines) and `openapi.rb` (132 added lines) in the working tree; full suite green |
| Audit `record` could swallow its own argument-validation error as a dropped write | validation raised outside the best-effort rescue; `StandardError` inside is counted (concurrent hardening) | `spec/unit/config_spec.rb` + full suite green |
| Config TTL validator hardened for nil/invalid values | `valid_ttl!` unified for all caller-supplied TTLs (concurrent hardening) | `spec/unit/config_spec.rb` + full suite green |

## 3. Verification

```
# Baseline, Redis DB 15 (isolated redis-server on port 6400, --save '' --appendonly no)
docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle \
  -e BUNDLE_PATH=/bundle -e REDIS_URL=redis://127.0.0.1:6400/15 -w /app \
  ots-dev bundle exec rspec
  → baseline: 307 examples, 0 failures (seed 7958)
  → final:    328 examples, 0 failures (seed 15864)
```

`git diff --check` clean. No new gem, no ORM, no Rails/Sinatra, no mock server, no weakening of the atomic consume, CSRF, rate limits or validation. No secret, passphrase, ciphertext, token or cookie value appears in code, specs, logs or this document.

## 4. Reported, not implemented (require human/operator action)

- **Protected paths (AGENTS.md rule 4):** `app.rb` (`datastore_error?` narrow classification; v1 errors never logged; `/apifoo` full-mode overmatch; hardcoded key ceiling at `:342`), `crypto.rb`, `password.rb`, `models/session.rb`, `compose.yaml`, `Dockerfile`, `config.ru`, `config/puma.rb`, `.github/workflows/`, `script/preflight*.sh`. No such file was edited in this pass without approval.
- **Operator gates:** T-70 production TLS, T-71 Redis isolation, K-46 scheduled/monitored webhook worker, disclosed staging token rotation, deployed CDN-log proof for T-150. Public launch remains **NO-GO**.
- **Accepted trade-offs:** per-process best-effort counters (SA-45) are not fleet-wide; audit stream has `MAXLEN` but no time-based TTL (operator policy); restore is sequential and has no `--dry-run`; submission ciphertext is not AAD-bound to its request key (needs a shape version); request TTL/SET-NX TOCTOU remains an [I] race, not a reproduced failure.

## 5. Product-engineering artifact

`docs/backend-implementation-posture.html` / `.png` is the `@stageshow` still coordinating this implementation: one cropped capability window with one straddling evidence satellite (328 specs / 0 failures; red→green on every fix; restore preflight before writes; **Public launch: NO-GO**). Rendered 1030×560 with zero page errors. It is an original planning illustration, not a screenshot of a running system.
