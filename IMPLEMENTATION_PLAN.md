# Implementation plan — OneShotLink

**Date:** 2026-11-24 · **Baseline:** HEAD `b5fe5a69b8625d70eea8ce3d111625ecd835137c`; application source at HEAD, working-tree changes are documentation only.
**Architectural basis:** [ARCHITECTURE.md](ARCHITECTURE.md). **Requirements:** [PRD.md](PRD.md), [FEATURE_MATRIX.md](FEATURE_MATRIX.md) §5–§6. **Decisions:** [docs/DECISIONS.md](docs/DECISIONS.md).

**Status legend:** `DONE` (executed and evidenced) · `READY` (no decision/approval needed) · `DECISION` (blocked on a recorded product decision) · `APPROVAL` (blocked on human review of a protected path) · `OPERATOR` (host action) · `TODO` · `DEFER`.

Every milestone ends with a verifiable command. No phase is called done on inspection alone. Ruby is absent on the host: backend specs run in the `ots-dev` image against Redis DB 15 (never `FLUSHALL`). No agent deploys, pushes, rotates `SECRET`, restores into a live instance, or edits a protected path without approval.

---

## 1. Current state (executed, not assumed)

| Evidence | Result |
|---|---|
| `git rev-parse HEAD` | `b5fe5a69b8625d70eea8ce3d111625ecd835137c` (10 commits past the old matrix baseline `741e71f`) |
| `git status --short` | Docs only: `COMPETITOR_RESEARCH.md`, `FEATURE_MATRIX.md`, `PROJECT_AUDIT.md`, `docs/competitor-posture.html`, `docs/product-engineering-posture.*` |
| Backend suite | `docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle -e BUNDLE_PATH=/bundle -w /app ots-dev bundle exec rspec` → **342 examples, 0 failures** (Redis 6399/15; see `TESTING.md` for the latest seed) |
| Frontend | `npm --prefix frontend run test` → **35/35** (isolated run; a concurrent-run 5s timeout was CPU contention, not behavior); `vue-tsc --noEmit` clean; build 253.93 kB JS / 23.07 kB CSS |
| Clone gates | `parity.py` → **80.8/100**, 11/11 must-haves; `script/brand-sweep.sh` → clean |
| Journeys/a11y | 8 committed `e2e/*.mjs`; axe gate has a non-vacuous `image-alt` negative control (`e2e/a11y.mjs:158-183`) |
| Protected paths | `crypto.rb`, `password.rb`, `models/session.rb`, `web/app.rb`, `compose.yaml`, `Dockerfile`, `config.ru`, `config/puma.rb`, `.github/workflows/`, `script/preflight*.sh`, `auth/`, `payments/`, `secrets/`, credentials, `*.pem`/`*.key` — human approval before editing |
| Open gates | T-70 production TLS, T-71 Redis isolation, K-46 worker schedule/monitor (liveness monitor merged to `main` in `5d85119`, 0 scheduled runs, check masked by manual dispatch), disclosed staging token rotation (`GO_LIVE_REMINDER.md:45-49`) |
| Contract state | B1/B2/B4 **resolved**; B17/B18/B3 **resolved (T-152)** — 7 aliases + `label` documented, bidirectional mount gate with negative control, 9 alias integration examples; full suite 328/0 |

Documentation debt corrected by this plan's milestones: 180/227/285/303-style spec counts and "OpenAPI/file secrets not implemented" statements in older docs; `ARCHITECTURE.md`'s pre-`b5fe5a6` claims (9 rate scopes, no CLI conceal/reveal, half-complete key catalogue); `SECURITY_AUDIT.md`'s v2-MAC wording. Code and executed commands are the source of truth.

---

## 2. Dependency graph

```
[OPERATOR, parallel, no code]  rotate disclosed token · T-70 TLS · T-71 firewall/acceptance · K-46 schedule + monitor
        │ unblocks any "production ready" claim; does not block code
        ▼
M1 Contract fidelity (B17/B18 + alias specs) ─┐  **DONE (T-152)**
M2 Multibyte password fix (B16) ───────────────┤ done in frontend pass (T-151)
M3 Fail-safe reveal + preview-safe copy/journeys ─┤ (depends on M1 for machine-checkable claim)
M4 CI log hygiene (B19) + webhook emit counter (B20) ─┘  B20 DONE (T-152); B19 open
        ▼
[PRODUCT DECISIONS → docs/DECISIONS.md]
  D-token API model? · Expired/Orphaned receipt states? · file answers/passphrase? · audit retention + scrape rule?
        │            │                    │                    │
  M5 tokens      M6 receipt states   M7 richer requests   M8 ops/doc hardening
  (APPROVAL)     (phased data shape) (APPROVAL)           (B12/B21/B23–B25)
        └────────────┬────────────┬───────────────┘
                     ▼
 M9 P2 pure-frontend (generator, QR/mailto) · M10 file cap/previews · M11 /llms.txt + types · M12 i18n
                     ▼
 Go-live gate repeat → human deploy → DEFER (orgs, SSO, client-side encryption, view budgets)
```

**Sequencing rules:** no new API surface before M1 makes the contract truthful; no record-shape change before a recorded decision and a phased expand→migrate→contract plan; no protected-path edit without approval; one concern per change; new specs must be seen **red** before the fix. No schema change is needed for M1–M4 (database review confirmed at HEAD).

---

## 3. Completed work (condensed — detail in ROADMAP.md / TASKS.md)

| Milestone | Status | Evidence |
|---|---|---|
| M0–M6 runnable core, lifecycle, UI slice, packaging, simple accounts, verification, brand, in-repo ops | **DONE** | 328 specs at HEAD (307 at the original milestone), 8 journeys, hardened Compose, TLS rehearsal, preflight self-test, load test exactly once |
| File secrets (T-116), inbound requests (T-117), signed webhooks (T-118) | **DONE** | `e2e/file.mjs`, `e2e/requests.mjs`, `webhook_spec.rb` |
| OpenAPI fidelity B1/B2/B4, backup format 2 + schema marker, migration substrate, SA-06/16/22, endpoint-scoped deliveries (B8), strict v3 MAC incl. request objects, D-012b per-secret budget, D-retention, D-queue, receipt lifecycle (D-017) | **DONE** | `TASKS.md` T-119/T-120/T-130/T-131; `FEATURE_MATRIX.md` §5.1 |
| T-150 hash links + 7 body-key aliases, CLI `conceal`/`reveal`/`audit`, webhook liveness monitor | **DONE locally** | `b5fe5a6`, `1365c4b`, `5d85119`; deploy proof pending |
| Defect B13 (restore allowlist), B15 first half (`fetch_submission`), B5 (answer echo) | **RESOLVED** | `FEATURE_MATRIX.md` §5.1 |

---

## 4. Next increment — milestones, steps, acceptance

### M1 — Contract fidelity (READY) — effort S — **do first**

| Step | Files | Acceptance |
|---|---|---|
| 1.1 | `lib/onetime/web/openapi.rb` | Document all seven mounted body-key aliases with `{"key":...}` (and optional `passphrase`/`secret`) request bodies and the same responses as their path equivalents — request preview/respond/reveal (`app.rb:857-874`), guest preview/reveal (`:958-968`), **owner reveal** (`:999-1005`), owner burn (`:1007-1014`). |
| 1.2 | `openapi.rb:789-796` | Add `label` to `RevealResponse.metadata` (runtime returns it at `secret_requests.rb:120-126`; `API.md:360` documents it). |
| 1.3 | `API.md:321-326` | Add the missing `POST /api/v3/secret/reveal` owner alias to the six-row alias table. Fix `:272` "only route that spends a secret" (owner reveal and v1 also spend). |
| 1.4 | `spec/integration/openapi_spec.rb`, new alias specs | Add a **reverse** `mounted ⇒ documented` check with a negative control (inject a mounted-but-undocumented route; the gate must fail). Keep legitimate domain 404s and `/metrics`-when-disabled passing; do not detect drift by "not 404". Add integration examples for all seven aliases (currently zero). |
| 1.5 | `FEATURE_MATRIX.md`, `TASKS.md`, `API.md`, `CHANGELOG.md` | Record B17/B18 as resolved; keep the log-hygiene claim scoped to v3 + local proof until deploy verification. |

**Status:** DONE (T-152). **Acceptance command:** `docker run … ots-dev bundle exec rspec spec/integration/openapi_spec.rb spec/integration/secrets_api_spec.rb` → green; full suite 328+/0; `git grep -E 'secret/preview|secret/burn|requests/reveal' -- spec` → non-zero; negative control seen red before the fix.

### M2 — Multibyte password correctness (READY) — effort S

| Step | Files | Acceptance |
|---|---|---|
| 2.1 | `frontend/src/views/DashboardView.vue:647` | Delete the repo's only `minlength="12"`; rely on the `TextEncoder` byte check at `:276` (D-014). A 6-char CJK password (18 UTF-8 bytes) can be set via change-password; an 11-byte ASCII password is still rejected. |
| 2.2 | `e2e/accounts.mjs` (CJK case at `:126-135`) | Extend the journey: signup with a CJK password → change password to another CJK value → signout → signin with the new value. |
| 2.3 | `FEATURE_MATRIX.md`, `CHANGELOG.md` | Record B16 as resolved and the byte-correct-copy opportunity as unblocked. |

**Acceptance command:** `git grep -n 'minlength' frontend/src` → 0; `npm --prefix frontend run test`, `typecheck`, `build` → green; new e2e step exercised (browser run by operator or committed journey evidence).

### M3 — Verifiable differentiators: copy + journeys (READY, depends on M1) — effort S

| Step | Files | Acceptance |
|---|---|---|
| 3.1 | `site/index.html`, `DESIGN_SYSTEM.md`, `docs/SDK.md` | Add precise copy: "a failed reveal never burns the secret" and "preview cannot consume" — **v3 only** (frozen v1 GET consumes). No "zero-knowledge"/"server cannot decrypt"/"production ready". |
| 3.2 | `e2e/journey.mjs`, `e2e/states.mjs` | Commit a scanner/prefetch-simulation step: GET/HEAD a link, assert no consume; wrong passphrase, assert record intact; replay, assert 404. |
| 3.3 | `e2e/requests.mjs` | Copy the "single submission, no second-answer window" property (`store.rb:67-78`, `requests_spec.rb:239-270`) — say "single submission", not "authenticated intake". |
| 3.4 | `e2e/webhooks.mjs` | Extend to HTTP delivery + HMAC signature verification to close the journey gap (currently create→event→queued panel only). |

**Acceptance command:** RSpec `secrets_api_spec.rb` + `requests_spec.rb` + `webhooks_spec.rb` green; copy-rule greps (`zero.?knowledge`, `production[- ]ready`) → negations only.

### M4 — Observability and log hygiene (READY / small) — effort S

| Step | Files | Acceptance |
|---|---|---|
| 4.1 | `webhook.rb:170-173`, `metrics.rb:16` | Increment `Metrics.best_effort_failure(operation: "webhook")` on emit failure; add `webhook` to the operation whitelist if needed. Red spec fails without it. `/metrics` exposes `onetime_best_effort_failures_total{operation="webhook"}`. |
| 4.2 | `e2e/journey.mjs:240`, `e2e/requests.mjs:90`, `e2e/a11y.mjs:63` | Stop printing `link`/`fileLink`, bare `key` and reveal-state `url`; log `{ok, errors}` and state names only. Add a CI grep gate over committed journey logs for `/#/secret/<key>`. |
| 4.3 | `spec/unit/request_logger_spec.rb` | Negative controls for alias keys and multi-shaped keys; assert no request body is logged. |

**Acceptance command:** `docker run … ots-dev bundle exec rspec spec/unit/webhook_spec.rb spec/unit/request_logger_spec.rb` → green; `grep -nE 'link|fileLink|url' e2e/*.mjs | grep console.log` → no capability values.

### M5 — Bearer API tokens (DECISION + APPROVAL) — effort M/L

**Decision first (D-token):** model, scopes, revocation, whether owner routes accept cookie **or** token. Constraints: cookie path keeps `verify_csrf!`; token cannot bypass `require_accounts!`/`require_session!`; guest routes unchanged; digest at rest + `Crypto.secure_compare`; new named rate scope; constant-time compare on missing/short token; no token in logs/URLs/argv/webhooks; explicit least-privilege checks on every new route.

| Step | Files | Acceptance |
|---|---|---|
| 5.1 | new `models/api_token.rb` + logic, `web/app.rb` (APPROVAL), `openapi.rb`, `SECURITY.md` | Token-auth create/reveal works; cross-site cookie mutation still 403; guest routes unchanged; OpenAPI `http/bearer` scheme applied to the intended operations only. |
| 5.2 | specs | Token issue/list/revoke, digest-at-rest, scope isolation, rate limit by token, immediate revocation; no token in audit `detail`. |

### M6 — Expired/Orphaned receipt states (DECISION) — effort M

Decision on state names and retention first. Then: extend the receipt status enum (`api.ts:21-30`, `DashboardView.vue:438-441`), add server-side state derivation (`models/secret.rb`, `app.rb` owner receipts — protected), update `openapi.rb`, add a spec + browser assertion. **Phased data work:** additive fields only; no rewrite of `secret:object:*` bytes (CAS compares them); `bin/ots migrate --dry-run` on a copy before any apply.

### M7 — Richer inbound requests (DECISION + APPROVAL) — effort M

File answers, passphrase, substitution fingerprint. Requires an `AUTH_MODE`/request-mode decision; public preview/respond already work in default disabled mode with rate limits (`app.rb:857-866`), so the decision is about new answer shapes, not opening access. Data-shape change → expand→migrate→contract. Protected `app.rb` edit needs approval.

### M8 — Ops and documentation hardening (mixed) — effort S

| Step | Files | Acceptance |
|---|---|---|
| 8.1 | `web/app.rb:342` (APPROVAL) | Use `Ids::MAX_KEY_BYTES` instead of literal `128`; boundary spec 128 accepted / 129 rejected (B21). |
| 8.2 | `web/app.rb` (APPROVAL) + specs | Operator read path for `Audit.recent` over HTTP (B12); CLI `ots audit` already exists. |
| 8.3 | docs only | Reconcile `SECURITY_AUDIT.md` v2→v3 MAC wording, spec counts (307→328 backend, 35→40 Vitest, 8 journeys), `PRD.md` file/webhook flags, `DATABASE.md:43-44` limiter window (900 s passphrase), `ARCHITECTURE.md` historical rows. Record an audit-retention and metrics-aggregation ruling in `docs/DECISIONS.md` — **no TTL claim in copy until implemented**. |
| 8.4 | `webhook.rb:359-365` | Make a late `Webhook.mark` TTL-preserving so an expired delivery hash is not resurrected without a TTL; red→green spec. |

### M9–M12 — P2 (each with its own gate)

- **M9 generator + QR/`mailto:` share** — pure frontend, Web Crypto, no new dep; Vitest/typecheck/build + journey. **READY**.
- **M10 larger/multi-file + sanitized previews** — raise `MAX_FILE_BYTES` ↔ `MAX_SECRET_BYTES` together (`conceal_secret.rb:14-18`); protected `app.rb`; a sanitizer needs a `docs/DECISIONS.md` entry + canonical check (AGENTS rule 8); strict CSP, no `v-html`. **APPROVAL + DECISION**.
- **M11 `/llms.txt` + generated types** — static route in protected `app.rb` (APPROVAL); generate from the served document, no second contract file; depends on M1. Do not claim `/mcp`. **APPROVAL**.
- **M12 i18n** — new npm dependency decision; 7 views + 6 components; RTL and `<html lang>`; T-64 is the status-of-record slot. **DECISION**.

---

## 5. Decisions needed before implementation

| ID | Decision | Unblocks | Owner |
|---|---|---|---|
| D-token | API-token model, scopes, revocation; security constraints in M5 | M5 | Product + security |
| D-receipt-states | Names/retention for Expired/Orphaned; is a separate receipt token in scope? (D-017 says no token decision yet) | M6 | Product |
| D-request-answer | File answers / passphrase / fingerprint semantics for inbound requests | M7 | Product + security |
| D-retention-window | Concrete audit retention window and scrape aggregation rule (D-retention recorded the HMAC design; no TTL exists) | M8.3 | Security + ops |
| D-preview-sanitizer | Sanitizer package choice for previews, if M10 proceeds | M10 | Product + engineering |

Already resolved (do not re-litigate): D-012/D-012b (passphrase gate + per-secret budget), D-retention (daily HMAC IP), D-queue (7-day webhook TTL), C2 (public request preview/respond), D-017 (receipt lifecycle), D-018 (hand-written examples), D-metrics (token-gated `/metrics`), D-TLS/FW.

---

## 6. Operator actions (no agent execution)

1. **Rotate the disclosed staging token** — new Upstash token, update Render/GitHub secrets, redeploy, `/health` reverify, purge transcripts. Gate: `curl -fsS https://<staging>/health` → 200; `gh secret list` shows updated names.
2. **T-70** — terminate TLS on a real hostname; `SSL=true`, `HOST`, `TRUST_PROXY=true`, `TRUSTED_PROXIES`. Gate: `HOST=https://<host> script/preflight.sh` → exit 0 with **0 skips**, output recorded in `docs/GO_LIVE_HANDOFF.md`.
3. **T-71** — host firewall for the fixed Redis subnet (`script/host-firewall.sh`); or, on the managed path, signed acceptance of TLS+AUTH substitute controls with the scope wording reconciled. Gate: `nc -zv <redis-ip> 6379` fails while create/reveal works; `script/tls-rehearsal.sh --with-redis` → PASS.
4. **K-46** — merge the CI liveness monitor to `main`, schedule `bin/ots webhooks:work`, restrict egress (443 only, block `169.254.0.0/16`), re-evidence a signed delivery. Gate: `gh run list --workflow=ops-free-tier.yml` shows scheduled runs; a queued event is delivered and its HMAC verifies.
5. **T-150 deploy proof** — on the deployed host, opening `/#/secret/<key>` emits only `POST /api/v3/guest/secret/preview`, no key in any request path, and CDN logs exclude URI/body. Gate: CDP/network log captured in `GO_LIVE_REMINDER.md`.
6. **Human review** — approve protected-path edits in M5, M6, M7, M8.1/M8.2, M10, M11. Never auto-deploy, rotate `SECRET`, or restore into a live instance.

---

## 7. Acceptance gate (run on every milestone)

```bash
# Backend (Redis DB 15 only — never FLUSHALL)
docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle \
  -e BUNDLE_PATH=/bundle -w /app ots-dev bundle exec rspec     # expect 328+/0

# Frontend
npm --prefix frontend run test      # 35+/0
npm --prefix frontend run typecheck
npm --prefix frontend run build

# Packaging / clone gates
docker build -t ots-prod .
SECRET=$(openssl rand -hex 32) docker compose config --quiet
script/brand-sweep.sh
python3 ~/.agents/skills/replica-diff/parity.py replica/features.csv

# New-behavior evidence
# - every new spec was seen failing before the fix (red → green)
# - changed HTTP path exercised by curl or a committed e2e journey with output pasted
# - no secret material in code, logs, fixtures or docs
# - copy-rule greps: zero affirmative "zero-knowledge"/"production ready" claims
```

---

## 8. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Contract drift recurs after M1 | Generated clients parse wrong shapes; log-hygiene claim unverifiable | Bidirectional mount gate with negative control; OpenAPI is the only source of truth; alias specs pinned |
| Record-shape change breaks CAS/MAC | Silent data loss | No shape change in M1–M4; for M6/M7 use expand→migrate→contract, never rewrite `secret:object:*` bytes; dry-run on a copy; red→green concurrency specs |
| Protected-path edit without approval | Process violation | Explicit approval gate per step; diff reviewed before editing |
| Webhook backlog with no worker | Unbounded Redis growth, lost events | K-46 before new event types; M4.1 failure counter; queue is 7-day score-pruned |
| Preview sanitizer reintroduces XSS | Credential theft | No `v-html`, strict CSP, canonical-package check before any sanitizer dependency |
| Documentation drift recurs | False status claims | Same-change updates to TASKS, FEATURE_MATRIX, API/DATABASE, CHANGELOG, ARCHITECTURE and this plan; code + command output win |
| Operator gates remain open | No public launch | NO-GO copy until T-70/T-71/K-46 and token rotation are evidenced |

---

## 9. Status-of-record updates required in every change

`TASKS.md` (stable IDs, never renumber), `replica/features.csv` (`clone` column), `FEATURE_MATRIX.md` (status + priority), `API.md` / `DATABASE.md` (contracts and shapes), `SECURITY.md` / `SECURITY_AUDIT.md` (controls and residuals), `CHANGELOG.md` (user-visible behavior), `ARCHITECTURE.md` (boundaries), `docs/DECISIONS.md` (new decisions) and this plan (milestone state). A feature moves to DONE only with a passing spec **and** an executed command.

---

## 10. Deferred (explicitly not scheduled)

Organizations/RBAC/SSO/MFA/WebAuthn (D-003), custom domains/branding, billing, public SaaS/multi-region, client-side encryption or zero-knowledge claims (D-012), multiple storage backends, discussions/Markdown/JSON-LD compatibility, destruction email, view-count budgets, 27-locale i18n (status slot T-64), and a product MCP server (D-011 sketches config only; `/mcp` is not a verified competitor fact).

---

## 11. Product-engineering artifact

Two complementary **@stageshow** stills coordinate this plan with product engineering:

- `docs/product-engineering-posture.html` + `.png` — one cropped architecture/planning window (boundaries that hold, shipped MVP, next-increment milestones with dependencies and priority) and one straddling evidence card (307 backend / 0 failures, 35 Vitest / 8 journeys, parity 80.8 / 11/11 must-haves, NO-GO).
- `docs/architecture-posture.html` + `.png` — one cropped implementation-plan window (byte-correct password, contract truth, operator gates, fail-safe reveal copy, webhook reliability) with the honest status card (NO-GO; passphrase ≠ E2EE).

Both were rendered at 1030×560 with `google-chrome --headless=new --no-sandbox --window-size=1030,560 --screenshot`, confirmed as valid 1030×560 RGB PNGs, and visually checked for crop, hierarchy, clipping and label wraps. Both are catalogued in `docs/stageshow/README.md`. They illustrate this plan and `ARCHITECTURE.md`; neither reproduces competitor UI or depicts a deployed product.
