# PROJECT_AUDIT.md — OneShotLink full repository audit (refreshed)

**Audit snapshot:** 2026-11-24, git HEAD `b5fe5a69b8625d70eea8ce3d111625ecd835137c`; the working
tree was clean at audit start and only `PROJECT_AUDIT.md` (this deliverable) changed.
This supersedes the previous audit pinned at `2158b9a`. In the interim there were **15 commits,
242 files changed, +19,699/−1,536 lines** (`git log/diff 2158b9a..HEAD`), including the incoming
secret-request feature, signed webhooks, the Redis migration path, the CDN/capability hardening
(`b5fe5a6`) and the CI webhook-liveness monitor. No source code was modified by this audit.

**Method.** Five specialist lanes ran in parallel against this pin — backend/domain+security, web
layer+API contracts, frontend+E2E, infrastructure/config/docs+`.claude/` inventory, plus a
cross-cutting architect critique. The lead re-read the high-risk code paths directly and ran the
verification commands in §8. Evidence key: **[V]** verified against code or command output at this
pin ( specialists cite `file:line`; lead spot-checked the critical ones); **[D]** documentation or
staging/operator report, not independently executed here; **[I]** inference from code, not runtime
proof. `@stageshow` was evaluated and **not used** — it builds faux product UI/demo animations,
not a code audit. No original-service source, bundle, private API, logo, copy or font was read;
no secret material is reproduced.

---

## 1. Scope

`lib/onetime/**`, `bin/ots`, `config.ru`, `config/puma.rb`, `Gemfile(.lock)`, `frontend/**`,
`e2e/**`, `spec/**`, `examples/**`, `site/**`, `script/**`, `deploy/**`, `Dockerfile`,
`compose.yaml`, `.github/workflows/**`, `.env.example`, `replica/**`, all root status documents,
`docs/**`, `.claude/**` and `~/.agents/skills/replica-*`. Commands actually executed are in §8.

---

## 2. Available agents and skills under `.claude/` **[V]**

The tree is **git-ignored** (`.gitignore:33`; 0 tracked files) and is a generic ECC v2.2.3 install,
**not authored for OneShotLink**. Project authority is root `AGENTS.md`, `DESIGN_SYSTEM.md`, the
status docs, and the mandatory `~/.agents/skills/replica-*` workflow (11 skills present).

| Surface | Count | Relevant to this repo |
| --- | --- | --- |
| `.claude/agents/*.md` | **104** (old audit said 72; `plugin.json` is also stale) | `architect`, `security-reviewer`, `ruby-reviewer`, `vue-reviewer`, `database-reviewer`, `qa-*`, `release-infra/security`, `silent-failure-hunter`, `spec-miner` |
| `.claude/skills/*/SKILL.md` | **327** | `production-audit`, `security-review`, `backend-patterns`, `vue-patterns`, `redis-patterns`, `e2e-testing`, `browser-qa`, `verification-loop`, `docs-governance`, `workspace-surface-audit` |
| `.claude/commands/*.md` | **98** | `code-review`, `security-scan`, `quality-gate`, `review-pr`, `update-docs` |
| `.claude/.agents/skills/` | 48 | Vendored duplicate subset; no unique value |
| `.claude/rules/ecc/**` | 122 | Generic language style guides; root `AGENTS.md` wins |
| `.claude/the-security-guide.md` | 463 lines | ECC research, not an app control; `SECURITY.md` is authoritative |

`settings.json` only disables co-author lines; `plugin.json` declares `mcpServers: {}`; hook consent
is declined and 37 MCP server templates contain only placeholders — automation is effectively
inert. `install-state.json` points at a different project, confirming a copied install. **[V]**

---

## 3. Architecture overview

### 3.1 Stack **[V]**
Ruby 3.3 / Roda 3.109 on Rack 3.2.8 / Puma 7.2.3; Redis 7.4 (`redis` 5.4.1) with AOF,
`--requirepass`, `noeviction`; AES-256-GCM + HKDF-SHA256, Argon2id (bcrypt legacy verify); Vue
3.5 + vue-router 4.5 (hash history) + TypeScript 5.7 + Vite 6 + Tailwind 4 + Zod 4.6;
Puppeteer-core E2E; multi-stage image and a multi-job GitHub Actions pipeline. No Rails, ORM,
Rodauth, Postgres or second web framework — deliberate (D-001/D-002/D-003).

### 3.2 Layers and request lifecycle **[V]**
`Puma → HeadRequests → RequestLogger → Roda App` (`config.ru:21-23`). One **1,112-line** Roda class
owns meta routes, v1/v3 guest/owner routes, request routes, webhook routes and one shared error
handler (`web/app.rb:15-1112`); 8 logic objects, 4 models, one `Store` module with the CAS
primitives. The "functional core / imperative shell" label in `ARCHITECTURE.md` remains aspirational
— logic objects call Redis directly. The valuable invariant is the *ordering*, not the boundary.

- **Create** `POST /api/v3/{guest/,}secret/conceal`: rate limit → bounded JSON read
  (`max_secret_bytes + 16 KiB`, both declared and actual length checked, `app.rb:276-315`) →
  `ConcealSecret` validation (TTL allowlist, 1 MiB, 8-byte passphrase floor, strict-base64 file
  ≤512 KiB, path-safe filename, `conceal_secret.rb:12-20,65-118`) → one `MULTI` writes the record
  JSON string, receipt hash and owner index. Plaintext is never persisted or echoed.
- **Reveal** (the only consuming route) order is
  `verify_meta! → per-secret passphrase budget → verify_passphrase! → Crypto.decrypt → atomic Lua
  compare-and-delete → best-effort receipt/webhook` (`reveal_secret.rb:38-68`, `store.rb:47-61`).
  Wrong passphrase, budget exhaustion, rotated `SECRET` or a corrupt record therefore spends
  nothing; receipt failures after the CAS are logged/counted instead of turning a spent secret
  into a retryable error. This is sound and stronger than the prior audit's snapshot.
- **Preview** `GET /api/v3/{guest/,}secret/:key` returns metadata only; the frozen v1 `GET`
  **still consumes** (`app.rb:699-706`); `HEAD` on that v1 path is refused `405` by a single
  literal-path regex (`head_requests.rb:22-26`).
- **Expiry/versioning** are Redis TTLs plus `schema:version` (`lib/onetime/migrate.rb:13`) with an
  idempotent `ots migrate [--dry-run]`; owner indexes now get a 30-day TTL and are also pruned
  lazily (`models/secret.rb:35-38,60-62,164`).

### 3.3 Auth, ownership and logging **[V]**
`AUTH_MODE ∈ {disabled, simple, full}`; `full` fails closed with 501 for every `/api*` path
(`app.rb:640-645`). Simple mode: Argon2id customers, opaque `HttpOnly`/`SameSite=Lax` session
tokens, SHA-256-digested keys, and a 50-item receipt dashboard. Session *hash and revocation index*
TTLs now slide atomically in one Lua script (`models/session.rb:22-31,69-85`), so the old
`revoke_all` defect is closed. Origin proof derives from operator `Config.base_url`, not client
`X-Forwarded-*` (`app.rb:513-533`); cookie mutations additionally require `verify_csrf!`.
`role` is stored but **no route reads it**, and `org_id` is hard-coded `nil` (`models/secret.rb:87`)
— "tenancy" is a storage field, not RBAC. Access logs redact all current capability-bearing path
shapes and never log query, body, cookie or IP (`request_logger.rb:9-54`).

### 3.4 Data model and second execution topology **[V]**
One Redis JSON string per secret; separate receipt hash and owner index; audit stream
(`MAXLEN 100000`, no time-based retention); webhook registry/queue/delivery keys with TTLs.
`b5fe5a6` added **static-path body-key aliases** (`POST /api/v3/guest/secret/preview`,
`.../secret/reveal`, `.../secret/burn`, `.../requests/{preview,respond,reveal}`) and the SPA uses
them (`frontend/src/lib/api.ts:223-292`), while the legacy path routes remain mounted for
compatibility. Webhooks add a **second execution topology**: `bin/ots webhooks:work` driven by a
scheduled `ops-free-tier.yml` job, with CI `worker-liveness` as a watchdog (`ci.yml:181-218`).
Observability is still per-Puma-worker in-memory metrics, no distributed tracing.

### 3.5 Deployment topology **[V/D]**
Multi-stage Dockerfile (Node 24 build → `ruby:3.3-slim`, UID 10001, dropped capabilities, read-only
rootfs, `/tmp` tmpfs). Compose runs `web` (build only, **no image/digest**) and Redis on an
`internal: true` network with no published port; `APP_BIND` now defaults to `127.0.0.1`
(`compose.yaml:96`). TLS terminates at an external proxy. Staging reportedly runs on Render behind
Cloudflare with a managed Upstash Redis — see §6/§7; that is **[D]** staging evidence, not local.

---

## 4. Implementation status — what is actually present **[V]**

Shipped and exercised: secret lifecycle (create → preview → reveal-once → gone), file secrets
(base64-in-JSON, browser download), AES-GCM at rest, TTL expiry, passphrase gate **plus per-secret
guess budget** (`reveal_secret.rb:83-103`, 5/900 s default), fixed-window rate limits with
`Retry-After`, v1 + v3 APIs, simple-mode accounts/sessions/receipts/dashboard/account deletion,
**incoming secret-request links** (MAC-authenticated, single submission, atomic retire),
**signed webhooks** with SSRF IP pinning, retries and owner scoping, CSRF/origin checks, redacted
logging, audit stream, `/metrics`, served OpenAPI document, `bin/ots` CLI (health, backup/restore
with `--force` guard, key rotation, migration, webhook worker), hardened image, Compose packaging
and eight committed E2E journeys.

Deliberately deferred, not accidental omissions: `AUTH_MODE=full` (501), organizations/RBAC/SSO/
MFA/WebAuthn, custom domains, email jobs, i18n locales, API v2, multipart/image-preview upload,
distributed tracing. **Do not mark these `yes` without a passing spec** (replica workflow rule).

The previous audit's "deferred" list named secret requests and migration tooling; both now ship.
Its claim that the SPA had no per-view titles, no unmount cleanup and small touch targets is also
fixed (`router.ts:31-37`, `RevealView.vue:28-31`, 44 px rules in `styles.css:33-37`).

---

## 5. Findings

### 5.1 Architecture and design

| ID | Finding | Evidence |
| --- | --- | --- |
| A1 | Core security ordering and the single CAS primitive are sound and were strengthened; records must remain a single JSON string and the consume must stay atomic Lua. | [V] `reveal_secret.rb:38-68`, `store.rb:47-61` |
| A2 | `app.rb` is now **1,112 lines** — a single class for all API versions, auth modes, requests and webhooks, with one error handler. The hotspot grew 41% since the old audit. | [V] `wc -l`; `app.rb:15-1112` |
| A3 | Capability migration is deliberately incremental: SPA uses static body-key routes, but path routes stay mounted. Safety now depends on every client using the aliases **and** on host-side log proof. | [V] `app.rb:857-874,958-1014`, `api.ts:223-292`; [D] `GO_LIVE_REMINDER.md` "pending deploy proof" |
| A4 | Webhooks are a second execution topology (queue + worker + scheduler) with no second owner; SSRF-sensitive code now depends on an externally scheduled job that has never fired on schedule. | [V] `webhook.rb:43-366`, `bin/ots:342-343`; [D] `GO_LIVE_REMINDER.md` K-46 |
| A5 | Flat tenancy only: `role` is stored but unwired, `org_id` always nil. Acceptable while organizations are deferred; not a tenancy feature. | [V] `grep role lib/onetime/web/app.rb` → no match; `models/secret.rb:87` |
| A6 | No migration runner before the old audit — now false: `schema:version` + idempotent `ots migrate` + restore preflight exist. | [V] `migrate.rb:13`, `backup.rb:191`, `bin/ots:341` |
| A7 | Per-worker metrics, single Redis SPOF, rebuild-based rollback (no published digest), no tracing. The worker adds a third failure domain. | [V] `compose.yaml:43-44`; [D] `RUNBOOK.md` |

### 5.2 Bugs and correctness

| Sev | Finding | Evidence |
| --- | --- | --- |
| **Medium** | In-flight responses are not tied to the route key: a reveal/submit promise for key A can render plaintext under key B after navigation. | [I] `RevealView.vue:85-103`, `RequestView.vue:64-89` |
| Medium | `RequestView.vue:37-46` checks the *shared* `peekController.signal.aborted` after await, so an aborted old peek can write an error state for the new key. | [I] contrast `RevealView.vue:50-54` |
| Medium | Failed `/config` or `/auth/mode` fetch poisons the cached promise permanently; there is no in-app retry (UI tells the user to reload). | [I] `lib/config.ts:9-14`, `lib/authMode.ts:6-12` |
| Medium | `ots rotate-key` still has no current-key sample-decrypt preflight or post-condition; "0 re-encrypted / N skipped" is reported as success, yet the operator is told to switch `SECRET`. | [V] `bin/ots:180-199`, `rotate_key.rb:91-95` |
| Medium | `Config::Error < StandardError`, not `Onetime::Error`. A CLI boot gate now rescues it explicitly, so the old raw-stack-trace path is closed, but future CLI methods that raise it outside the gate won't be caught by `rescue Onetime::Error`. | [V] `config.rb:11`, `bin/ots:307-312` |
| Medium | `datastore_error?` recognizes only connection errors and the exact `"OOM command not allowed"` prefix; `WRONGTYPE`/`READONLY`/`NOSCRIPT` fall through to a generic 500 with no `Retry-After`. | [V] `app.rb:96-101,1072-1098` |
| Medium | v1 error path never logs `unhandled_error`; genuine legacy-route bugs are untraceable beyond a 500. | [V] `app.rb:1074-1085` vs `:1103-1106` |
| Low | `ots restore` has `--force` and a namespace/schema preflight but no `--dry-run` (only `migrate` has one). | [V] `backup.rb:77-107`, `bin/ots:147-155,212-222` |
| Low | `Webhook.claim` parses every queue member without a per-item guard; one malformed entry aborts the whole worker batch (`deliver` *is* guarded). | [V/A] `webhook.rb:181` vs `:215-220` |
| Low | TOCTOU between reading a request's remaining TTL and `SET NX` submission; a race can leave an orphan submission that can never be revealed. | [I] `secret_requests.rb:68-78` |
| Low | Full-mode guard uses `start_with?("/api")`, so `/apifoo` also returns 501 rather than SPA/404. | [V] `app.rb:640` |
| Low | Test reliability: first full Vitest run timed out one test (34/35, 5 s timeout); the same file passed in isolation (2/2) and a rerun passed 35/35. Timing-sensitive under load (jsdom ≈71% of run time). | [V] §8 output |
| Low | Duplicate `test:mobile` step in CI; `DESIGN_SYSTEM.md:95` says 30 tests (actual 35). | [V] `ci.yml:143-144` |

### 5.3 Security concerns

| Sev | Finding | Evidence |
| --- | --- | --- |
| **P0 (deployed)** | Bearer capabilities in CDN/proxy logs: staging sits behind Cloudflare, which logs request URIs by default. The hash-fragment + body-alias mitigation has **local** CDP proof only; deployed-host verification is pending, and legacy key-in-path routes remain mounted. | [V] code; [D] `GO_LIVE_REMINDER.md` "MITIGATED IN CODE — PENDING DEPLOY PROOF" |
| **P0 (ops)** | T-71 not achieved on the free-tier topology: the managed Redis endpoint is publicly TCP-reachable with TLS+AUTH only (no IP allowlist/ACL/Private Link); a staging token was disclosed in an operator chat and no rotation is recorded. | [D] `GO_LIVE_REMINDER.md` Stage 18, H2 |
| High (accepted) | Passphrase is an **access gate, not a second key**; instance `SECRET` decrypts every record (D-012). Copy is honest. Per-secret guess budget now limits distributed guessing (D-012b). | [V] `crypto.rb:24-67`, `reveal_secret.rb:41-45,83-103` |
| High (design tradeoff) | Webhook payloads carry live bearer capabilities (`secret_key`/`request_key`) to the configured receiver, which can act before the intended recipient. Payloads contain no plaintext/ciphertext/passphrase/signing token, so this is documented behavior — receivers must be treated as capability holders. | [V] `conceal_secret.rb:48-49`, `secret_requests.rb:22-23,81-82,116-117`, `webhook.rb:137,217` |
| High (ops) | K-46: no scheduled worker run on `main`, liveness monitor merged to `main` but no scheduled run, no egress restriction. The CI watchdog checks the newest **workflow-level** success, so a manual migrate/backup run resets the 75-minute age even if the webhook job never ran; it also ignores queue lag. The `ops-free-tier.yml` alert step calls `gh` without `GH_TOKEN`. | [V] `ci.yml:181-218`, `ops-free-tier.yml:85-98`; [D] `GO_LIVE_REMINDER.md` |
| Medium | OpenAPI source-of-truth drift: the six new body-key aliases are absent from the served document and reveal `422` is omitted although `API.md:308` promises it. Generated clients would use the very path routes the CDN hardening moves away from. | [V] `grep` of `openapi.rb` → 0 matches; `openapi.rb:252-266`, `reveal_secret.rb:25-32` |
| Medium | Passphrase-budget exhaustion (429) produces no `audit` event; webhook `emit` failures produce no `Metrics.best_effort_failure`, so both are invisible to alerting. | [V/A] `app.rb:317-324`, `reveal_secret.rb:95-102`, `webhook.rb:170-173` |
| Medium | Observability of failures: audit writes are best-effort (now counted, not silent) and the stream has `MAXLEN` but no time-based retention; IP references are daily-rotating HMAC. | [V] `audit.rb:13-14,61-72,78-84` |
| Medium | Full-mode guard and alias rate-limit ordering differ between equivalent routes (`/requests/respond` parses the body before limiting; the path route limits first). | [V] `app.rb:421-429,862-866` |
| Low | E2E scripts print one-time capability URLs/keys to CI stdout even though the app deliberately redacts logs. | [V] `e2e/journey.mjs:240`, `e2e/a11y.mjs:63`, `e2e/requests.mjs:90` |
| Low | No client-side filename revalidation (backend sanitizing is effective, so defense-in-depth only); `HEAD` 405s bypass `RequestLogger` entirely. | [V/A] `RevealView.vue:147,164`, `conceal_secret.rb:19,97-107`, `config.ru:21-22` |
| Positive | No plaintext in Redis; no secret material in app logs or error bodies; no committed `.env`/keys/PATs; no `v-html`/`eval`/`localStorage` in the shipped SPA; brand sweep clean; backups created `0600`; restore refuses live keys without `--force`. | [V] `git ls-files`, `request_logger.rb`, `backup.rb:54-107`; [A] `script/brand-sweep.sh` |

### 5.4 Technical debt and documentation drift

- **[V]** Old P0s are now closed: `script/preflight_selftest.sh` uses `otspreflight-selftest`,
  refuses the production project and refuses to run alongside production containers
  (`:26-36,50`); `APP_BIND` defaults to loopback; backup files are `0600`; blocking `KEYS` was
  replaced by `SCAN`; i18n/semantic_logger gems were removed; the corrupted `DEPLOYMENT.md` bullet
  is gone; `Crypto.secure_compare` now has callers (`models/secret.rb:134`, `app.rb:148`).
- **[V]** Status banners now agree on **307** backend examples across `AGENTS.md`, `TASKS.md`,
  `README.md`, `KNOWN_ISSUES.md`, `ARCHITECTURE.md`, `TESTING.md`, `PRD.md`, `CHANGELOG.md`.
  Historical numbers remain only in explicitly historical task rows. `replica/features.csv` was
  updated; `parity.py` reports **80.8/100, 11/11 must-haves** (old audit: 63.0).
- **[V]** Residual stale "current" figures: `README.md:233` still says "committed HEAD 66.7/100;
  the difference is uncommitted work" although the tree is clean and parity is 80.8;
  `docs/GO_LIVE_HANDOFF.md:7-10` cites 285 specs/28 Vitest/66.7; `DESIGN_SYSTEM.md:95` says 30
  tests; `plugin.json` says 72 agents (104 files).
- **[V/D]** K-46 status is contradictory across docs: `STAGING_TEST_REPORT.md:12-13` says "CLOSED
  for staging only"; `TASKS.md:31`, `INFRASTRUCTURE_SECURITY.md:159-173` say not closed. The applied
  `.github/workflows/ops-free-tier.yml` still opens with "PROPOSED … not applied" and has a
  byte-identical copy under `deploy/free-tier/`.
- **[V]** `PRODUCTION_READINESS.md` says "All in-repo gates are closed" (true for the Compose
  topology) while `GO_LIVE_REMINDER.md` reports T-71 **not achieved** on the managed staging
  topology. These are different deployments; the distinction must be stated, not flattened.
- **[V]** Floating base tags (`node:24-bookworm-slim`, `ruby:3.3-slim`, `redis:7.4-alpine`,
  `caddy:2-alpine`), `web` has no published image/digest, and `deploy/free-tier/Dockerfile.pinned`
  is explicitly "PROPOSED … not applied". `Gemfile:5` allows Ruby ≥3.2 while the lock is 3.3.13.
- **[V/A]** `viewed` receipt field is written but never read by production code; frontend base64
  helpers remain inline in SFCs without unit tests; `RequestView/SignInView/SignUpView/router.ts/
  clipboard.ts/config.ts/authMode.ts` have no unit tests.
- **[V]** `SignInView.vue:15` / `SignUpView.vue:15` default `available=true`, briefly rendering a
  dead form on disabled instances; `DashboardView.vue:48,327` falls back to TTL `86400` when config
  fails, which an operator may not allowlist; `ConcealView.vue:168-177` resets focus to a text-mode
  ref in file mode; `ConcealView.vue:60-93` still has the file-select/submit race.

### 5.5 Incomplete features (deliberate) **[V/D]**
`AUTH_MODE=full` (501), organizations/RBAC, custom domains, email/password reset, MFA/SSO,
i18n locales, API v2, multipart/image preview, distributed tracing. Present (contrary to some old
status pages): account deletion, OpenAPI, dashboard, CLI, file secrets, secret requests, webhooks,
migration tooling.

### 5.6 Reusable components to build on **[V/A]**
Canonical primitives: `Store.consume`, `consume_request`, `rewrite_if_unchanged`,
`rewrite_hash_field_if_unchanged`; `Models::Secret.sign_meta!/verify_meta!` (already reused by
`SecretRequest` and `RotateKey`, with domain separation); `Crypto.encrypt/decrypt/derive/
secure_compare`; `Password`, `Ids`, `Limiter.check!/snapshot`, `Config.valid_ttl!/rate_limit!`,
`Audit.record/recent`, `Metrics.record/best_effort_failure`, `Backup.export/restore`,
`Webhook.create/emit/claim/deliver/post`, `Session.digest_key/revoke_all`. Candidate extractions
with ≥2 real call sites: a focus-on-next-tick helper (7 inline sequences in `RevealView.vue` plus
`RequestView.vue`/`ConcealView.vue`), `lib/file.ts` base64 helpers (inline in two SFCs), and an E2E
click-by-text helper. **Do not** re-extract `ttlLabel`/`sizeLabel` (already in `lib/format.ts`) or a
copy composable (`CopyButton` has one implementation).

---

## 6. Risk register (severity-ranked at this pin)

| # | Risk | Sev | Status |
| --- | --- | --- | --- |
| 1 | Bearer key in CDN/proxy logs on the deployed host; legacy key-in-path routes still mounted; only local proof of the mitigation | **Critical** | Open — host proof pending [V/D] |
| 2 | Redis publicly reachable on free tier (T-71) with a disclosed, unrotated token | **Critical** | Open — operator [D] |
| 3 | No production TLS hostname / clean preflight (T-70); overall launch verdict NO-GO | High | Open — operator [D] |
| 4 | Webhook worker never scheduled on `main`; watchdog masked by unrelated workflow success; no egress restriction; unauthenticated alert step | High | Open [V/D] |
| 5 | Webhook receivers hold live bearer capabilities | High | Accepted by design — document/scope receivers [V] |
| 6 | OpenAPI drift hides the safer body aliases and reveal 422 | Medium | Open [V] |
| 7 | Route-change/in-flight races and poisoned frontend config caches | Medium | Open [I] |
| 8 | Operator-path gaps: rotate-key has no pre/post proof, restore no dry-run | Medium | Open [V] |
| 9 | Error observability gaps (v1 unlogged, budget 429 and webhook emit uncounted), narrow datastore error class | Medium | Open [V] |
| 10 | `app.rb` 1,112 lines, flat `role`/tenancy fiction, per-worker metrics, no tracing, unpinned images | Medium | Accepted/deferred [V] |
| 11 | Doc drift (parity 66.7 vs 80.8, K-46 contradictions, stale PROPOSED header), duplicate CI step, flaky Vitest under load | Low | Open [V] |

---

## 7. Prioritized recommendations

**P0 — before any public launch (mostly operator work, not app changes)**
1. **Resolve the CDN finding on the real host.** Either remove Cloudflare for the beta or exclude
   `ClientRequestURI`/`ClientRequestPath` and bodies from Logpush, restrict log readers and verify
   proxy trust. Re-run the CDP check against the deployed origin so no request path contains a key,
   then remove or authenticate the legacy key-in-path routes for new clients.
2. **Close T-71 and rotate the disclosed token.** Record the TLS+AUTH evidence, obtain a written
   risk acceptance for a publicly reachable managed endpoint, rotate the token, update Render and
   GitHub secrets, redeploy and re-verify `/health`; purge the transcript.
3. **Complete T-70 and honour the NO-GO gate.** Production hostname + certificate, clean
   `HOST=<real-host> script/preflight.sh` output, human sign-off on protected-path edits and the
   go/no-go decision. Do not call the service "production ready" until then (AGENTS.md rule 6).
4. **Close K-46.** Merge the liveness job to `main`, make a cron run actually fire, fix the watchdog
   to check the *webhook job's* last success plus queue lag/success ratio, set `GH_TOKEN` in the
   ops alert step, and restrict worker egress to 443 with `169.254.0.0/16` blocked.

**P1 — correctness and contract hygiene (≈1–3 days each)**
5. Document the six body-key aliases and reveal `422` in `openapi.rb` and add a bidirectional
   mount/status test for them, so generated clients stop using key-in-path routes.
6. Tie in-flight reveal/submit results and peek errors to the active route key; stop caching failed
   `/config` and `/authMode` promises (retry with backoff); add unit tests for these views.
7. Add a current-key decrypt preflight and a post-rotation decrypt check to `ots rotate-key`, and a
   `--dry-run` to `ots restore`; keep the existing `--force`/namespace/schema guards.
8. Emit an audit event on passphrase-budget 429 and count webhook `emit` failures via
   `Metrics.best_effort_failure`; log `unhandled_error` in the v1 branch too; broaden
   `datastore_error?` to deliberate Redis command-error classes.
9. Treat webhook receivers as capability holders: document it in `API.md`/`SECURITY.md`, and
   restrict who can create endpoints (already owner-scoped) and which events are subscribed.

**P2 — maintainability/ops**
10. Update stale "current" figures (`README.md:233`, `docs/GO_LIVE_HANDOFF.md`,
    `DESIGN_SYSTEM.md:95`, `plugin.json`), label K-46 docs as historical where fixed, and remove the
    duplicate CI `test:mobile` step.
11. Stop logging capabilities from E2E scripts; move base64 helpers into `lib/file.ts` with unit
    tests; fix the file-select/submit race and file-mode reset focus; stop E2E timing flake by
    raising the per-test timeout or reusing one jsdom worker.
12. Split route helpers out of `app.rb` on the next feature; generalize the HEAD side-effect guard;
    publish a digest-pinned image; decide whether to enforce `role` at the Roda boundary or remove
    the field until organizations land.
13. Add time-based audit retention and queue-lag alerts; decide whether per-worker metrics without
    tracing meet the target SLA.

**Do not** add Rails, an ORM, a job queue service or a second web framework — none of the open risks
are caused by those choices, and D-001/D-002/D-003 still hold.

---

## 8. Verification evidence (commands actually run in this audit)

| Command | Result |
| --- | --- |
| `git rev-parse HEAD` / `git status --short` | `b5fe5a69b8625d70eea8ce3d111625ecd835137c`; clean tree |
| `git log --oneline 2158b9a..HEAD \| wc -l`; `git diff --shortstat 2158b9a..HEAD` | 15 commits; 242 files, 19,699 insertions, 1,536 deletions |
| `docker run -d --rm --name ots-audit-redis -p 6399:6379 redis:7.4-alpine` | throwaway Redis up; DB 15 only |
| `docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle -e BUNDLE_PATH=/bundle -w /app ots-dev bundle exec rspec` | First attempt: **307 examples, 74 failures**, all `ECONNREFUSED 127.0.0.1:6399` (test Redis not reachable from that container at startup) — environment, not app. Rerun of the identical command: `RSPEC_EXIT=0`, **307 examples, 0 failures** in 1 m 32.05 s (`/tmp/opencode/audit-rspec2.log`) |
| `npm --prefix frontend run test` | First run: 34/35 (one 5 s timeout in `DashboardView.test.ts`); isolated rerun 2/2 in 2.178 s; full rerun: **8 files, 35 tests passed** in 30.81 s |
| `npm --prefix frontend run typecheck` | clean (`vue-tsc --noEmit`) |
| `npm --prefix frontend run build` | clean; `index.html` 1.52 kB, CSS 23.07 kB (gzip 5.62), JS 253.93 kB (gzip 81.46); only zod comment-annotation warnings |
| `grep -rE '^\s*(it\|specify)\b' spec --include='*_spec.rb' \| wc -l` | **307** static example blocks — matches executed suite |
| `python3 ~/.agents/skills/replica-diff/parity.py replica/features.csv` | **Parity: 80.8 / 100**, must-haves 11/11 |
| `wc -l lib/onetime/web/app.rb`; `grep -n '\brole\b' lib/onetime/web/app.rb` | **1112** lines; no match (role unwired) |
| `grep -c` for six body-key aliases in `openapi.rb` | **0** for each (aliases undocumented) |
| `sed -n` of `preflight_selftest.sh`, `compose.yaml`, `reveal_secret.rb`, `session.rb`, `request_logger.rb`, `ci.yml`, `ops-free-tier.yml`, `GO_LIVE_REMINDER.md` | verified guards, ordering, redaction and worker status — see §5 |
| `ls .claude/agents/*.md`, `find .claude/skills -name SKILL.md`, `ls .claude/commands/*.md`, `git check-ignore -v .claude` | 104 / 327 / 98; ignored via `.gitignore:33` |

Not re-run here (documentation or specialist evidence only **[D/A]**): TLS rehearsal, preflight
self-test, load test, brand sweep, backup/restore drill, GitHub Actions runs, browser journeys,
production/staging host probes. Their recorded outputs are in `TASKS.md`, `PRODUCTION_READINESS.md`,
`SECURITY_AUDIT.md`, `INFRASTRUCTURE_SECURITY.md`, `STAGING_TEST_REPORT.md` and
`GO_LIVE_REMINDER.md`. Staging PASS is preparation, not production proof. One additional open
verification gap: whether Roda's `plugin :public` preserves `X-Request-Id` on static-asset responses
(`web/app.rb:39-57,122-128`) remains **unverified** — no Roda gem source is installed on this host
and no runtime static-asset response was captured.

---

## 9. What this audit does not claim

- It does **not** call the deployment launch-ready: T-70, T-71, K-46, token rotation and the CDN
  decision have no production evidence; `GO_LIVE_REMINDER.md` verdict is **NO-GO** **[D]**.
- It does **not** claim a second-key/zero-knowledge model — the passphrase is an access gate under
  an instance-wide key (D-012).
- It does **not** claim parity beyond the measured 80.8/100, nor that every deferred feature is
  implemented, nor that operator-only controls were independently executed here.
- Runtime race findings in §5.2 are **[I]** (code reasoning), not reproduced in a browser.

**Open questions for a human:** (1) CDN decision and deployed-path proof; (2) written acceptance of
publicly reachable managed Redis plus token rotation; (3) production hostname/preflight sign-off;
(4) K-46 schedule, watchdog fix and egress restriction; (5) whether webhook receivers may hold live
capabilities; (6) enforce or remove the unused `role` field; (7) publish a digest-pinned image.

---

## Appendix A — Complete `.claude/` inventory at this pin **[V]**

Generated from the filesystem; git-ignored generic ECC install (see §2). Names only — no
project-specific configuration is implied by presence here.

**All 104 agents** (`.claude/agents/*.md`):

  a11y-architect, agent-evaluator, architect, bengali-reviewer, build-error-resolver, chief-of-staff
  code-architect, code-explorer, code-reviewer, code-simplifier, comment-analyzer, commit-reviewer
  conversation-analyzer, cpp-build-resolver, cpp-reviewer, csharp-reviewer, dart-build-resolver
  database-reviewer, devrel-api, devrel-docker, devrel-docs, devrel-integration, devrel-sdk
  django-build-resolver, django-reviewer, doc-updater, docs-lookup, e2e-runner, fastapi-reviewer
  flutter-reviewer, frontend-api, frontend-create, frontend-dashboard, frontend-landing
  frontend-recipient, frontend-responsive, fsharp-reviewer, gan-evaluator, gan-generator
  gan-planner, gdscript-reviewer, go-build-resolver, go-reviewer, harmonyos-app-resolver
  harness-optimizer, healthcare-reviewer, homelab-architect, java-build-resolver, java-reviewer
  kotlin-build-resolver, kotlin-reviewer, loop-operator, marketing-agent, mle-reviewer
  network-architect, network-config-reviewer, network-troubleshooter, opensource-forker
  opensource-packager, opensource-sanitizer, performance-optimizer, php-reviewer, planner
  pr-test-analyzer, python-reviewer, pytorch-build-resolver, qa-api, qa-auth, qa-browser, qa-edge
  qa-responsive, qa-unit, quality-backend, quality-database, quality-deps, quality-frontend
  rag-pipeline-reviewer, react-build-resolver, react-reviewer, refactor-cleaner, release-backend
  release-docs, release-frontend, release-infra, release-product, release-security, ruby-reviewer
  rust-build-resolver, rust-reviewer, security-api, security-auth, security-crypto
  security-database, security-reviewer, security-threat-model, seo-specialist, silent-failure-hunter
  spec-miner, swift-build-resolver, swift-reviewer, tdd-guide, type-design-analyzer
  typescript-reviewer, vue-reviewer

**All 327 skills** (`.claude/skills/<name>/SKILL.md`):

  accessibility, agent-architecture-audit, agent-eval, agent-harness-construction
  agent-introspection-debugging, agent-payment-x402, agent-runtime-gateway-smoke-test
  agent-security-hardening, agent-self-evaluation, agent-sort, agentic-engineering, agentic-os
  ai-first-engineering, ai-regression-testing, android-clean-architecture, angular-developer
  api-connector-builder, api-design, architecture-decision-records, article-writing
  automation-audit-ops, autonomous-agent-harness, autonomous-loops, backend-patterns, benchmark
  benchmark-methodology, benchmark-optimization-loop, bengali-nlp, blender-motion-state-inspection
  blueprint, brand-discovery, brand-voice, brownfield-retrospective, browser-qa, bun-runtime
  canary-watch, carrier-relationship-management, change-impact, cisco-ios-patterns, ck
  click-path-audit, clickhouse-io, code-tour, codebase-onboarding, codehealth-mcp, coding-standards
  competitive-platform-analysis, competitive-report-structure, compose-multiplatform-patterns
  config-gc, config-health, configure-ecc, connections-optimizer, content-engine
  content-hash-cache-pattern, context-and-decisions, context-budget, continuous-agent-loop
  continuous-learning, continuous-learning-v2, contract-first, conventional-commit-review
  cost-aware-llm-pipeline, cost-tracking, council, council-multi-model
  counterparty-channel-discipline, cpp-coding-standards, cpp-testing, crosspost, csharp-testing
  customer-billing-ops, customs-trade-compliance, dart-flutter-patterns, dashboard-builder
  data-scraper-agent, data-throughput-accelerator, database-migrations, deep-research
  deepseek-harness-setup, defi-amm-security, delivery-gate, deployment-patterns, design-system
  dev-team, devfleet, django-celery, django-patterns, django-security, django-tdd
  django-verification, dmux-workflows, docker-patterns, docs-governance, documentation-lookup
  dotnet-patterns, dynamic-workflow-mode, e2e-testing, ecc-contribution-review, ecc-guide
  ecc-recipes, ecc-tools-cost-audit, email-ops, energy-procurement, enterprise-agent-ops
  error-handling, esign-field-placement, eval-harness, evm-token-decimals, exa-search, fal-ai-media
  fastapi-patterns, finance-billing-ops, flox-environments, flutter-dart-code-review
  foundation-models-on-device, frontend-a11y, frontend-design-direction, frontend-patterns
  frontend-slides, fsharp-testing, gan-style-harness, gateguard, generating-python-installer
  git-workflow, github-ops, godot-patterns, godot-testing, golang-patterns, golang-testing
  google-workspace-ops, growth-log, healthcare-cdss-patterns, healthcare-emr-patterns
  healthcare-eval-harness, healthcare-phi-compliance, hermes-imports, hexagonal-architecture
  hipaa-compliance, homelab-network-readiness, homelab-network-setup, homelab-pihole-dns
  homelab-vlan-segmentation, homelab-wireguard-vpn, hookify-rules, i18n-sync, inherit-legacy-style
  intent-driven-development, inventory-demand-planning, investor-materials, investor-outreach
  ios-icon-gen, issue-review, iterative-retrieval, ito-baskets, ito-compute, ito-inference
  ito-training, java-coding-standards, jira-integration, jpa-patterns, knowledge-ops
  kotlin-coroutines-flows, kotlin-exposed-patterns, kotlin-ktor-patterns, kotlin-patterns
  kotlin-testing, kubernetes-patterns, laravel-patterns, laravel-plugin-discovery, laravel-security
  laravel-tdd, laravel-verification, latency-critical-systems, lead-intelligence, leanrea
  liquid-glass-design, living-docs-governance, llm-trading-agent-security
  logistics-exception-management, loop-design-check, mailtrap-email-integration
  make-interfaces-feel-better, manim-video, market-research, marketing-campaign
  master-agreement-generator, mcp-dependency-review, mcp-server-patterns, messages-ops
  ml-adoption-playbook, mle-workflow, module-governance, module-regression, motion-advanced
  motion-foundations, motion-patterns, mybatis-patterns, mysql-patterns, nanoclaw-repl
  nasiko-control-plane, nestjs-patterns, netmiko-ssh-automation, network-bgp-diagnostics
  network-config-validation, network-interface-health, nextjs-turbopack, nodejs-keccak256
  nutrient-document-processing, nuxt4-patterns, openclaw-persona-forge, opensource-pipeline
  operator-approval-loop, orch-add-feature, orch-build-mvp, orch-change-feature, orch-fix-defect
  orch-pipeline, orch-refine-code, osint-investigation, parallel-execution-optimizer, perl-patterns
  perl-security, perl-testing, plan-canvas, plan-orchestrate, plankton-code-quality
  platform-factory, postgres-patterns, prediction-market-oracle-research
  prediction-market-risk-review, prisma-patterns, product-capability, product-lens, production-audit
  production-scheduling, project-flow-ops, prompt-caching-strategy, prompt-optimizer
  python-patterns, python-testing, pytorch-patterns, quality-nonconformance, quarkus-patterns
  quarkus-security, quarkus-tdd, quarkus-verification, rails-patterns, rails-security
  ralphinho-rfc-pipeline, react-native-patterns, react-patterns, react-performance, react-testing
  recsys-pipeline-architect, recursive-decision-ledger, redis-patterns, regex-vs-llm-structured-text
  remotion-video-creation, repo-scan, research-ops, returns-reverse-logistics, roundhouse-x402
  rules-distill, rust-patterns, rust-testing, safety-guard, santa-method
  scientific-db-openalex-database, scientific-db-pubmed-database, scientific-db-uspto-database
  scientific-pkg-gget, scientific-thinking-literature-review, scientific-thinking-scholar-evaluation
  search-first, security-bounty-hunter, security-review, security-scan, seo
  short-video-distribution, skill-comply, skill-host-compat, skill-scout, skill-stocktake
  social-graph-ranker, social-publisher, springboot-patterns, springboot-security, springboot-tdd
  springboot-verification, story-lifecycle, strategic-compact, swift-actor-persistence
  swift-concurrency-6-2, swift-protocol-di-testing, swiftui-patterns, taste, taste-application
  taste-distillation, tasteforge-video, tdd-workflow, team-agent-orchestration, team-builder
  terminal-opener, terminal-ops, terraform-patterns, test-collaboration, tinystruct-patterns
  token-budget-advisor, token-card, typescript-patterns, ui-demo, ui-to-vue, uncloud, unified-memory
  unified-notifications-ops, verification-loop, video-editing, videodb, visa-doc-translate
  vite-patterns, vue-patterns, web-perimeter-owasp-2025-audit, windows-desktop-e2e
  workspace-surface-audit, x-api, yoruba-localization-testing

**All 98 commands** (`.claude/commands/*.md`):

  aside, astra-review, auto-update, build-fix, checkpoint, code-review, cost-report, cpp-build
  cpp-review, cpp-test, ecc-guide, epic-claim, epic-decompose, epic-publish, epic-review, epic-sync
  epic-unblock, epic-validate, evolve, fastapi-review, feature-dev, flutter-build, flutter-review
  flutter-test, gan-build, gan-design, go-build, go-review, go-test, gradle-build, harness-audit
  hookify, hookify-configure, hookify-help, hookify-list, instinct-export, instinct-import
  instinct-status, issue-review, jira, kotlin-build, kotlin-review, kotlin-test, learn, learn-eval
  loop-start, loop-status, marketing-campaign, model-route, multi-backend, multi-execute
  multi-frontend, multi-plan, multi-workflow, orch-add-feature, orch-build-mvp, orch-change-feature
  orch-fix-defect, orch-refine-code, orch-review, plan, plan-canvas, plan-prd, pm2, pr, project-init
  projects, promote, prp-commit, prp-implement, prp-plan, prp-pr, prp-prd, prune, python-review
  quality-gate, react-build, react-review, react-test, refactor-clean, resume-session, review-pr
  rust-build, rust-review, rust-test, santa-loop, save-session, security-scan, sessions, setup-pm
  skill-create, skill-health, skill-host-compat, test-coverage, token-card, update-codemaps
  update-docs, vue-review
