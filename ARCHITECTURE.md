# Architecture

**Status:** v1 implemented and verified; this document defines the product scope, the current architecture at HEAD, and the boundaries that must not regress. Where this file and code disagree, the code wins and this file is corrected in the same change.
**Date / baseline:** 2026-11-29 · branch `stage17-staging-prep` at HEAD `b5fe5a69b8625d70eea8ce3d111625ecd835137c` **plus uncommitted source, spec, e2e and documentation changes**. The release candidate is the working tree, not HEAD; no commit, tag or deploy was made in this pass.
**Evidence standard:** every factual statement carries a current file:line reference, a committed spec/journey, or a command result. Gates executed across this refresh: **342 backend examples / 0 failures** (RSpec in `ots-dev`, Redis DB 15), **41 Vitest**, `vue-tsc --noEmit` clean, Vite build clean (256.55 kB JS / 24.19 kB CSS), parity 80.8/100, brand sweep clean, preflight self-test 5/5. Eleven parallel `.claude/` persona audits plus three disjoint fixer lanes re-read the tree against source; every correction they raised is applied below.

Companion documents: [DATABASE.md](DATABASE.md) (key catalogue), [API.md](API.md) (contract), [SECURITY.md](SECURITY.md) / [SECURITY_AUDIT.md](SECURITY_AUDIT.md) (controls and findings), [FEATURE_MATRIX.md](FEATURE_MATRIX.md) (competitor comparison, evidence, priorities), [docs/DECISIONS.md](docs/DECISIONS.md) (why), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) (execution), [PRD.md](PRD.md) (requirements), [docs/product-engineering-posture.html](docs/product-engineering-posture.html) (@stageshow coordination still).

---

## 1. Product scope

### 1.1 MVP — shipped and verified

A self-hostable, single-use secret service. Verified surface (each item has a committed spec or journey):

- **Core loop:** create → opaque hash link → reveal once → gone, for text and one file. `app.rb:948-1047`, `e2e/journey.mjs:46-104`, `e2e/file.mjs:29-92`.
- **Confidentiality:** AES-256-GCM at rest, HKDF-derived per-record key, 16-byte tag, 12-byte IV, 16-byte salt; key from operator `SECRET`; cipher pinned to `aes-256-gcm`. `crypto.rb:15-44,53-54,69-71`, `models/secret.rb:76-95,174-193`.
- **Single-use invariant:** unconditional Lua GET/compare/DEL with non-empty guard; 8-way race yields exactly one 200. `store.rb:47-61`, `secrets_api_spec.rb:183-203`.
- **Fail-safe reveal:** verify metadata MAC → per-secret passphrase budget → passphrase → decrypt → consume; wrong passphrase, rotated `SECRET` or corrupt record leaves the secret readable. `reveal_secret.rb:33-53`, `models/secret.rb:119-137`; D-005/D-013.
- **Passphrase:** Argon2id access gate, 8-byte floor, 5 guesses / 900 s per opaque secret id; wrong guesses never consume. `password.rb:13-36`, `config.rb:45-49,95-97`, `reveal_secret.rb:41-45,83-103`.
- **TTL:** Redis expiry only; allowlist 30 m / 12 h / 1 d / 3 d (`config.rb:25,148-169`); no sweeper.
- **Accounts (simple mode):** opaque digest-only sessions, owner receipts with statuses, dashboard, origin proof instead of CSRF tokens. `session.rb`, `models/customer.rb`, `app.rb:734-836`; D-007.
- **APIs:** frozen v1 (form+JSON, `{"message":...}` errors, destructive GET, HEAD 405) and native-JSON v3 (POST-only consume, body-key aliases); served OpenAPI 3.1 at `/api/v3/openapi.json`. `app.rb:692-713,715-1047,728-732`, `openapi.rb:14-35`.
- **Operations:** non-root read-only image, authenticated Redis on an internal network, fail-closed boot, redacted logs, **16** rate-limit scopes, token-gated `/metrics`, audit stream, format-2 backup/restore with schema marker, in-place key rotation, signed webhook queue with external worker, inbound secret requests, operator CLI. `compose.yaml`, `bin/ots`, `webhook.rb`, `backup.rb`, `audit.rb`, `config.rb:15-18`.
- **Clients:** Vue 3 SPA (hash routing, no browser secret storage), static site, `bin/ots` operator CLI including `conceal`/`reveal`/`audit` over the public HTTP API.

### 1.2 Next increment (from FEATURE_MATRIX §6)

**P0 — contract fidelity and user-visible correctness, no new product surface:**
1. B17/B18: **DONE 2026-11-24 (T-152)** — all seven mounted body-key aliases and the `label` field are documented in the served OpenAPI document, the owner reveal alias is in `API.md`, nine alias integration examples exist, and the mount gate is bidirectional with a negative control (`openapi.rb`, `openapi_spec.rb`, `body_key_aliases_spec.rb`, `API.md`, `docs/SDK.md` — no protected paths).
2. B16: delete the stray `minlength="12"` on change-password (`DashboardView.vue:647`) that rejects valid multibyte passwords; rely on the `TextEncoder` byte check at `:276`.
3. Fail-safe-reveal and preview-safe copy plus journeys (zero crypto change; scope claim to v3 — frozen v1 GET still consumes).
4. Operator gates: rotate the disclosed staging token, close T-70/T-71/K-46 (human actions).

**P1 — dependency-bound:** CI log hygiene (B19); T-150 deploy-host proof; one-answer-one-reveal request claim; Expired/Orphaned receipt states; bearer API tokens (decision + protected-path approval first); CLI journey.

**P2:** generator + QR/`mailto:`, larger/multi-file with sanitized previews, richer inbound requests, `/llms.txt` + generated types, i18n.

### 1.3 Future roadmap and explicit non-goals

Sequenced by dependency: contract fidelity → user-visible fixes → operator gates → product decisions → P1 features → P2 polish → repeat the go-live gate. `IMPLEMENTATION_PLAN.md` owns steps, milestones and acceptance criteria.

**Non-goals — do not silently implement:** full auth/SSO/MFA/RBAC/IP allowlisting (D-003/T-60; `AUTH_MODE=full` stays 501); organizations, custom domains, billing; client-side encryption or any "zero-knowledge" copy (D-012); a second datastore or ORM (D-002); a separate receipt token (D-017); generated clients (D-018); discussions, Markdown formats, JSON-LD compatibility, public SaaS/multi-region; view-count budgets until semantics are decided; 27-locale i18n.

---

## 2. Runtime shape

```
Browser (Vue 3 SPA, Zod client; hash routes; capability in POST body)
   │  JSON v3 / form+JSON v1
   ▼
TLS-terminating proxy (OPERATOR, not bundled — T-70)
   ▼
Puma ── HeadRequests ── RequestLogger ── Roda App (one class)
   │       405 for v1 secret HEAD   redacted log   routes/auth/16 limits/errors
   │
   ├── Logic objects (lib/onetime/logic/*) — validation + orchestration
   │      ConcealSecret RevealSecret SignUp SignIn DeleteAccount RotateKey
   │      Create/Submit/RevealSecretRequest (webhook emit at the edge)
   ├── Models (lib/onetime/models/*) — key builders, Redis shapes, atomic ops
   │      Secret Customer Session SecretRequest
   ├── Store (redis-rb 5) — Lua CAS consume / request retire / rewrite CAS
   └── Crypto · Password · Ids · Limiter · Audit · Metrics · Backup
          │
          ▼
      Redis 7 (secrets, receipts, sessions, limits, audit, webhook queue)
          ▲
          └── bin/ots webhooks:work — EXTERNAL worker, operator-scheduled (K-46)

Clients inside the trust boundary:
  CLI bin/ots — operator commands + conceal/reveal/audit over public v3 HTTP
  (no second Redis write path for secret create/reveal; never argv secrets)
```

There is **no in-process scheduler** (`config.ru:21-23` boots middleware only; `bin/ots:165-178` invokes the worker; K-46 remains open). Redis TTL handles expiry (D-008). The web process is stateless; Puma resets the Redis client on fork (`config/puma.rb:9-16`).

---

## 3. Component map (verified against HEAD)

| Component | Responsibility | Evidence |
|---|---|---|
| `config.ru`, `config/puma.rb` | Fail-closed boot (`Config.validate!`), middleware order, workers | `config.ru:8-23`, `config/puma.rb:5-19` |
| `lib/onetime.rb` | Single entrypoint; store, migrate, limiter, audit, backup, cli_api, metrics, webhook + models/logic | `lib/onetime.rb:5-31` |
| `config.rb`, `errors.rb` | Env validation, **16** rate scopes, typed errors incl. 404/501 | `config.rb:15-18,45-224`, `errors.rb:6-89` |
| `crypto.rb`, `password.rb`, `ids.rb` | AES-256-GCM+HKDF, Argon2id/legacy bcrypt, 128-bit IDs + digests | `crypto.rb:15-79`, `password.rb:13-36`, `ids.rb:11-26` |
| `store.rb`, `limiter.rb` | Bounded Redis client, four Lua CAS primitives, fixed-window limiter | `store.rb:47-110`, `limiter.rb:14-58` |
| `models/secret.rb` | Encrypted record + receipt + owner index, v3 MAC, status Lua | `secret.rb:11-194` |
| `models/customer.rb`, `session.rb` | Atomic customer create, dummy hash; digest-only sliding sessions | `customer.rb:12-118`, `session.rb:15-110` |
| `models/secret_request.rb` | Request object + `SET NX` submission + owner zset, HMAC | `secret_request.rb:12-115` |
| `logic/*` | One class per use case; typed errors; webhook emit at edge | `conceal_secret.rb:31-118`, `reveal_secret.rb:21-121`, `secret_requests.rb:60-140` |
| `web/app.rb` | One Roda class; routes `636-1064`, error handler `1066-1109`; 7 body-key aliases | `app.rb:15,636-1109,857-874,958-968,999-1014` |
| `web/openapi.rb`, `openapi_spec.rb` | Served OpenAPI 3.1 (909 lines) + one-way mount gate | `openapi.rb:14-35,60-74,789-796`, `openapi_spec.rb:54-67,76-111` |
| `web/head_requests.rb`, `request_logger.rb` | HEAD→405 safety; redacted one-line logs | `head_requests.rb:15-43`, `request_logger.rb:9-54` |
| `audit.rb`, `metrics.rb`, `webhook.rb`, `backup.rb`, `migrate.rb` | Audit stream, Prometheus text, signed webhooks, export/restore, schema marker | respective file headers |
| `frontend/` | Vue 3 + TS + Vite + Zod; 7 hash routes; no browser storage | `router.ts:2,12-14`, `lib/api.ts:225-255` |
| `bin/ots`, `cli_api.rb` | Operator CLI + stdlib HTTP client for conceal/reveal | `bin/ots:224-252,326-329`, `cli_api.rb:9-95` |
| `spec/`, `e2e/`, `script/`, `site/` | RSpec DB-15 guard, 8 committed journeys, ops scripts, static site | `spec_helper.rb:28-48`, `e2e/*.mjs` |

Historical reconciliations T-87…T-93 and the 2026-11-21 four-review pass are complete; their closed findings are retained as history only, not as current state. `TASKS.md` is the status of record.

---

## 4. Layer boundaries and invariants

- **HTTP edge (`web/app.rb`)** owns exact media type, body caps (`:276-315`), auth/cookie gates (`:463-551`), origin proof (`:507-544`), 16 rate scopes and `X-RateLimit-*`/`Retry-After` (`:236-271`), response shaping and typed errors (`:579-587,1066-1109`). It writes audit identifiers only (`:225-234`).
- **Logic (`logic/*`)** owns domain values and the reveal ordering, raises `Onetime::Error` and writes Redis only through models. Webhook emission is the one side effect and is best-effort (`webhook.rb:124-173`).
- **Models + Store** own key builders, serialization, TTLs and atomic Lua. No ORM, no generic repository, no second datastore (D-002).
- **Invariants that must not regress:** verify → budget → passphrase → decrypt → unconditional Lua CAS (`reveal_secret.rb:33-53`, `store.rb:47-60`); JSON-string records for byte-exact compare (D-004); strict `v == 3` MAC with no downgrade window (`models/secret.rb:51,119-137`); `SET NX` single answers (`secret_request.rb:103`); `KEEPTTL`/`MULTI` CAS rewrites (`store.rb:84-110`); no plaintext at rest or in request logs; DB-15-only tests; uniform 404; fail-closed boot; capability never in a CDN-logged path (T-150, additive aliases only); D-012 copy rule — passphrase is an access gate, not a second key.
- **Do not** move decryption after consume, add an in-process job thread, silently downgrade `AUTH_MODE=full`, or introduce a second framework. Side effects that can fail after the consume must be wrapped or moved before it (SA-06).

---

## 5. Data architecture

Redis is the only datastore (D-002/D-004); **19 live key families**, all catalogued in [DATABASE.md](DATABASE.md) §2. Full field detail there; summary:

| Prefix | Type | TTL | Writer → Reader |
|---|---|---|---|
| `secret:object:<objid>` | string JSON `v=3`+MAC | secret ttl | `secret.rb:176` → `reveal_secret.rb:33`, `backup.rb:263-273` |
| `secret:receipt:<objid>` | hash | ttl → 30 d terminal | `secret.rb:177-187` → `app.rb:488-503` |
| `customer:<id>`, `customer:index:<sha256>` | hash / string | none | `customer.rb:18-28` → `customer.rb:58-70` |
| `customer:<id>:secrets`, `customer:<id>:requests` | zset | sliding, ≥ longest TTL option | `secret.rb:189-192`, `secret_request.rb:50-55` → owner dashboards |
| `session:<sha256(token)>`, `customer:sessions:<id>` | hash / set | 14 d sliding | `session.rb:57-64,22-31` → `session.rb:69-110` |
| `request:object:<key>`, `request:secret:<key>` | string JSON HMAC / Crypto envelope | ttl / **remaining** ttl (`SET NX`) | `secret_request.rb:41-51`, `secret_requests.rb:68-78` |
| `webhook:endpoint:<id>`, `webhook:owner:<id>` | hash / zset | none | `webhook.rb:75-96` |
| `webhook:queue` | zset | **no key TTL**; 7 d score-pruned | `webhook.rb:133,160-182` |
| `webhook:delivery:<id>`, `webhook:seen:*`, `webhook:inflight:*` | hash / string / string | 7 d / 7 d / 120 s | `webhook.rb:163-168,203,221` |
| `limiter:<client>:<scope>`(+`:counter`) | string int | 60 s default; **900 s** for `passphrase` | `limiter.rb:14-24`, `config.rb:49` |
| `audit:events` | stream | MAXLEN ~100k, no time TTL | `audit.rb:13-14,61` → `audit.rb:87-94` |
| `schema:version` | string int | none | `migrate.rb:68` → `migrate.rb:21-30` |

**Atomicity:** unconditional Lua compare-and-delete (`store.rb:47-53`), two-key submission+request retire (`:67-78`), KEEPTTL string rewrite (`:84-95`), hash-field CAS (`:99-110`), `SET NX` for submissions/inflight/schema stamp, sliding session touch (`session.rb:22-31`), receipt status Lua with no terminal downgrade (`secret.rb:27-40`), multi-key create/delete in one `MULTI` (`secret.rb:174-194`, `delete_account.rb:24-52`).

**Backup/migration state (landed):** format 2 supports 9 namespaces with TTLs and zset scores; `DENIED_PREFIXES` excludes sessions/seen/inflight/limiter/audit (`backup.rb:29-40,167-174`); three validations run before any write (`:83-98`); `schema:version` is exported and validated before restore; `bin/ots migrate [--dry-run]` is idempotent (`migrate.rb:13-83`). Restore is sequential and a **human drill** (`script/restore-drill.sh`, `RUNBOOK.md`); there is no `restore --dry-run`. **No expand→migrate→contract work is pending for this increment.** For a future receipt-token shape change, phase it: expand (dual-write + migration step 2), migrate (idempotent backfill that never rewrites `secret:object:*` bytes), contract (one release later).

**Data-y corrections applied from the four reviews:** customer owner zsets carry a TTL (`secret.rb:191`, not "none"); `webhook:queue` has no key TTL (score-pruned, `webhook.rb:133`); the limiter window is configurable with a 900 s passphrase window (`config.rb:49,185`); `DATABASE.md` has no phantom `viewed_at` (only `viewed` + `previewed_at/revealed_at/burned_at`); preview verifies the MAC (`app.rb:354`) and submissions use remaining TTL (`secret_requests.rb:68-78`). Residual: a late `Webhook.mark` can recreate an expired delivery hash without a TTL (`webhook.rb:359-365`, low).

---

## 6. API contracts

- **Versioning policy:** v1 is frozen (form **and** JSON input, `{"message":...}` errors, destructive GET, HEAD 405); v3 is native JSON and the sole home of new work, additive within a major; no v2, no committed `/api/v4` (`API.md:7-9,54-59`, `PRD.md:149`). `AUTH_MODE=full` returns 501 for all `/api` (`app.rb:637-645`). Source of truth is the served document at `app.rb:728-732` / `openapi.rb:14-35`.
- **Route surface:** public shell `app.rb:650-660`; health/metrics `:662-689`; v1 `:692-713`; v3 meta `:715-732`; accounts `:734-836`; requests `:840-901`; webhooks `:903-946`; guest secret `:948-988`; owner secret `:991-1047`; error handler `:1066-1109`.
- **T-150 body-key aliases (additive, originals preserved):** seven static-path POSTs — request preview/respond/reveal `:857-874`, guest preview/reveal `:958-968`, owner reveal `:999-1005`, owner burn `:1007-1014`. SPA uses them (`api.ts:226,239,251,258,267,288`); two are exercised in e2e (`file.mjs:83`, `requests.mjs:70`), **nine in `spec/integration/body_key_aliases_spec.rb`**, and all seven are documented in `openapi.rb` (T-152). `API.md` now documents all seven including owner reveal.
- **Contract state:** B17/B18/B3 **resolved (T-152)** — seven aliases with `key`/`passphrase`/`secret` bodies, `label` in `RevealResponse.metadata`, and a bidirectional mount gate (`openapi_spec.rb` `assert_documented` + injected-drift negative control). B1/B2/B4 (v1 error schemas, `/metrics`, v1 form body) were already resolved. The served document at `app.rb:728-732` / `openapi.rb:14-35` is the source of truth.
- **No generated client types and no `/llms.txt`** (D-018; `docs/SDK.md:25-28`). `/mcp` is not a verified competitor fact and is not implemented or explicitly rejected (D-011). PrivateBin JSON-LD compatibility is infeasible without browser-side encryption.

---

## 7. Authentication and authorization

- **Session:** opaque 32-byte token in `ots_session` cookie (`HttpOnly`, `SameSite=Lax`, `Secure` under SSL; `app.rb:18,475-495`); Redis stores only `SHA256("ots-session/v1:"+token)` (`session.rb:35-47`); sliding TTL via `EXISTS`-guarded Lua touch (`session.rb:22-31`). No JWT, no signed cookies (D-007).
- **CSRF:** no token. `verify_csrf!` (`app.rb:540-544`) is a no-op without a cookie; with one it requires full origin proof from `Config.base_url`, not spoofable `X-Forwarded-*` (`:507-536`). Applied to all cookie-authenticated mutations (`:762,786,816,844,864,870,907,935,951,994,1001,1010,1019,1030`); headerless API clients bypass by design.
- **Authorization:** `require_accounts!`/`require_session!` (`app.rb:500-505,546-551`) gate owner resources; per-resource owner checks (`app.rb:927`, `webhook.rb:113-116`, `secret_requests.rb:103-104`). Secret/request keys are 128-bit bearer **capabilities**, not API credentials; kept in POST bodies/hash fragments for log hygiene.
- **Enforced:** per-secret passphrase budget (5/900 s), 16 rate scopes, token-gated `/metrics` (metrics-only bearer, `app.rb:141-149`), uniform 404, fail-closed full mode.
- **Not enforced:** RBAC/admin (the `role` field is inert — `git grep 'require_role!'` → 0 source matches; `bin/ots:323` only writes it), IP allowlisting, SSO/MFA, general bearer API tokens. Any future token model must keep cookie CSRF proof, digest tokens at rest, `Crypto.secure_compare`, a new named rate scope, no token in logs/URLs/argv/webhooks, and explicit least-privilege checks on every new route; record the D-token decision first.

---

## 8. Security boundaries and invariants

Trust boundaries (source evidence in [SECURITY_AUDIT.md](SECURITY_AUDIT.md) §1):

1. **Browser ↔ TLS proxy (operator-owned, T-70).** No bundled terminator; loopback bind (`compose.yaml:92-96`); HSTS only under `SSL=true` (`app.rb:73`); client IP from `REMOTE_ADDR` unless the peer is in `TRUSTED_PROXIES` (`app.rb:190-223`, empty = trust none).
2. **Proxy → Puma/Roda.** Middleware order `config.ru:21-23`; redacted logs `request_logger.rb:35-54` (keys redacted `:39-42`); exact media type + bounded bodies `app.rb:276-315`; hardening headers on route and error path; typed errors; 16 Lua rate scopes.
3. **Roda → logic.** Boundary validation at the edge; pure domain rules; audit writes identifiers only (`app.rb:225-234`).
4. **Logic → models → Redis.** Encryption in one place; strict v3 MAC bound to ciphertext; atomic Lua; authenticated Redis on an internal network (`compose.yaml:19-20,35-40`); no plaintext at rest. Accepted identifier-only sinks: audit's truncated HMAC (`app.rb:232-234`) and webhook payloads (`webhook.rb:14-19`) — never plaintext, passphrases, ciphertext or tokens.
5. **CLI (trusted, privileged).** `bin/ots` has `SECRET`/Redis access; conceal/reveal use the public HTTP API (`cli_api.rb:46-62`), refuse plaintext to non-loopback hosts (`:16-36`) and never take secrets from argv; reveal uses the static-path body-key alias (`cli_api.rb:55-61`: POST `{key, passphrase}` to `/api/v3/guest/secret/reveal`), so the capability never enters a URL.
6. **Webhook worker (separate, operator-scheduled K-46).** Creation-time + stored-IP validation incl. mapped IPv6, `ipaddr` pin before socket open, no redirects, HMAC-SHA256, metadata-only, 3 retries (`webhook.rb:190-239,274-357`); escape hatch `WEBHOOK_ALLOW_PRIVATE=true`.

**Invariants:** verify→decrypt→consume; unconditional Lua CAS; no plaintext at rest/in logs; uniform 404; fail-closed config/boot; strict v3 MAC; capability never in a CDN-logged path; D-012 copy rule — never "zero-knowledge" or "server cannot decrypt" (shipped FAQ `site/index.html:274-280` states the server can read a revealed secret); no "production ready" copy while T-70/T-71/K-46 are open. Copy-rule greps across shipped files found **zero affirmative claims**.

**Open gates / residuals:** T-70 production TLS; T-71 Redis host firewall (reference host proven, Upstash path has TLS+token substitutes only); K-46 no schedule, liveness monitor on `main` but ineffective (workflow-level check); disclosed staging token rotation; B21 duplicated key ceiling (`app.rb:342` vs `ids.rb:11`, protected); audit stream `MAXLEN` only; per-process metrics with two workers; recorded S4 residuals in `SECURITY_AUDIT.md` §14. No demonstrated S1/S2 or control failure at HEAD.

---

## 9. Concurrency, consistency and failure modes

One writer wins via Lua CAS (`store.rb:47-53`); creation, account deletion and session touch are atomic (`secret.rb:174-194`, `delete_account.rb:24-52`, `session.rb:22-31`). Owner-index pruning is lazy on dashboard read (`app.rb:488-503`). Redis outage → typed 503 + `Retry-After`; bad `SECRET`/tamper → typed error with record intact; wrong passphrase → 401 with record intact; duplicate reveal → one 200, rest 404; oversized body → 413; rate limit → 429. Webhook delivery is at-least-once with `seen`/`inflight` dedup and a 7-day delivery TTL; a failed emit now increments the best-effort counter under `operation="webhook"` (T-152); a late `Webhook.mark` uses Lua that never resurrects a torn-down delivery and only adds a TTL when absent.

---

## 10. Frontend architecture

Vue 3 Composition API + `<script setup>`, TypeScript strict, Vite build into `public/app` served by Rack (D-006); 7 hash routes (`router.ts:2,12-14`); `src/lib/api.ts` is the only `fetch` site with Zod parsing and typed `ApiError`; local per-view state, no Pinia; no `localStorage`/`sessionStorage`/`indexedDB` or `v-html`; reveal requires an explicit click; strict CSP, hashed immutable assets, `no-store` shell. A11y gate with a non-vacuous negative control (`e2e/a11y.mjs:158-183`). B16 (the stray `minlength` on change-password) is the one known UI defect.

---

## 11. Constraints and decision index

Ruby ≥3.2 (production image pins 3.3) / Rack 3 / Roda / Puma; Redis 7+ (EVAL, SET EX, INCR, ZADD); no Rails, Sinatra, ActiveRecord, second framework or ORM; Vue 3 / Vite / TS / Tailwind / Zod; Docker + Compose; env-only config; no secrets in the image; one Redis DB in production, DB 15 only in tests. Decisions: D-001 Roda, D-002 no ORM, D-003 deferred full auth, D-004 JSON-string records, D-005/D-013 reveal ordering, D-006 SPA served by Rack, D-007 opaque sessions, D-008 TTL-only expiry, D-009 Argon2id, D-010 evidence-based status, D-011 no project tool config, D-012 passphrase gate, D-012b per-secret budget, D-014 8-byte floor, D-016 a11y gate, D-017 receipt lifecycle, D-018 hand-written examples, D-retention / D-queue / D-TLS-FW. New gems/npm packages require a `docs/DECISIONS.md` entry and canonical check (AGENTS rule 8). Protected paths require human approval (AGENTS operating rule 4).

---

## 12. Evidence appendix

| Claim | Command / artifact |
|---|---|
| Backend suite | `docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle -e BUNDLE_PATH=/bundle -w /app ots-dev bundle exec rspec` → **342 examples, 0 failures**; new alias/observability/validation specs included
| Frontend | `npm --prefix frontend run test` → 35/35 isolated; `vue-tsc --noEmit` clean; `npm run build` → 253.93 kB JS / 23.07 kB CSS |
| Clone gates | `parity.py` 80.8/100 (11/11 must-haves); `script/brand-sweep.sh` clean |
| Atomic single-use / ordering | `secrets_api_spec.rb:162-203`, `security_hardening_spec.rb:32-107` |
| Backup/migration | `ops_spec.rb:163-369`, `migration_spec.rb:6-67`, `script/restore-drill.sh` |
| Competitor research | `COMPETITOR_RESEARCH.md` (VERIFIED/PARTIAL/UNKNOWN labels) |
| Priorities and defects | `FEATURE_MATRIX.md` §5 (B1–B25) and §6 |
| Product-engineering artifact | `docs/product-engineering-posture.html` + `.png` (@stageshow still, 1030×560, rendered and visually checked) |
| Four parallel reviews | architecture / database / backend-API / security personas re-read this document against source 2026-11-24; corrections applied in §1–§11 |
