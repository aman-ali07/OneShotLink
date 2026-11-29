# Changelog

All notable changes to this project will be documented here. Format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

Entries marked **verified** were exercised by a passing spec or a live request. Spec counts in
older entries are point-in-time snapshots; the current total is recorded in `TESTING.md`.

## [Unreleased]

### Zero-budget posture (2026-11-29) — documented, no deploy

- Six parallel read-only research lanes produced `docs/ZERO_BUDGET_UNTIL_TRAFFIC.md`: ranked $0
  workarounds for TLS/hostname, Redis isolation, webhook scheduling, token rotation and release
  sign-off, plus 70–80% usage triggers for spending after traffic and a human-only runbook.
- Corrected stale gate claims from live evidence: `origin/main` (`ba659a9`) already carries the
  `worker-liveness` job, and a fresh HEAD checkout runs 307 backend examples (full tree: 342).
- Staged the two required spec files index-only (reversible); CI still needs a human commit.
- Verdict unchanged: free-tier beta, public launch NO-GO; no credential, purchase, deploy,
  commit, push or protected-path edit.

### Production-readiness verification pass (2026-11-29) — verified locally

- Eight parallel `.claude/` persona audits (backend security, frontend/browser, docs/evidence,
  release gates, test integrity, dependencies/config, API contract, diff scope) re-read the
  uncommitted working tree against source; every finding was re-checked before a fix was accepted.
- Fixed an S2 regression: `Config.valid_ttl!` raised a bare `ArgumentError` (HTTP 500) for digit
  strings with leading zeros; it now parses base 10, with a red→green spec (16/16). Removed two
  top-level spec constants that collided across files.
- Closed API-contract drift: every route that validates an opaque key now documents `422`, both
  request-respond routes document `403`, alias schemas state that ceilings are byte-based, and the
  SDK copy no longer overstates the CSRF exemption. Two new OpenAPI gates were seen red then green.
- Component tests now allow jsdom start-up time (10 s) instead of timing out on the first mount;
  the responder over-limit status is associated with its textarea and the token source file gained
  the two type sizes the CSS already used.
- Reconciled current-state evidence banners (342 backend / 41 Vitest) and corrected contradictory
  K-46, staging-environment-protection, liveness, CLI-capability and competitor-drift claims.
- Gates: **342 backend examples / 0 failures** (Docker, Redis DB 15), **41 Vitest / 0 failures**,
  `vue-tsc --noEmit` and Vite build clean, brand sweep clean, preflight self-test **5/5** with
  negative controls, parity 80.8/100. Public launch remains **NO-GO**: T-70, T-71, K-46, the
  disclosed staging token and human sign-off are operator-owned.

### Sixth security pass (2026-11-24) — verified locally

- Five parallel domain audits (cryptography, authentication/authorization, API security, Redis/data
  security, threat modelling) found **no new S1–S3 defect**; controls and copy-rule compliance were
  re-verified against source. `SECURITY_AUDIT.md` §21 records the findings and remaining risks.
- Closed six S4 issues with specs: a request-submission orphan TOCTOU (atomic `EXISTS` + `SET NX`),
  webhook event loss on a missing signing secret (`KeyError` now re-queues), an unbounded backup
  restore read (64 MiB guard before parse), missing `maxLength` bounds on body-alias key/passphrase
  schemas, no HTTP proof of the 128-byte capability ceiling, and no log-hygiene negative control.
- Corrected drift: B17 marked resolved in `FEATURE_MATRIX.md`, v2→v3 MAC wording in
  `SECURITY_AUDIT.md`, and the reveal order in `docs/CRYPTO_SPEC.md` now includes the per-secret
  passphrase budget.
- Verification: **339 backend examples, 0 failures** (333/0 baseline, seed 32798); `git diff --check`
  clean; brand sweep clean. No protected-path edit, no new dependency, no E2EE / zero-knowledge /
  production-ready claim. Public launch remains **NO-GO** on operator gates.

### Security review pass (2026-11-24) — verified locally

- Browser journeys no longer print live secret/request links, keys or audited URLs to CI stdout; a
  static guard fails if a capability is reintroduced into journey logging.
- The OpenAPI contract now documents `422` on all six reveal operations that validate an opaque
  key; customer roles are validated at the model boundary (defense-in-depth only — role remains
  inert).
- A webhook signing secret that cannot be decrypted after key rotation is re-queued with backoff
  instead of permanently losing the event; logs carry the exception class only.
- `SECURITY_AUDIT.md` §20 records the five parallel reviews, re-verified controls, four red→green
  fixes, ranked remaining risks, and the E2EE / "production ready" non-claims.
- Verification: **333 backend examples, 0 failures** (seed 47433) from a 328/0 baseline; no
  protected path was edited; public launch remains **NO-GO** on operator gates.

### Backend contract and hardening pass (2026-11-24) — verified locally

- The served OpenAPI 3.1 document now describes all seven T-150 body-key aliases (including the
  previously undocumented owner reveal) with `key`/`passphrase`/`secret` request bodies, and
  `RevealResponse.metadata` now includes the `label` field the API actually returns. `API.md`
  and `docs/SDK.md` were corrected: reveal POSTs and frozen v1 GET consume, not just one route.
- The OpenAPI gate now checks `mounted ⇒ documented` as well as `documented ⇒ mounted`, with a
  negative control that proves newly mounted undocumented routes fail CI. A new integration spec
  exercises all seven aliases (preview without consuming, wrong passphrase preserving the record,
  request respond/reveal, owner burn, limiter scopes, error-envelope parity).
- Webhook emit failures now increment the existing best-effort failure counter under
  `operation="webhook"` instead of vanishing into a log line. A late `Webhook.mark` uses Lua that
  never resurrects a torn-down delivery and only adds a TTL when one is absent.
- Audit recording now catches non-Redis failures too, so entry construction cannot break a
  request; the unknown-event `ArgumentError` remains a caller bug. Passphrase-budget exhaustion is
  recorded as an identifier-only audit event. `valid_ttl!` rejects floats and non-digit strings at
  the boundary instead of silently truncating them. Backup validation is per-section, rejects a
  sibling of the exact `webhook:queue` key, and no longer echoes capability keys in error text.
  The operator CLI reveal uses the static-path body-key alias so a capability never enters a URL.
- Documentation corrected: limiter window (60 s default, 900 s for `passphrase`) and the
  `webhook:queue` backup-TTL claim (no key TTL by design; 7-day score pruning).
- Verification: **328 backend examples, 0 failures** (full Docker/RSpec suite, Redis DB 15);
  `git diff --check` clean; brand sweep clean. No new dependency, no protected-path edit, no
  mock API or placeholder.

### Frontend evolution pass (2026-11-24) — verified locally

- One token source for focus rings, motion, radii and state tints; the static marketing site now
  mirrors the same values with an explicit "deployed separately" note. Warm-paper/teal identity,
  OS dark mode and system fonts are unchanged.
- Create shows a real loading state instead of a "0 / 0 bytes" flash; reveal shows a quiet
  skeleton while the non-consuming link preview resolves; not-found is a panel with a next step.
- Dashboard receipts can be copied with announced feedback; burning uses an in-app two-step
  confirmation instead of a browser dialog; a persistent status node announces when account
  loading finishes; the change-password policy is one byte-based rule.
- Incoming-request answers show a live byte counter with an over-limit state; auth and dashboard
  inputs use the shared inset style; error alerts are associated with their fields; standalone
  links have 44px hit areas.
- Copy feedback is now visible as well as announced; oversized create input shows an explicit
  over-limit status; hiding a revealed secret has its own honest state and title; unmount clears
  unsubmitted drafts and passphrases.
- Marketing copy corrected: 307 backend specs, and only full auth mode returns 501; the pricing
  table's empty corner header now has a screen-reader label.
- Standalone axe-core audit of the landing page and SPA create/not-found states: 0 violations.
- Verification: 40 Vitest tests (new config/over-limit/copy-feedback/hide-state tests seen red first), `vue-tsc --noEmit` clean,
  Vite build clean (CSS 24.19 kB / JS 255.62 kB), 12/12 AA contrast pairs, brand sweep clean.
  No new dependency, no webfont, no UI kit, no copied competitor UI.

### CDN-log mitigation: hash links + body-key API (2026-11-22) — verified locally

- Share links now use hash routes (`/#/secret/<key>`, `/#/request/<key>`); fragments are never
  sent to the server, so Render's CDN no longer sees the bearer capability in a request path.
- Added additive static-path body-key API aliases for preview/reveal/burn/respond so the SPA
  never places a key in a URL path; original routes remain for compatibility.
- Fixed the skip link for hash routing and updated all e2e journeys/unit tests. Verification:
  RSpec 307/0, Vitest 35/0, typecheck/build clean, eight browser journeys + a11y green, and a
  CDP proof showing no request path contains the secret key.
- This mitigates CDN log exposure; it is not E2EE/zero-knowledge and does not close T-71.
  Deploy-host verification is still required before the gate can be closed.

### Frontend alignment fixes (2026-11-22) — verified

- Programmatic focus no longer draws an accent box around terminal-state headings; real controls
  and the skip link keep their focus ring.
- Panel eyebrows no longer wrap mid-label at 390px, and the sidebar limit note now shares its
  card's left edge at desktop widths.
- Theme, palette, typography and spacing scale are unchanged. Verified with Vitest, typecheck,
  build and headless measurements at four viewport widths. Stageshow still added at
  `docs/frontend-alignment-fix.html` / `.png`.

No user-visible *application* changes since `0.2.0`; the sections below record deployment
and documentation preparation.

### Production-readiness fixes (2026-11-22) — partially executed

- Added a required reviewer to the GitHub `staging` environment and a CI-based webhook worker
  liveness monitor that dispatches a replacement and opens a de-duplicated issue when no successful
  worker run is recent. Manually verified via workflow_dispatch run `44948498621`.
- Verified a live staging backup export: mode `0600`, format 2, `schema_version=1`, all nine
  namespaces, and a ciphertext-only secret record (no plaintext).
- Cold-start probe recorded: first `/health` after 16 minutes idle was 200 in 0.635s; no wake
  observed, so the documented spin-down remains an unmeasured caveat.
- Remaining operator gates: merge the liveness change to `main`, rotate the disclosed token,
  decide the CDN posture, record provider console settings, and sign the go/no-go. Public launch
  remains NO-GO.

### Stage 18 infrastructure security verification (2026-11-22) — evidence recorded

- `INFRASTRUCTURE_SECURITY.md` now distinguishes staging evidence from production gates: T-70
  staging-host TLS passed but production remains OPEN; T-71 is NOT ACHIEVED on Upstash Free
  (TLS + token substitutes only); K-46's manual signed delivery is evidenced but its schedule
  and monitoring are absent (0 scheduled runs, 0 environment protection rules).
- `GO_LIVE_REMINDER.md` and `docs/GO_LIVE_HANDOFF.md` no longer claim that nothing was deployed;
  they state that only a synthetic-data staging deployment exists and public launch is NO-GO.
- Recorded the required operator action to rotate the Upstash token after it was exposed in chat,
  the Cloudflare-in-path finding, and the still-pending live backup export, cold-start and
  provider-quota checks. `/metrics` hiding and the isolated restore drill were re-verified.

### Stage 17 staging verification (2026-11-22) — executed, not public

- Deployed the merged free-tier config to a Render Free staging service and an Upstash Redis Free
  database (`oneshotlink_redis_DB`, ap-south-1). First boot failed on a missing dashboard `SECRET`;
  fixed by setting the documented environment contract. Health, root and config endpoints return 200.
- `STAGING_TEST_REPORT.md` records real output: preflight PASSED (1 skipped), eight browser journeys,
  API passphrase contract, 0 WCAG 2.2 AA violations across 40 states with a negative control,
  restore drill PASSED, and `schema:version=1`.
- Fixed a remote-latency race in `e2e/journey.mjs` (submit button still disabled when the test typed
  and clicked again). The application behaved correctly; the test now waits for the button.
- Open gates: K-46 worker proof (workflow not applied), cold-start measurement, Upstash over-limit
  behaviour, and Redis network isolation. Public launch remains NO-GO.

### Stage 17 Phase 0 (2026-11-22) — documented, not deployed

- Added `docs/STAGING_PHASE0.md`: the staging topology, the explicit public-but-unadvertised /
  synthetic-data waiver for operator acceptance, the verified reasons Cloudflare Access cannot
  gate an `onrender.com` hostname and a Render private service has no URL, and the remaining
  human gates (accounts/credentials, exact subdomain claimability, workflow approval).
- Added `deploy/free-tier/ops-free-tier.staging.yml` as a staging-named workflow template outside
  the protected `.github/workflows/` path; apply only after approval.
- No provider account, staging resource, credential, public exposure, or `STAGING_TEST_REPORT.md`
  was created in this phase.

### Final release-readiness review (2026-11-21) — verified

- Browser journey now exercises the primary copy actions (`Copy link`, `Copy secret`) with
  `role=status` assertions, closing a real-browser coverage gap.
- Release checklist completed as an evidence ledger: final counts, residual security findings and
  waivers, migration/backup/env/deployment evidence, and the fresh-clone blocker are all recorded.
- Working-tree parity recomputed to 78.8/100 (11/11 must-haves); file/image-secret row corrected to
  `partial`; stale spec counts reconciled across status documents.
- Final verdict: **NO-GO** — the release artifact is uncommitted and T-70/T-71/K-46 and human
  sign-offs remain open. Nothing was deployed.

### Open-source release preparation (2026-11-21) — verified

- Added `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, issue/PR templates and a private
  vulnerability-reporting section in `SECURITY.md`; promoted a real `0.2.0` release boundary in
  `CHANGELOG.md` and reconciled current-state claims across README, API, architecture, database,
  product and roadmap docs.
- OpenAPI now documents the webhook-delivery `404` and the `503` responses on Redis-backed
  request/webhook routes, pinned by a contract spec.
- Verified setup from a clean working-tree snapshot (`npm ci`, 35 tests, build, RSpec sample,
  browser journey and axe gate), checked all documentation links and scanned for committed secrets.
- The release tree is now staged (`git add -A`); a fresh snapshot built from the git index passes
  build, 35 Vitest tests, 307 backend specs and a non-root image build. Commit, tag, private
  vulnerability reporting and go/no-go sign-off remain human actions; nothing was pushed, tagged
  or deployed. See `OPEN_SOURCE_READINESS.md` §4.

### Free-tier deployment preparation (2026-11-21) — documented, not deployed

- Added `deploy/free-tier/` with a 47-key production environment contract, a proposed
  digest-pinned production image (bundler pinned to the lockfile, 60 s health start period,
  dev scripts and planning prose excluded from the build context), a proposed SHA-pinned
  GitHub Actions workflow for migration/worker/backup, and a non-deploying verification script.
- No protected path was edited: the root `Dockerfile`, Compose, Puma, `config.ru` and CI workflow
  are unchanged; the new image and workflow require operator approval before being applied.
- `bash deploy/free-tier/verify.sh` passes 15 checks (env coverage, no active dev-only values,
  YAML parse, SHA pins, lockfiles, digest pins, Compose config). Two clean builds produced
  identical dependency/asset content; image IDs differ only because the legacy builder records
  directory mtimes, so the check reports content reproducibility and documents the BuildKit
  requirement for bit-for-bit IDs.
- T-70, T-71 and K-46 are still operator-owned and public launch remains NO-GO.

## [0.2.0] — 2026-11-21

Initial open-source release candidate. Highlights, all verified by specs or live requests:

- One-time secret lifecycle in v1 (legacy form + JSON) and v3 (native JSON), including a
  non-consuming metadata preview, atomic compare-and-delete consume, TTL expiry and binary
  file secrets up to 512 KiB.
- Optional simple-mode accounts with owner receipts, 30-day non-sensitive retention, owner
  burn, incoming secret requests and signed webhooks with an operator-scheduled worker.
- Vue 3 + TypeScript SPA with a passphrase access gate (not encryption), strict CSP, WCAG 2.2 AA
  axe gate and eight headless browser journeys at desktop and phone widths.
- Hardened non-root image, Compose with authenticated Redis on an internal network, CI,
  dependency scanning, metrics with bearer auth, backups/restore, in-place key rotation and an
  OpenAPI 3.1 document.
- **Go-live verdict: NO-GO** until the operator proves TLS on a real hostname (T-70) and the
  per-host Redis firewall rule (T-71); those cannot be satisfied by a commit.

### Historical work log for this release (point-in-time; counts superseded by `TESTING.md`)

### Engineering quality review (2026-11-21) — verified

- Fixed a navigation bug: `/secret/:key` now re-peeks the new link when the router reuses the
  RevealView component, instead of showing an empty idle screen.
- Removed dead code with no callers: an AbortController shim in ConcealView, an unused jsdom
  ambient declaration, `Config.auth_enabled?`, and `Store.get_json`/`set_json` (plus the example
  that only tested them).
- Consolidated the duplicated webhook `Delivery` type and reused canonical key-prefix constants
  in key rotation; corrected stale comments and current-state docs (v3 MAC, receipt index,
  removed i18n gems, axe package decision, `.rspec` warning wording).
- Reverified everything: 306 backend examples, 35 frontend tests, 8 browser journeys, 0 a11y
  violations, clean typecheck/build and brand sweep. Human/operator actions remain documented in
  `ENGINEERING_REVIEW.md` §4; nothing was deployed.

### Free-tier infrastructure research (2026-11-21) — documented, not deployed

- `PROVIDER_COMPARISON.md` now records live-verified first-party limits (fetched 2026-11-21)
  for Render Free, Upstash Redis Free, GitHub Actions, Cloudflare, Aiven Valkey Free and the
  rejected alternatives, with a source-by-source verification log and an explicit UNVERIFIED
  list. No card, no auto-upgrade and no domain purchase remain hard constraints.
- `FREE_TIER_DEPLOYMENT_PLAN.md` keeps the ₹0 topology (Render Free + Upstash Free + GitHub
  Actions + Cloudflare Pages) but adds two decisive findings: Render may suspend a Free service
  for heavy public-internet egress such as *accessing an external database*, and Upstash eviction
  — if enabled — randomly drops TTL keys first and can destroy live secrets. Both are now
  operational gates; Aiven Valkey Free is the recorded datastore fallback.
- Corrections from three parallel `.claude/` reviews: `/metrics` failed-token attempts **are**
  throttled (`app.rb:676-683`); "no replica redundancy" overstated the Free plan; Free-plan
  behaviour above 500k commands/month is UNVERIFIED; T-71 is **not** reproduced on Upstash Free
  (TLS + token only, no IP allowlist/ACL/Private Link); Cloudflare Logpush records full
  secret-key paths by default; and the proposed scheduled workflow had a `queue: single`
  backup-displacement bug, an always-true `hashFiles` guard and tag-pinned actions. None of these
  are shipped application-code defects.
- `@stageshow` topology still refreshed and re-rendered at 1030×560 with zero page errors.
  **No deployment, account creation, key rotation, restore or workflow change was performed.**


### Independent audit — second reviewer (2026-11-21) — verified

- `Password.verify` rejects inputs over 256 bytes, closing an unauthenticated Argon2id
  amplification path on sign-in and both credential-mutating routes (create already capped).
- Backup restore also refuses a missing TTL on `request:object:` entries, so a tampered backup
  cannot plant an immortal request link.
- The webhook worker lock moved from a predictable `/tmp` name to a private 0700 runtime
  directory with `umask 077`, removing a local symlink/truncation attack.
- Performance: `Webhook.emit` (1+4N Redis round trips → 3 batches for any N), `Webhook.list` and
  `SecretRequest.list` (per-row reads → pipelines) are batched; the load-test script reuses
  connections and reports honest counters. A 400-secret/40-thread soak still reveals **400/400
  exactly once**. See `SECURITY_AUDIT.md` §19 and `PERFORMANCE.md` §8.

### Independent pre-release security + performance audit (2026-11-21) — verified

- Reveal now rejects non-string or over-256-byte passphrases with `422` before hashing or spending
  a guess, matching the create-side byte cap.
- The marketing page's CTA origin setting now accepts only absolute `http(s)` origins, so a
  deploy-time `javascript:`/protocol-relative value cannot turn the trusted button into a sink.
- Backup pre-flight also refuses TTL-less receipt, delivery and queue entries, preventing a
  tampered backup from planting non-expiring PII records.
- `script/host-firewall.sh` validates both CIDRs with `ipaddress` and no longer uses `eval` on
  root-applied rules; the metrics verification token is read from stdin instead of the argv;
  throwaway harness Redis binds loopback and the TLS rehearsal key is mode `0600`.
- `Webhook.emit` pipelines queue pruning and endpoint lookup, removing one Redis round trip from
  the conceal/reveal hot path.
- Documented measured performance and its limits in `PERFORMANCE.md`; no critical/high exploitable
  issue found, dev-only npm advisories waived with evidence, and the go-live verdict stays NO-GO
  until operator TLS/firewall gates are signed.

### Final QA automation pass (2026-11-21) — verified

- Backup restore now refuses secret-bearing entries whose TTL is **missing**, not just zero, and
  matches the namespace by key so a substituted backup cannot file a secret under another
  section. Previously `nil.to_i == 0` produced a bare `SET` and an immortal record.
- Error responses now keep `Cache-Control: no-store`, `Pragma: no-cache` and HSTS. Roda rebuilds
  the response in its error handler, which had dropped those headers from every 4xx/5xx —
  including the 404 for a consumed link.
- `AUTH_MODE=full` now answers `POST /api/v1/share` with the frozen v1 `{"message":...}` envelope
  instead of the v3 `{"error":...}` shape.
- Browser-journey integrity: the deleted-account sign-in check now waits for the actual error
  alert, the mobile 44 px gate counts collapsed 0 px controls as failures, and the file replay
  status is measured instead of hard-coded.
- Dark-mode muted text now meets WCAG 2.2 AA (4.07:1 → passing) after rebuilding the SPA with
  the corrected token. Added binary and salt-swap crypto invariants plus a timestamp formatter
  test. Totals: **303 backend examples, 34 frontend tests, 8 browser journeys, 40 a11y states,
  0 failures/violations**. See `TEST_REPORT.md`.

### QA automation pass (2026-11-21) — verified

- Fixed a byte-vs-code-unit mismatch: native `minlength` on the passphrase and signup password
  fields blocked valid multi-byte values (e.g. a 9-byte CJK passphrase) before the app's byte
  rule ran. Both fields now let the application validate; browser journeys assert the byte rule.
- Fixed the dashboard's request-link flow reporting "Link created and copied" even when both
  clipboard paths failed; it now reports an honest, danger-toned failure with a fallback.
- Fixed a request-submission edge: a Redis `TTL` of `0` no longer gives the answer the request's
  full lifetime, which could leave an encrypted orphan after the request expired.
- Reveal now rejects non-string passphrases with `422` before spending the per-secret guess
  budget, so malformed requests cannot lock a secret for the whole 900 s window.
- Backup restore now refuses secret entries with no TTL instead of resurrecting them as
  immortal records.
- Added 6 backend regression examples, 2 Dashboard unit tests, a multi-byte passphrase browser
  journey, `sessionStorage` assertions and 7 dark-theme accessibility states. Totals: 293
  backend examples, 30 frontend tests, 8 browser journeys, 0 a11y violations. Status docs and
  stale spec counts reconciled (K-47 resolved; CRYPTO_SPEC/DATABASE/ARCHITECTURE corrected).

### Developer experience and self-hosting readiness (2026-11-21) — verified

- `/api/v3/openapi.json` now documents the required `/metrics` bearer token, its 429 path,
  403/501 for every cookie-secured route, and a frozen v1-share request schema.
- `API.md`, `DEPLOYMENT.md`, `README.md`, `TESTING.md`, `docs/SDK.md` and
  `PRODUCTION_READINESS.md` reconciled: current spec counts, parity score, env-var tables
  (including `METRICS_TOKEN`, `REDIS_SUBNET`, `APP_PORT`), CSRF-correct signout example and a
  per-secret passphrase budget note. A dated handoff memo is explicitly marked historical.
- Compose now forwards every documented override (`REDIS_TIMEOUT`, reconnect attempts, Puma
  thread/worker settings, overridable `REDIS_URL`) and `script/test-examples.sh` is gated in CI
  alongside the file, requests and webhook journeys.
- `ApiError` carries `X-Request-Id` for support correlation. All three SDK quickstarts pass
  against a throwaway stack. Product-engineering still: `docs/developer-onboarding-posture.*`.

### Developer experience and self-hosting readiness (2026-11-21) — verified

- Fixed machine-contract defects: seven schema-position `$ref`s that hid generated models,
  missing error-code enum, v1 GET's destructive contract, and metrics bearer auth in OpenAPI.
- The per-secret passphrase budget now emits the documented `X-RateLimit-*` headers and a
  `Retry-After` matching its 900 s window; API.md §1/§5.2 lists every scope and default.
- Six runnable examples (guest, passphrase, file, owner burn) in curl/TypeScript/Python are
  executed by `script/test-examples.sh` and CI. SDK support matrix, retry/idempotency rules and
  D-018 (hand-written examples now, generated clients later) are documented.
- Self-hosting fixes: Compose healthcheck no longer inherits the host `PORT`, `.env.example`
  Redis URL matches Compose, `.env.example`/Compose default parity is gated by a spec, and
  deployment docs cover build prerequisites, stored data, backup PII and the schema marker.
- Stale "file secrets / OpenAPI not built" copy corrected; eight browser journeys and eight
  example scripts are now reflected in the docs. Product-engineering still:
  `docs/developer-readiness.html` + `.png`.

### Frontend integration completion (2026-11-21) — verified

- Every relevant view now uses real APIs: receipt `status` is rendered (already viewed /
  destroyed / waiting), owner burn is exposed through `DELETE /api/v3/secret/:key`, and
  webhook deliveries are listed per endpoint. A non-consuming `GET` preview detects spent,
  invalid and passphrase-protected links before any reveal POST.
- Added explicit invalid-link and destroyed/already-viewed states; request links reset when
  the route key changes; plaintext drafts are cleared after create, burn and failed answers.
- Fixed screen-reader focus on the request error panel, keyboard access to scrollable secret
  previews, the File tab's touch target, and object-URL download lifetime.
- The a11y gate audits 320/768/1280 widths; create → reveal → gone, accounts, requests, file
  and webhook journeys pass at desktop and 320 px. Backend 285 examples / 28 Vitest tests,
  typecheck and build are green. Product-engineering still: `docs/frontend-integration-posture.*`.

### Frontend wiring closeout (2026-11-21) — verified

- Dashboard: receipt status now drives "already viewed / destroyed by you / waiting to be opened"
  badges, owner burn is confirmed before `DELETE`, webhook removal and account deletion use
  two-step confirmation, and a session expiring mid-view redirects to sign-in. `AUTH_MODE=full`
  renders an honest "Accounts unavailable" panel with no retry loop.
- Conceal submit has a synchronous double-submit guard; wrong passphrases are cleared for a
  one-type retry (now asserted by `e2e/journey.mjs`); `Retry-After` is surfaced in messages.
- Static pages: the hero CTA points at the app origin placeholder (operator substitutes it),
  all three pages have skip links, the privacy table is keyboard-scrollable, and stale spec
  counts and an inaccurate "deleted on first open" line were corrected.
- New `e2e/mobile.mjs` (`npm --prefix e2e run test:mobile`) drives create → reveal → gone at
  375/320 px, the passphrase path, signup → dashboard → request → responder, and the static
  skip link: **20 checks, 0 overflow, 0 browser errors**. Cross-component still:
  `docs/frontend-wiring-pass.*`.

### Developer readiness and self-hosting pass (2026-11-21) — verified

- Five parallel `.claude/` reviews (API design, documentation, Docker, SDK planning,
  integration testing) re-read the shipped contract against source. Fixed the API status
  banner, added a single rate-limit table, list-cap/non-idempotency/CORS/versioning notes and
  a precise 413 rule in `API.md`; OpenAPI now documents 501 on every operation, 429 on
  rate-limited reads and 413/422 on owner conceal, with specs.
- `.env.example` now uses the Compose service DNS for `REDIS_URL` (a copied localhost value
  produced a permanently unhealthy stack) and states that an empty/short `METRICS_TOKEN`
  fails boot. `DEPLOYMENT.md` gained the token in its env table and deploy-day sequence,
  corrected the signup/signin bucket split, replaced stale image-tag rollback with the
  documented rebuild procedure, and removed garbled §9 text.
- `docs/SDK.md` gained an honest status banner, webhook signature verifiers (Python/Node),
  a `Retry-After` backoff recipe, a compatibility matrix, exact lifecycle/burn semantics and
  a portable file snippet. All three quickstarts now read TTL from `/api/v3/config`.
- New `script/verify-deployment.sh`: one command for health/config, six SDK examples, seven
  browser journeys and the axe gate, with opt-in mobile/metrics/restore steps. Observed
  **11 checks, 0 failed** on a live stack; isolated restore drill and authenticated
  `/metrics` (200 with token, 404 without, boot fails with a short token) verified.
- Fixed example-harness image selection (a stale local production image made the examples
  fail with 422), the webhook worker's author-specific default path, and an intermittent
  axe contrast sample by auditing under reduced motion. Reconciled current spec counts
  to **285 backend examples / 28 Vitest tests**. Product-engineering still:
  `docs/developer-readiness.*`.

### Zero-cost resolution of open decisions (2026-11-21) — verified

- Passphrase guessing is bounded per secret (5 guesses / 900 s) using the existing Redis
  limiter; a wrong guess still never consumes the record (D-012b).
- Audit events no longer store raw IPs. A 12-hex HMAC reference rotates daily, while the
  60-second limiter keys remain the abuse control (D-retention).
- Webhook queue entries and delivery records expire after 7 days; stale members are pruned
  atomically on claim, with the existing 3-attempt cap (D-queue).
- Public request preview/respond now work in the default `AUTH_MODE=disabled`, with
  `:reveal`/`:respond` rate limits and one-answer `SET NX` semantics (C2).
- Free TLS documented (Caddy + Let's Encrypt); `script/host-firewall.sh` emits restrictive
  nftables/ufw rules, is dry-run by default and refuses world-open SSH. TLS rehearsal passed
  7 assertions; real DNS, certificate and firewall changes remain server-owner actions.
- Trade-offs and limitations recorded in `docs/DECISIONS.md`. No paid service added.

### Receipt lifecycle, owner burn and scoped deliveries (2026-11-21) — verified

- **D-receipt (operator decision D-017):** the payload is permanently destroyed on reveal;
  a non-sensitive receipt with status `new → previewed → revealed → burned` remains for
  30 days, then Redis expires it. The owner index carries the same retention TTL and stale
  members are pruned by the receipts listing.
- New owner-only `DELETE /api/v3/secret/:key` burns an unrevealed secret without returning
  or decrypting it. Session + CSRF proof, a dedicated `RATE_LIMIT_BURN` scope, owner scoping
  with a uniform `404`, and the same atomic compare-and-delete as reveal. No plaintext,
  passphrase, key or bearer key reaches the receipt, audit stream or logs.
- `GET /api/v3/webhooks/:id/deliveries` now lists only that endpoint's deliveries and
  answers `404` for an unknown or foreign id (B8).
- New `secret.burned` audit event, `RATE_LIMIT_BURN=10` env default, OpenAPI burn path and
  receipt `status`. Eight new red→green examples; three older specs that expected the
  receipt to be deleted on reveal were updated to the retained-receipt contract. Backend
  suite **228 examples, 0 failures**.

### Missing backend functionality (2026-11-21) — verified

- Backups now export and restore inbound requests and webhook state (format 2, format 1 still
  restorable) and reject keys planted under `customer:sessions:*`.
- Inbound request objects carry an HMAC over their authorization fields; a tampered
  `owner_id`/`label` now fails closed, and key rotation renews that MAC.
- An answer cannot outlive its request: submissions use the request's remaining TTL, and the
  fulfilled request is removed from the owner index on reveal.
- OpenAPI documents the degraded-health body, the `{id}` webhook path, rate limits and its own
  endpoint; all 13 contract specs pass.
- New `ots conceal` / `ots reveal` commands use the public v3 API with stdin/env input, no
  secret in argv and no second Redis write path. Verified live: reveal once, replay `404`.
- Full backend suite: **213 examples, 0 failures**. No API or datastore rewrite; Redis-only,
  JSON-string records and verify→decrypt→consume ordering preserved.

### Backend gap pass (2026-11-21) — verified

- Audit events no longer contain raw incoming-request keys. Those keys are bearer
  capabilities: the access log redacted them, but the long-lived audit stream did not. The
  event detail now stores a truncated SHA-256 reference instead.
- Operators can read the audit stream with `ots audit [--limit N]`, and privilege changes made
  through `ots customers set-role` are recorded as `admin.role_changed`.
- Owner indexes (`customer:<id>:secrets` and `customer:<id>:requests`) now carry a sliding TTL,
  so a dormant account no longer accumulates stale members indefinitely.
- Verified with red→green specs for audit redaction, CLI commands and index TTLs; complete
  backend suite **213 examples, 0 failures** on an isolated Redis DB 15.

### API contract fidelity (2026-11-21) — verified

- The served OpenAPI document now tells the truth about frozen v1: every error response
  (401/404/413/422/429/503) uses the legacy `{"message": ...}` envelope, with the form body
  documented alongside JSON. Generated v1 clients no longer misparse 429/503.
- The "documented paths are mounted" gate now detects the actual catch-all 404 body, and a
  negative control proves it fails on a bogus path. `/metrics` is documented, and the one
  3.0-style `nullable` keyword was replaced with an OpenAPI 3.1 null type.
- Verified: six new contract assertions failed before the fix and pass after; live v1 429 and
  503 bodies contain only `message`. Backend suite **213 examples, 0 failures**.

### Backend substrate and security gates (2026-11-21) — verified

- **Redis migrations:** `schema:version` is now owned by `Onetime::Migrate` with a
  read-only `ots migrate --dry-run` and an idempotent `ots migrate`. It refuses a corrupt
  or newer marker and never rewrites stored secret records (T-66).
- **A receipt-cleanup failure no longer burns the value after a successful reveal.** The
  cleanup is best-effort: it logs a warning (class only, never the secret key) and counts
  the failure; the plaintext is still delivered once (SA-06 / B7).
- **Dropped audit writes are visible.** The rescue path keeps `request_id`/`actor_id` and
  increments a counter, so a dropped security event can be alerted on (SA-16 / B6).
- **The metadata-MAC downgrade path is closed.** Records with a missing/invalid v2 MAC,
  including one whose passphrase gate was stripped in Redis, are refused without being
  consumed (P0-5).
- New alertable metric: `onetime_best_effort_failures_total{operation="cleanup"|"audit"}`.
- Backend suite: **188 examples, 0 failures** (was 180); every change above has a spec
  that was seen failing before the fix.

### Frontend design system and quality gates (2026-11-21) — verified

- Header uses the canonical single-stroke chain mark from `site/favicon.svg`; app and site
  chrome share one opaque paper surface.
- 44px hit areas on buttons, copy controls, nav, footer and mode switches; a 320px header
  overflow and concatenated footer links were found in the browser and fixed.
- Per-route document titles, focus recovery on terminal states, clipboard announcements,
  a wrong-passphrase field that clears for one-type retry, and a "Hide secret" action.
- Account entry points disappear when `AUTH_MODE=disabled` instead of offering a 403 login.
- Design tokens now name the shipped type, spacing and semantic colour scales; component
  rules live in `@layer components`; `DESIGN_SYSTEM.md` matches the code (light-only in v1).
- New automated WCAG 2.2 AA gate (`npm --prefix e2e run test:a11y`, D-016): 11 states, 0
  violations; negative control detects an injected `image-alt` violation. Wired into CI.
- Component tests with `@vue/test-utils` + jsdom: 20 Vitest tests green (D-016). No new
  runtime dependency; dark theme deliberately skipped.

### Protected-path hardening follow-up (2026-11-21) — verified

- Session revocation no longer degrades after one `SESSION_TTL`: the per-customer session
  index is re-added and slid atomically on every request, and `revoke_all` is one transaction.
  A stolen cookie kept alive by activity can no longer survive a password change.
- Rate limits are split into nine scopes. Webhook creation/deletion, password change, account
  deletion and signout are now limited; a burst in one flow cannot lock out another.
- `Content-Type` must be exactly `application/json` for JSON bodies; static assets carry the
  same CSP/nosniff/frame/referrer headers as API responses; the SECRET error says "bytes".
- `script/preflight_selftest.sh` runs under its own Compose project and can no longer
  `down -v` the production stack. Compose defaults to loopback-only publishing, hides the
  Redis password from process arguments, and CI actions are pinned to commit SHAs.
- Verified: session regression specs red → green, `docker compose config --quiet`, `bash -n`,
  YAML parse, a full `script/preflight_selftest.sh` run (`PREFLIGHT SELFTEST PASSED`,
  5 assertions), and the full backend suite `180 examples / 0 failures`.

### Security hardening (2026-11-21) — verified

- Webhook destinations are resolved and validated once at creation; delivery dials the
  stored public IP via `Net::HTTP#ipaddr` so DNS rebinding cannot redirect a callback to an
  internal service. IPv4-mapped IPv6 addresses are treated as their IPv4 targets.
- Key rotation now re-encrypts in-flight secret-request submissions and webhook signing
  secrets as well as secret records, using a hash-field compare-and-swap.
- New secret records carry an HMAC over the passphrase hash and display metadata, verified
  before reveal; a Redis writer can no longer strip the passphrase gate undetectably.
  v1/unsigned records are rejected outright (no legacy read window).
- Backups are written `0600`; restore refuses to overwrite live keys unless `--force` is
  passed and rejects keys outside the restorable namespaces.
- Incoming request keys are redacted from request logs; HEAD rejections carry the hardened
  headers and a request ID; webhook retries and account-owned data cleanup were repaired.
- The Lua consume script no longer has an empty-value delete escape hatch.
- Verified: red phase `34 examples / 8 failures`, final suite `168 examples / 0 failures`.
  See [SECURITY_AUDIT.md](SECURITY_AUDIT.md) for findings, fixes and remaining risks.

### Added (signed webhooks, 2026-11-20) — verified

- Owners can register HTTPS endpoints in the dashboard for `secret.created`, `secret.revealed`
  and the three `request.*` events. The signing secret is encrypted at rest and shown once.
- Delivery is outside the request path: events go to a Redis queue and `bin/ots webhooks:work`
  posts signed JSON. Each delivery has a stable id claimed with `SET NX`, an HMAC-SHA256
  signature header, private-address refusal and three-attempt backoff. Payloads are
  metadata-only — no plaintext, ciphertext, passphrases or tokens.
- Verified with seven red/green specs including a local HTTP receiver that checked the
  signature and single delivery, a worker run (`claimed=1 delivered=1`), and a fifth browser
  journey that created an endpoint and confirmed the listing never returns the signing secret.
  Suite 149 examples / 0 failures. The operator must schedule the worker.

### Added (incoming secret requests, 2026-11-20) — verified

- An owner with a simple-mode account can create a public link asking for a secret. Anyone
  with the link sends one answer; the owner reveals it once. The submission is encrypted
  before storage and guarded with Redis `SET NX`, so two simultaneous responders cannot both
  win. Preview never returns the answer, and reveal decrypts before the atomic delete.
- Added `POST/GET /api/v3/requests`, `GET …/:key`, `POST …/:key/respond` and `POST …/:key/reveal`
  with the matching OpenAPI schemas, API.md §5.3, SDK guide, audit events, a responder route
  (`/request/:key`) and dashboard create/list/reveal controls. Submissions are text-only with
  no passphrase — stated in the docs rather than implied otherwise.
- Four integration specs were written red (404) then green. Suite 142 examples / 0 failures;
  Vitest 12/12; four browser journeys including a new `e2e/requests.mjs` green on a live Puma.
  Parity moved from 63.0 to 66.7 because this is a scored competitor feature.

### Added (authored product still, 2026-11-20) — verified

- `docs/stageshow/` adds a Stageshow-authored recipient still (wide and compact) with its
  source and reproduction notes. Both widths passed the kit's rehearsal gate; it is a design
  artifact only — no new app dependency and no copied competitor identity.

### Added (file secrets, 2026-11-20) — verified

- v3 can now conceal a binary file: `kind: "file"`, a safe `filename`, and strict base64
  content. The decoded size is capped at `max_file_bytes` (512 KiB by default, published by
  `/api/v3/config`), the filename rejects paths and control characters, and invalid base64
  is refused. The bytes are encrypted with the same AES-256-GCM path and deleted by the same
  atomic single-use reveal as text.
- The SPA has a Text/File switch, browser-side binary-to-base64 encoding with size feedback,
  and a download button on reveal that decodes in the browser. The API contract, OpenAPI
  document, SDK guide and `FEATURE_MATRIX.md` were updated in the same change; v1 is unchanged.
- Four backend specs were written first and watched red (201 → 422, missing constant), then
  green. Suite 138 examples / 0 failures, Vitest 12/12, build clean, both committed journeys
  plus a dedicated file journey pass against a live Puma. No new dependency was added.

### Fixed (redesigned UI touch targets and scrollable regions, 2026-11-20) — verified

- Browser QA with axe WCAG 2.2 AA found five serious `target-size` failures in footer links
  (16 px tall, too close together). Footer links now have a 24 px minimum target; re-ran
  21/21 checks across home/reveal/signup at 1440/768/375: 0 violations, 0 overflow.
- The static landing page had two mobile `scrollable-region-focusable` violations. The code
  block and both scrollable tables are now keyboard-focusable; re-verified 0 violations at
  1440 and 375.
- Full deployment-readiness battery re-run on the shipped UI: 134 specs/0 failures, 11 Vitest,
  clean build and image, both browser journeys, brand sweep, TLS rehearsal with 0 skipped,
  preflight self-test 5/5, and 100/100 single-use under concurrent load.

### Changed (premium frontend and site refresh, 2026-11-20) — verified

- The SPA keeps its routes, API and identity but now uses a layered shell: a quiet technical
  ground, a refined masthead with the OneShotLink mark, active navigation, and panels with
  real hierarchy. Conceal and reveal are two-column compositions on desktop with an explicit
  contract panel; the dashboard has a summary strip and grouped settings; auth screens share
  the same language. Empty, loading and terminal states are finished rather than bare text.
- The static landing page was widened into a product-style layout with a CSS product preview
  and proof strip. Two inaccurate statements were corrected: the spec count (104 → 134) and
  the FAQ, which claimed a v3 `GET` consumes — it is a non-consuming preview since K-35.
- No new runtime dependency and no copied competitor identity. All e2e selectors, button
  labels and localStorage guarantees were preserved: both committed journeys pass against a
  live Puma, Vitest is 11/11, the build is clean (221 kB JS / 22 kB CSS), contrast is 12/12 AA
  and the rebrand sweep is clean. Screenshots were reviewed at 375 px and 1280 px with no
  horizontal overflow.

### Added (published crypto and single-use spec, 2026-11-20) — verified

- `docs/CRYPTO_SPEC.md` documents the actual AES-256-GCM/HKDF parameters, Argon2id settings,
  opaque IDs, record shape, compare-and-delete Lua, CAS rotation, expiry semantics and the
  explicit non-claims (no zero-knowledge, no cryptographic erasure from backups).
- The document's own verification commands were run: crypto, store and secrets API specs →
  `37 examples, 0 failures`. Linked from `README.md` and `FEATURE_MATRIX.md`.

### Added (developer guide and runnable examples, 2026-11-20) — verified

- `docs/SDK.md` documents config discovery, guest and authenticated flows, the preview-vs-
  consume rule, passphrase semantics, error envelopes, TTLs, rate limits and retry hints.
- Three dependency-free examples (`examples/curl`, `examples/typescript`, `examples/python`)
  were executed against a live Puma + Redis stack: each created a secret, confirmed `GET`
  carries no value, revealed once, and asserted `404` on replay. The passphrase flow was
  checked separately (`passphrase_required` → `invalid_passphrase` → value).
- Stale `GET`-as-reveal snippets in `README.md` and `API.md` were corrected to `POST …/reveal`.

### Fixed (the origin check trusted client-supplied forwarded headers, 2026-11-20) — verified

- `verify_request_origin!` built its expected origin from `request.scheme/host/port`. Rack 3
  derives those from `X-Forwarded-*` headers regardless of trust, so a request carrying
  `X-Forwarded-Host: evil.example` and a matching `Origin` was accepted as same-site —
  reproduced as a successful cross-site signup (`201`). The expected origin now comes from
  operator-controlled `Config.base_url`, with URI default ports normalised.
- A regression spec with hostile forwarded headers was written first and watched fail
  (`201` → `403`), then green. Live over Puma: hostile signup → `403`, legitimate signup
  → `201`, both browser journeys pass. Full suite 134 examples / 0 failures. The protected
  `app.rb` path was edited only with explicit operator approval.

### Fixed (the example env could boot with a known key, 2026-11-20) — verified

- `.env.example` used `replace-with-openssl-rand-hex-32` as its `SECRET` placeholder. That
  string is exactly 32 bytes, so `Config.validate!` accepted it and a copy-and-go deployment
  ran with a public key. Both placeholders are now `CHANGE-ME`: boot rejects the short
  `SECRET` and the `REDIS_PASSWORD=CHANGE-ME` sentinel.
- Specs read the committed example and assert both values fail validation; both were red
  before their changes. Suite 133 examples / 0 failures.

### Fixed (backups no longer lose owner receipts, 2026-11-20) — verified

- `bin/ots backup` exported only `secret:object:*` plus `customer:*`. Owner receipt hashes
  (`secret:receipt:*`) were never written, and `restore` silently ignored the zset and set
  values the export already collected — so the dashboard's owner index was empty after a
  restore even though the secrets themselves decrypted.
- Export now includes receipts with their TTL, restore rehydrates them, and customer
  zsets/sets are restored with their scores and members. Old backups still restore: the new
  top-level `receipt` key is optional.
- Two specs written first and watched fail (`receipts: nil`, zset score `nil`), then green.
  Suite 131 examples / 0 failures.

### Security (rotation can no longer resurrect a burned secret, 2026-11-20) — verified

- `bin/ots rotate-key` read each record with `GET` and rewrote it with `SET … KEEPTTL`. If a
  reveal consumed that record between the two calls, rotation wrote it back and a spent
  secret became revealable again.
- Rewrites now go through `Store.rewrite_if_unchanged`, a Lua compare-and-swap that only
  writes when the stored value still matches the one that was decrypted. A vanished or
  changed key is counted as skipped; the CLI message now says why. TTLs are preserved by
  `KEEPTTL` in the same round trip.
- Four specs written first (all red: three missing-method errors plus `reencrypted: 1`),
  then green. Suite 129 examples / 0 failures.

### Security (login CSRF and full-origin checks, 2026-11-20) — verified

- A cross-site page could force a signin/signup in a victim's browser: those routes set the
  session cookie without an origin proof, and `verify_csrf!` returned early when no cookie
  existed, so simply reusing it would have been a no-op. The new `verify_request_origin!`
  rejects `Sec-Fetch-Site: cross-site` and any `Origin` whose full scheme/host/port differs,
  and runs on signup/signin and on cookie-authenticated mutations.
- `verify_csrf!` now compares the whole origin, not just `uri.host == request.host`; a URL
  with the right host but the wrong scheme or port is refused. Headerless non-browser
  clients (curl, the go-live preflight) keep working; only browser-carried cookies are gated.
- Five specs written first and watched fail (4 red → 5 green). Suite 125 examples / 0
  failures; both browser journeys pass against a live Puma; TLS rehearsal stays green.

### Fixed (CI smoke test was stale after K-35, 2026-11-20) — verified

- The Compose smoke step still asserted that a v3 `GET /secret/:key` returns the value and
  that a second GET is `404`. Since T-95 GET is a non-consuming preview, so GitHub CI went
  red (`jq .secret_value` returned `null`; an earlier `curl (56)` during startup was a red
  herring, not the failing assertion).
- The step now asserts the GET preview carries no value, reveals with
  `POST /api/v3/guest/secret/:key/reveal`, and expects `404` on replay. Reproduced locally
  on the production image: GET → metadata only, POST → `ci-smoke`, replay → `404`. The
  protected `.github/workflows/` path was changed only with explicit operator approval.

### Fixed (a HEAD request burned a v1 secret, 2026-11-20) — verified

- `HEAD /api/v1/secret/:key` used to be rewritten to GET by the HEAD middleware, and the
  frozen v1 GET consumes the secret. The middleware then discarded the body, so a link
  unfurler or monitoring probe could destroy a secret without ever receiving it.
- HEAD on that route now answers `405` with `Allow: GET, POST` and writes nothing. A spec
  was written first and watched fail (`200` → `405`), then confirmed green.
- Verified live over Puma: two HEADs → `405`, `POST …/secret/:key` → `200` with the value,
  replay → `404`. Full suite: `120 examples, 0 failures`; both browser journeys pass.

### Security (Puma patch bump, 2026-11-20) — verified

- A fresh `bundler-audit check --update` found four advisories against the locked Puma
  7.2.1 (TLS cipher filter, accept-loop file-descriptor flood, slow-reader worker
  retention, and `100 Continue` reactor stall). All are fixed in 7.2.2+.
- `Gemfile` already declared `~> 7.2`, so only `Gemfile.lock` changed (7.2.1 → 7.2.3).
  No new dependency and no server change; rationale in `docs/DECISIONS.md` D-015.
- Verified after the bump: `bundler-audit check --update` reports 0 vulnerabilities across
  1379 advisories, the production image builds and reports Puma 7.2.3, and the backend
  suite still passes 119 examples / 0 failures. `npm audit --audit-level=high` reports 0.

### Changed (a 1-character passphrase was not an access gate, 2026-11-12) — verified

- **Breaking for API clients:** `passphrase` must now be at least 8 bytes, or absent/empty
  for "no passphrase". A 1–7 byte passphrase used to be accepted and is now
  `422 validation_error` with nothing written. Records created before this change still
  reveal with their original (shorter) passphrase — the floor is enforced on create only.
- The old behaviour was deliberate but indefensible: the per-IP reveal limiter is the only
  guessing control, so a one-character gate falls in seconds and distributed guessing
  defeats the limiter further. Rationale and the rejected alternatives: `docs/DECISIONS.md`
  D-014.
- UI: the passphrase field has `minlength`, mirrors the check before sending, and says
  "8 characters minimum"; the OpenAPI document carries `minLength: 8`. Spec rewritten and
  watched fail (`201` → `422`); suite 119 examples, 11 Vitest, build clean.
- The committed browser journey covers it too: typing a 5-byte passphrase leaves the field
  flagged `tooShort` with no link created, and a direct `fetch` of the conceal route answers
  `422 validation_error`. Both journeys re-run against a live Puma + Redis DB 15.

### Fixed (a chunked request bypassed the body cap, 2026-11-12) — verified

- `POST /api/v1/share` only compared `CONTENT_LENGTH` with `MAX_SECRET_BYTES + 16 KiB`, and a
  `Transfer-Encoding: chunked` request sends no length. Rack then parsed the entire form body
  before any validation saw it, so the actual read was unbounded: with `MAX_SECRET_BYTES=16`,
  a 128 KB form post carrying a 5-byte secret was answered `200`. A deployment could be made
  to allocate whatever a client sent.
- The form path now reads through the same capped helper the JSON path uses. A body over the
  ceiling answers `413 payload_too_large` and writes nothing, whether or not a length was
  declared; a normal form post and v1 JSON are unchanged (`200`). Status precedence is kept:
  a declared oversized body is still refused before the rate limiter is asked.
- Spec written first and watched fail (`200` → `413`, plus "no keys written"). Live through
  Puma: a 2 MB chunked form post → `413`, a normal form post → `200`. Suite 118 examples.

### Verified (a corrupted record survives a reveal, 2026-11-12) — covered

- The tamper guarantee is now tested over HTTP with real crypto, not a stubbed decrypt: a
  flipped ciphertext byte in Redis makes the reveal answer `500 internal_error` with no
  plaintext and the record still present, and putting the original bytes back reveals it
  once. Confirmed live as well as in the suite.

### Fixed (a full Redis answers 503 and has a ceiling, 2026-11-12) — verified

- `compose.yaml` never set `--maxmemory`, so `maxmemory` was `0`: `noeviction` had nothing
  to act on and `onetime_redis_memory_used_ratio` was not exported at all, which made the
  alert documented in DEPLOYMENT.md §5.1 impossible to satisfy. Compose now sets
  `--maxmemory ${REDIS_MAXMEMORY:-256mb}`, and the gauge appears
  (`onetime_redis_memory_max_bytes 268435456`, ratio `0.003898` on a fresh stack).
- With Redis at the ceiling, a write was reported as **`500 internal_error`**. It is a
  datastore condition that clears itself, so it is now `503 service_unavailable` with
  `Retry-After`: `datastore_error?` matches Redis's `OOM command not allowed` as well as
  connection failures (failing spec first, 500 → 503).
- Reveals also answer `503` at the ceiling — the atomic consume is a Lua `EVAL`, which Redis
  refuses to run when out of memory — and **nothing is lost**: on a 6 MB stack the write
  that crossed the ceiling got `503` + `Retry-After: 5`, and the secrets stored before it
  revealed `200` with full content once `maxmemory` was raised. DEPLOYMENT.md §9 says so,
  including that TTLs keep running while storage is full.

### Verified (the `SECRET` rotation runbook, drilled 2026-11-12)

- `RUNBOOK.md` §1 run verbatim through Compose with two secrets, one passphrase-protected:
  `bin/ots rotate-key` printed `Re-encrypted 2 secret(s) with the new key.`
- Restarting with the **old** key — which the documented sequence invites, because the `up`
  command it shows does not carry `SECRET` — answers `500 {"code":"internal_error",
  "message":"Stored secret failed integrity verification"}`, and **both records remain in
  Redis**. That is D-013 doing its job: a half-finished rotation is recoverable, not
  destructive.
- With the new key both secrets revealed `200`, and the passphrase gate still held.
- §1 now puts `SECRET=$NEW` **before** the restart, quotes the CLI's own reminder, and
  records this drill so the trap is documented rather than discovered.

### Fixed (the runbook's lockout reset could not work, 2026-11-12) — verified

- `RUNBOOK.md` §4's rate-limit reset was `redis-cli DEL …` with no password: on an
  authenticated Redis it prints `NOAUTH Authentication required.` and **exits 0**, so an
  operator following it mid-incident would have believed the client was unblocked while it
  was not.
- It also implied the limiter key contains the client IP. That holds only when
  `TRUST_PROXY=true` and the peer is trusted; with the proxy untrusted the segment is the
  direct peer — measured key: `limiter:172.22.0.1:conceal`, the Docker gateway.
- Drilled end to end with `RATE_LIMIT_CONCEAL=2`: `201`, `201`, `429` with the two counter
  keys present, then the documented authenticated `DEL` of both, then `201` again.

### Fixed (the go-live self-test passed for the wrong reason, 2026-11-12) — verified

- `script/preflight_selftest.sh` re-run after the Redis host rule became durable: **4/5**.
  The "reachable Redis must FAIL the isolation check" case reported *"wanted fail, got exit
  0"* — because the self-test's own stack used the production subnet, which the host
  firewall now denies to every host process, so a reachable Redis could not be created and
  the case had nothing to catch.
- The self-test stack now gets its own subnet (`PF_REDIS_SUBNET`, default
  `172.30.99.0/24`) and refuses the production subnet outright. Re-run: **5/5 PASSED**, so
  the gate is still proven to fail on a bad certificate, a plain-HTTP 200, and a reachable
  Redis — not merely to print PASS.
- Also re-verified afterwards: the self-test leaves no containers, networks or volumes; the
  `AUTH_MODE=simple` browser journey is green; `/metrics` answers `404` while
  `METRICS_ENABLED` is off.

### Fixed (a link preview can no longer burn a secret through the API, 2026-11-12) — verified

- `GET /api/v3/guest/secret/:key` **consumed** the secret. The share link was always safe —
  the SPA reveals only on an explicit confirm — but anyone pasting an API URL into Slack or
  Teams had it destroyed by the unfurl before the recipient clicked (K-35).
- GET now returns metadata and never touches the record: `{"passphrase_required": …,
  "metadata": {kind, filename, created_at, ttl}}`. **`POST …/reveal` is the only route that
  spends a secret.** Nothing is decrypted on a peek, so a rotated `SECRET` answers `200`
  instead of turning a status check into a `500`.
- The SPA already revealed via POST, so the UI is unchanged; API clients that relied on GET
  must switch to `POST …/reveal`. The frozen v1 contract is untouched — `GET
  /api/v1/secret/:key` still consumes, and API.md §4 says link the UI, not a v1 API URL.
- Verified through the production image: three GETs in a row → `200` metadata
  each time with the key intact, `POST` → `200` with the value, next `GET` → `404`; a
  protected secret → `passphrase_required: true` with no content, `POST {}` → `401
  passphrase_required`, correct passphrase → `200`.
- `script/loadtest.rb` raced GETs for its single-use invariant, which would have counted 8
  winners per key after this change; it races `POST …/reveal` now — 100/100 revealed exactly
  once. Browser journey green. Specs 116.

### Verified (the deployment path still holds after the ceiling change, 2026-11-12)

- `script/tls-rehearsal.sh --with-redis` → **`PREFLIGHT PASSED` (0 skipped)**, exit 0: 7 TLS
  assertions (chain, HSTS, hardening headers, `Secure`/`HttpOnly`/`SameSite` cookie via a
  throwaway signup, HTTP→HTTPS 301) plus 2 Redis-isolation assertions. Adding `--maxmemory`
  to Compose did not disturb the production path.
- `script/loadtest.rb 200 20` against that stack: 200 secrets, 161.1 creates/s, **200/200
  revealed exactly once**, and Redis used 1.36 MB of the 256 MB ceiling. DEPLOYMENT.md §9 now
  carries that measurement as the sizing guide (~7 KB per small secret ≈ 35k live secrets).

### Docs (milestone documents unfrozen from the M2 snapshot, 2026-11-12) — verified

- `PRD.md` acceptance item 6 still said CI "has not yet run on GitHub (K-32)" — CI has been
  green for over a day and the same file's resolved row says so. Its status line and the
  spec count (94 → 114) were from the M2 snapshot.
- `ROADMAP.md` opened with "94 specs, parity 60.6/100 with 10/11 must-haves" and listed the
  in-repo operational gates as still ahead, although Redis isolation, metrics, scanning,
  rotation, backups and the TLS rehearsal all closed since. It now states 114 specs, the
  parity tool's current 63.0/100 with 11/11 must-haves, and names TLS-on-your-domain as the
  one remaining gate.
- `README.md` pointed readers at `replica/parity.md` for a 60.6 figure; it now gives the
  current score and the command that produces it.

### Docs (TECH_STACK versions and an incident command that lied, 2026-11-12) — verified

- `TECH_STACK.md` listed Puma `~> 6.6`, Roda `~> 3.87` and Zod `^3.24.1`, and called the
  frontend "scaffolded". The lockfiles resolve **7.2.1**, **3.109.0** and **^4.6.7** — the
  Puma and Zod jumps being the CVE fixes from T-74.
- `RUNBOOK.md` §2 told operators to confirm Redis state with `redis-cli DBSIZE`. With
  `requirepass` set that prints `NOAUTH Authentication required.` **and exits 0**, so an
  incident responder would read it as "0 keys, Redis is empty". It now passes the password.
- New `RUNBOOK.md` §2b covers the mode the Redis ceiling introduces: health `ok` while
  writes and reveals `503`, why the `EVAL` consume is refused, what to raise, and why
  lowering `maxmemory` to force eviction is the wrong fix.

### Docs (status files no longer contradict the code, 2026-11-12) — verified

- `KNOWN_ISSUES.md` still listed accounts, the dashboard, the admin CLI, OpenAPI
  generation, Docker packaging and CI as "missing product behaviour" — all shipped, and
  K-31 still called metrics open. The list now names only what is genuinely absent
  (organizations, file secrets, email jobs, MFA, i18n, v2, full mode), and K-36 records the
  Redis-ceiling `500` → `503` fix.
- `README.md`'s status banner said TLS, Redis auth, backups, metrics, scanning and key
  rotation were "still open" (only TLS-on-your-host is), its "not built yet" list included
  the OpenAPI document (served at `/api/v3/openapi.json`), and it named Puma 6 (7.2.1). The
  stray duplicated `# OneShotLink` heading at EOF is gone.
- `PRODUCTION_READINESS.md` gained the memory-ceiling gate and now tells operators to set
  `REDIS_MAXMEMORY` above their working set.
- Example counts synchronised to **114** in `AGENTS.md`, `API.md`, `TESTING.md`, `README.md`
  and `TASKS.md`, and TESTING's per-file table updated.

### Docs (TESTING.md recounted from the suite, 2026-11-12) — verified

- The coverage table was stale and incomplete: **94** backend examples (really 113), **9**
  Vitest tests (really 11), and `spec/unit/metrics_spec.rb` +
  `spec/integration/metrics_spec.rb` were missing entirely. Every count in the table now
  comes from running `rspec` on that file, not from adding up the previous table.
- Three claims had outlived the code: "a browser E2E run (Playwright) is out of v1 scope"
  and "the browser script lives outside the repo for M2" (both journeys are committed and
  run in CI), and "vitest (planned)" (it exists). Bundle sizes refreshed too (208/14 kB).
- Documented the new spec guard: the suite refuses to run when another client is attached to
  DB 15, and gets a Docker command for the test Redis since `redis-server` is not installed
  on every host.

### Docs (API contract audited against the routes, 2026-11-12) — verified

- `API.md` documented a **`colonel` admin API that does not exist**. `GET
  /api/v3/colonel/stats` answers `404`; there are no colonel routes, models or specs. It is
  now listed with the deferred endpoints, with `bin/ots customers …` named as what operators
  use today.
- v1 reveal metadata was documented as `{ttl, kind}`; the live response is
  `{kind, filename, created_at, ttl}`. `API.md` promises v1 shapes must not change, so the
  doc was wrong, not the endpoint.
- `AUTH_MODE=full` was described as "not reachable yet"; it answers `501 not_configured` and
  two specs assert it.
- The OpenAPI section pointed at a planned file (`lib/onetime/openapi.rb`, "planned T-44")
  and claimed a generated copy lives in `docs/openapi.json` — that file has never existed.
  It now names `lib/onetime/web/openapi.rb`, explains that the served document is the source
  of truth, and states that every Redis-backed route documents `503`.
- Reveal is documented as consuming only after the passphrase check and the decryption
  succeed (D-013), and the examples footer carries this session's evidence: 113 examples and
  live v1 shapes copied from responses.

### Docs (reconciled with the code, 2026-11-12) — verified

- `ARCHITECTURE.md` and `DATABASE.md` claimed things that were not true any more: a folder
  tree with `apps/api/v1.rb`, separate v1/v3 modules, organization/custom-domain models and
  a `docker-compose.full.yml` (none exist — both API versions are routes in
  `lib/onetime/web/app.rb`); creation described as "not transactional… crash windows can
  leave orphaned receipts" (it is one `MULTI`/`EXEC`); reveal documented as
  verify → consume → decrypt; Redis outages documented as `500`; rotation documented as
  "no re-encryption tool"; and the 1 MiB boundary marked pending. All of it now matches the
  code, and D-005 was amended with a new D-013 recording why decryption moved ahead of the
  consume.

### Fixed (a rotated key no longer eats secrets, 2026-11-12) — verified

- **Reveal decrypts before it consumes.** `Logic::RevealSecret` consumed the record and then
  decrypted it, so a record it could not read — a rotated `SECRET`, a wrong key in the
  environment, a corrupt entry — was deleted before the failure surfaced. The expensive,
  pure checks now run first and the one irreversible step last, which matches the rule the
  passphrase gate already followed: nothing is destroyed until the reveal can succeed.
  A failing spec came first (`404` on the retry, because the record was gone), then the fix;
  then the live drill: with the old key still configured the reveal answers `500` and
  `EXISTS secret:object:<key>` stays `1`, and after switching to the new key and restarting,
  the same secret reveals normally. Suite 113 examples, 0 failures.

### Changed (production hardening pass, 2026-11-12) — verified

- **A datastore outage is now reported honestly.** Redis connection failures map to
  `503 service_unavailable` with a `Retry-After` hint on both API versions (v1 keeps its
  `message` shape) instead of a generic `500 internal_error`, so clients and load balancers
  back off rather than treating it as a bad request. The message is fixed text; the Redis
  error string and the secret never reach the response body.
- **The spec suite refuses a shared database.** Before flushing, it counts the clients
  attached to Redis DB 15 and aborts with an actionable message if another server or a
  second suite is using it — flushing a live database could otherwise corrupt its state and
  let a run report fewer examples than it should.
- **The loop-engineering scaffolding is gone.** `LOOP.md`, `STATE.md`, `loop-budget.md`,
  `loop-constraints.md`, `loop-run-log.md`, `gate.yaml`, `script/loop-free-pi.sh` and the
  `.claude/` loop skills/agent are removed, along with every reference to them. The binding
  rules they carried already live in `AGENTS.md`, `SECURITY.md`, `TESTING.md`, `RUNBOOK.md`
  and `TECH_STACK.md`.

Verified end to end against the shipped image and Compose stack: `docker compose up --build`
→ both browser journeys pass → container runs as UID 10001 with a read-only rootfs, `cap_drop:
ALL` and no published Redis port → Redis stopped: `/health` `503`, writes `503` +
`Retry-After`, static pages still `200` → Redis restarted: health `ok`, create → reveal →
second reveal `404` → rate limiter allows 29 then `429` with `retry-after: 60` and
`X-RateLimit-*` → load test 200 secrets / 20 threads, 135.9 creates/s, every secret revealed
exactly once → `/metrics` serves `onetime_up`/`onetime_redis_up`/request counters →
`script/preflight_selftest.sh` 5/5. Backend suite 112 examples / 0 failures; Vitest 11;
typecheck + Vite build clean; `bundler-audit` and `npm audit` clean.

- **`APP_BIND` lets the app port stay private.** Compose published `APP_PORT` on every
  interface, so a host-proxied deployment had port 3000 open to the internet unless the
  operator rewrote the file. `APP_BIND` (default `0.0.0.0`, documented as `127.0.0.1` for a
  host proxy) fixes that; verified: `docker port` shows `127.0.0.1:3460`, loopback answers
  `200`, the LAN address is refused.
- **The deploy day is written down.** DEPLOYMENT.md §4.2 is an ordered first-go-live
  sequence — DNS, secrets, loopback bind, proxy config (Caddy and nginx), the Redis rule,
  the preflight gate, a real browser round-trip, first backup + restore drill, metrics and
  alerts, and how to record the deployment. Its `bin/ots backup`/`health`/`restore` commands
  and the reveal→404→restore cycle were run verbatim before writing them down.
- **The Redis plane has a stable subnet, and the host rule is proven.** `compose.yaml`
  pins the internal backend network to `10.77.13.0/24` (`REDIS_SUBNET`) instead of letting
  Docker assign one per project, so a host firewall rule keeps matching across redeploys
  and cannot be silently bypassed by a new random subnet. The documented `nft` OUTPUT rule
  was applied and verified: a host connection to `10.77.13.2:6379` now times out while the
  app still creates and reveals secrets, published test Redis on `:6399` is unaffected, and
  the full preflight ends **green with 0 skips** (`host cannot reach Redis` PASS). The
  rule lives in the host's own firewall (ufw `user.rules`, enabled at boot) rather than a
  temporary kernel table, so it survives reboot; the throwaway `nft` table used while
  proving it was removed, leaving exactly one mechanism.
- **`script/tls-rehearsal.sh` — the TLS gate is now repeatable without a domain.** It boots
  the production Compose stack behind a real TLS terminator (Caddy) with a throwaway local
  CA, then runs the real `script/preflight.sh` against it with certificate verification on.
  Result: 7/7 TLS assertions pass, including `Secure`/`HttpOnly`/`SameSite` on a session
  cookie obtained through a throwaway signup and the plain-HTTP → HTTPS redirect. With
  `--with-redis` the gate fails on exactly the one open item (`host can reach Redis`),
  which is the negative control proving the gate still has teeth. Documented in
  `TESTING.md` §3.2 and `PRODUCTION_READINESS.md`.

### Changed (the rules that mattered outlived the kit, 2026-11-12) — verified

- **`AGENTS.md` now carries the operating rules as its own section.** Deleting the
  automation kit also deleted the only written home of several rules that still bind a
  person or agent here: tell the human before pushing / no auto-merge / draft PR, verify by
  running rather than trusting a claim, never disable or weaken a test to get a green run,
  one change at a time, human review for the crypto/password/session/`web/app.rb`/infra
  paths, never edit `.env*`, the D-012 copy rules, status-of-record duties, dependency
  approval, and "report, do not deploy". They are in `AGENTS.md` §Operating rules, and the
  Docker-shaped test command is spelled out in §Required coding workflow. Loop-only
  mechanics (budget caps, pause-all, worktrees, ledgers, cron cadence, MCP connectors) were
  not carried over — they have no meaning without a loop.
- Audited after the change: 16 of 16 binding rules resolve to a live doc (`AGENTS.md`,
  `TESTING.md`, `SECURITY.md`, `docs/DECISIONS.md`, `TASKS.md`, `RUNBOOK.md`), and no
  tracked file references the kit except this changelog's history entries.

### Added (icons and social card, 2026-11-12) — verified

- **A real mark, drawn from the logo brief** (`replica/brand.md` §4): `site/favicon.svg` is
  one teal stroke, one colour, a link with both ends open at the seam — legible at 16px and
  scalable to the app icon. `site/app-icon.svg` is the opaque 72%-inset tile for icons that
  cannot carry transparency.
- **`script/build-assets.sh`** renders the set from those sources plus `site/og-card.html`:
  `favicon-16.png`, `favicon-32.png`, `apple-touch-icon.png` (180), `icon-512.png`, opaque
  `app-icon-1024.png`, and a 1200×630 `og.png` card carrying the tagline "Share a secret
  once." Icons land in `site/` and `frontend/public/` (Vite copies the latter into the
  served root), so the landing site and the app cannot drift apart.
- **Metadata:** every HTML head now links the icon set, `apple-touch-icon` and
  `og:image`/`twitter:image` with width, height and alt. `og:image` stays relative because
  no domain is registered yet; `replica/deploy.md` B2/B5 records that the operator must make
  it absolute at deploy time.

Verified: sizes and colour modes checked with Pillow (16/32/180/512/1024/1200×630; icons
opaque `RGB`, favicons `RGBA`); Puma serves `/favicon.svg`, `/favicon-32.png`,
`/apple-touch-icon.png` and `/og.png` as 200 with the right MIME; every local reference in
`site/` returns 200; headless Chrome over `/`, `/privacy.html` and `/terms.html` reports no
failed requests, no console errors, no third-party hosts and no horizontal overflow; the
1200×630 card was read back by a vision model with the text intact and nothing clipped; the
account and journey browser tests still pass; `script/brand-sweep.sh` exits 0.

### Added (`script/brand-sweep.sh`, the rebrand gate, 2026-11-12) — verified

- **The launch sweep now scans what ships instead of the whole checkout.** The replica-brand
  tool walks the filesystem and ignores `.gitignore`, so running it from the repo root also
  scanned prose and local run artifacts; it reported hits for this checkout's own directory
  name in agent notes and transcripts while every shipped surface was clean. The wrapper
  copies the tracked, non-prose files (`*.md` and `replica/` excluded, since the original
  belongs there as a comparison) into a temp tree and sweeps that: 95 files, exit 0.
  Untracked artifacts can no longer colour the result.
- Exit codes are `0` clean, `1` hits, `2` tool missing, so it can block a deploy. `AGENTS.md`,
  `TESTING.md` (quality gates), `ROADMAP.md` (M5 gate) and `replica/deploy.md` now name the
  script instead of the raw command.

Verified: exit 0 from the repo root and from another cwd; **negative controls** — planting
`Onetime Secret` in `site/index.html` gives exit 1 naming `site/index.html:6`, the same
string in `TASKS.md` or in an untracked file gives exit 0; `SWEEP=/nope` gives exit 2.

### Changed (account deletion is atomic, 2026-11-12) — verified

- **`DeleteAccount` runs as one Redis `MULTI`/`EXEC` instead of a chain of single commands.**
  Receipts, the owner index, every session record, the session index and the customer keys
  are queued after the two set reads and applied together, so a crash part-way through can
  no longer leave a half-deleted account (some receipts gone, the account still signed in).
  `Models::Session.digest_key` now owns the `session:<digest>` key shape so the deletion path
  and `Session.revoke_all` cannot drift apart.
- Account deletion is covered on all three levels it was missing: a new integration spec
  proves nothing is removed when the transaction fails, two Vitest cases pin the client call
  (`DELETE` + password body + `same-origin`) and the typed `401`, and the committed browser
  journey now deletes the account and checks `/api/v3/account/me` returns `401` afterwards.

Verified: `bundle exec rspec` → 110 examples, 0 failures; `npm --prefix frontend test` →
11 passing; `node e2e/accounts.mjs` and `node e2e/journey.mjs` against a live Puma `ok`.

### Added (account deletion, 2026-11-11) — verified

- **`DELETE /api/v3/account`** deletes the signed-in account: it asks for the password again
  rather than trusting the session, then removes the customer record, its email index, every
  live session and every receipt, and clears the cookie. A wrong password is `401` and
  deletes nothing (audited as `customer.delete_failed`).
- **Dashboard:** a "Delete account" section with a password field and a danger button.
- **Secrets that have not expired are left alone on purpose.** A link may already be in
  someone's inbox; that handover is not the account's to cancel, and the secret still expires
  on its own TTL.
- `API.md`, the OpenAPI document and `site/privacy.html` updated; the privacy page no longer
  says account deletion is missing.

Verified: 109 specs (5 new) — wrong password leaves the account intact, no session is `401`,
re-registering the freed email returns `201`, a live secret still reveals after deletion, and
`customer.deleted` is recorded in the audit stream.

### Added (landing site + legal pages, 2026-11-11) — verified locally, not deployed

- **`site/`** — a standalone static landing page plus `privacy.html` and `terms.html`, built
  from `replica/launch/landing.md`. Plain HTML with one local stylesheet: no build step, no
  third-party request, no analytics. It is deliberately not a Vue route, because the
  instance is the product and a marketing page would otherwise ship inside every self-hosted
  deployment.
- The privacy page states what is actually stored (secret ciphertext, receipts, account email
  plus Argon2id hash, hashed session tokens, request logs with no IP or body) and that the
  server can read a revealed secret — the honest version of D-012, not a zero-knowledge
  claim.
- The terms page states pre-alpha state, MIT licence, no warranty and no SLA, and leaves the
  operating entity and jurisdiction blank on purpose rather than inventing them.

Verified by headless Chrome at 1280px and 375px: all pages return 200, no page-level
overflow, even 55–56px section gaps, one `h1` per page, no duplicate ids, rendered contrast
16.74:1 (body), 7.30:1 (muted) and 5.47:1 (button); the only sub-3:1 pair is a decorative
hairline rule. Not deployed, no logo, no OG image, no analytics.

### Changed (R-09 rebrand, 2026-11-11) — verified (sweep, build, specs)

- **The product is now OneShotLink.** The original working title is gone from the UI, page
  title, OpenAPI document, README/PRD headings, package names, the Compose project, the CI
  image tag and the preflight default network name. Reason and screening evidence:
  `replica/brand.md`. The rebrand sweep exits `0` (baseline was 19 hits).
- **Rebranded copy** on the create/reveal/404 surfaces: "Share a secret once", "Create the
  link", "Your link, ready to send", "It can be opened once. Opening it deletes it." The
  passphrase is still described as an access check, never as zero-knowledge (D-012).
- **Operational consequence:** the Compose project is renamed, so volumes and networks are
  prefixed `oneshotlink_`. An existing instance keeps its data only if addressed by the old
  project name; nothing is migrated automatically. See DEPLOYMENT.md §3.
- **Accessible-name change:** the header brand link and `<title>` no longer say "One-time
  secret". Anything scraping the old title will notice.

### Added (go-live gate, 2026-11-11) — verified

- **`script/preflight_selftest.sh`** proves the gate cannot rot: it stands the app up
  behind a throwaway TLS terminator and asserts that `preflight.sh` passes on a good
  config and fails on a self-signed cert, a plain-HTTP 200, a host-reachable Redis, and
  a missing `HOST` (5 assertions, all passing). Wired into CI after the load test.
- **`script/preflight.sh`** turns the two remaining host gates into one command that
  exits non-zero on failure: HTTPS `200` with a validating chain, HSTS (rejecting
  `max-age=0`), the hardening headers, the session cookie's `Secure`/`HttpOnly`/`SameSite`
  flags (opt-in, since it creates an account), a plain-HTTP→HTTPS redirect, the Redis
  network being `internal`, and the host being **unable** to reach `redis:6379`. Supports
  `--cacert` and `--resolve` for pre-DNS verification. Verified against a local
  TLS-terminated stack: the pass path exits `0`, and untrusted certs, missing HSTS, a
  plain-HTTP 200, an unreachable host, and a reachable Redis each exit `1` with a
  specific message.

### Security (Redis network policy, 2026-11-11) — verified

- **Redis can no longer reach the internet (T-71).** Compose now puts Redis on an
  `internal: true` network (`backend`) and `web` on both `backend` and a `frontend`
  network that carries the published port. An internal network has no gateway, so Redis
  has no egress and cannot be reached from outside that network. Verified live: from the
  Redis container `nc 1.1.1.1:443` fails and DNS does not resolve, and the port is
  unreachable from a container on an unrelated bridge network — while create, reveal,
  the passphrase path, and backup/restore all still work. The `web` container now drops
  all Linux capabilities (`cap_drop: ALL`).
- **Residual, documented:** Docker attaches the host to the bridge, so a host process can
  still route to the container IP; `AUTH` is enforced there, and DEPLOYMENT.md §4.0 gives
  an nftables/ufw rule to block it.

### Added (metrics, 2026-11-11) — verified

- **Prometheus metrics endpoint (T-73).** `GET /metrics` (behind `METRICS_ENABLED`,
  default off) serves Prometheus text: `onetime_up`, `onetime_redis_up`,
  `onetime_version_info`, per-family request counters and duration sum/count,
  `onetime_errors_total`, and `onetime_redis_memory_used_ratio` (for the >=80% alert).
  The `family` label is a fixed set, so a secret key or raw path can never explode
  cardinality. Built on a new `Onetime::Metrics` module (no new dependency, no background
  thread) and a `Store.memory_stats` Redis INFO call. Verified live in the container and
  by 10 new specs (suite now 104). Alert thresholds are documented in DEPLOYMENT.md §5.1.

### Verified (restore drill, 2026-11-11)

- **Measured RTO (T-72).** Ran a real restore-into-clean-volume drill with 81 stored
  secrets: `bin/ots backup` 1.5 s, `docker compose down -v` + `up` to `/health = 200`
  10.5 s, `bin/ots restore` 1.7 s — **total RTO ≈ 12.4 s**. A sentinel secret returned
  `404` while the volume was gone and its value with the original TTL after the restore.
- **Fixed the documented backup path.** `/backups` did not exist under the read-only
  root filesystem, so the documented `bin/ots backup --out /backups/dump.json` failed with
  `ENOENT`/`EACCES`. Added a `backup-data` named volume and made the image create
  `/backups` owned by the app user, so the volume inherits that ownership and the command
  works as the normal (non-root) user and `docker cp` can read it back.

### Verified (TLS path, 2026-11-11)

- **App-side TLS behavior proven (T-70).** The app was run behind a real TLS terminator
  (Caddy with a local CA) using `SSL=true`, `HOST`, and `TRUST_PROXY`. Confirmed over
  HTTPS/2: `200` on `/health` with a valid chain, HSTS
  `max-age=31536000; includeSubDomains`, session cookie
  `secure; httponly; samesite=lax`, `201` create, and the full hardening header set.
  Negative controls with `SSL=false` dropped HSTS and the `Secure` flag, so both are
  config-driven rather than hardcoded.
- **`X-Forwarded-For` spoofing blocked.** With `TRUST_PROXY=false`, rotating the header
  did not reset the limiter (429 on the 4th request). With a trusted proxy, distinct XFF
  values got distinct buckets, while varying the leftmost value with a constant real
  client stayed in one bucket and 429'd on the 4th — the right-to-left walk stops at the
  first untrusted hop. A DEPLOYMENT.md §4.1 checklist covers the remaining live-domain
  checks.

### Fixed (CI, 2026-11-11) — verified

- **CI runs on GitHub (K-32):** the workflow now executes end to end. Its first real run
  (43060013486) passed dependency scanning, backend specs, and the frontend build, then
  failed in the container job: the load-test step opened with a bare
  `docker compose down -v`, and Compose interpolates `${SECRET}`/`${REDIS_PASSWORD}` on
  `down` as well as `up`, so the step aborted with "required variable SECRET is missing a
  value" before restarting the stack. The CI values moved to job level and the duplicated
  inline env was dropped. The rerun (43060570677) is green across all four jobs, and the
  load test reports **100/100 secrets revealed exactly once** on GitHub.

### Production hardening (2026-11-11) — verified

- **CLI completed (T-43):** `bin/ots` now ships in the image with `customers create`,
  `reset-password` (revokes all sessions), `list`, `show`, `set-role`, `health`,
  `backup`, `restore`, `rotate-key`, and `version`. All executed inside the production
  container. Passwords are never accepted in argv.
- **Key rotation (T-65):** `bin/ots rotate-key` re-encrypts every stored secret under a new
  `SECRET` while preserving TTLs. Verified live: 21 secrets rotated, a pre-rotation secret
  still decrypts under the new key, and the old key fails.
- **Backup/restore (T-72):** `bin/ots backup`/`restore` export and reload encrypted records
  (no plaintext, sessions excluded, TTLs preserved). Verified live: a deleted secret (404)
  decrypts again after restore.
- **Dependency scanning (T-74):** new `security` CI job runs `bundler-audit` and
  `npm audit --audit-level=high`. It surfaced real issues, now fixed: **Puma 6.6.1 →
  7.2.1** (2 high CVEs) and **zod 3 → 4.6.7** (1 high advisory). Both audits report 0
  vulnerabilities.
- **Audit trail (K-34):** append-only `audit:events` Redis stream records signup, signin,
  failed signin, signout, password change, session revocation, and reveal events. Only
  identifiers, request ids, and IPs — never emails, passwords, or secret values.
- **Load test (T-76):** `script/loadtest.rb` proves the single-use invariant under
  concurrency. Verified: 400 secrets, 40 threads, 8-way race, **0 double reveals**
  (~240 creates/s). Wired into CI.
- **OpenAPI 3.1 (T-44):** served at `/api/v3/openapi.json`; a spec asserts every documented
  path is mounted and every `$ref` resolves.
- **Exact boundary specs (T-47):** accepts exactly `MAX_SECRET_BYTES`, rejects one byte
  more; covers empty and one-character passphrases.
- **Redis auth (T-71):** Compose requires `REDIS_PASSWORD` (`--requirepass`), the web folds
  it into the URL via `Config.validated_redis_url`, and the healthcheck authenticates.
  Verified: unauthenticated `PING` returns `NOAUTH`. `rediss://` enables TLS.
- **Incident runbook (T-77):** `RUNBOOK.md` covers key compromise, Redis loss, reveal
  regression, rate-limit lockout, full-mode, rollback, and first-response checks.
- **Packaging fix:** `bin/` and `script/` are now copied into the runtime image, so the CLI
  and load test are available in production.

### Security (2026-11-11) — verified

- **Password change now revokes other sessions.** Sessions are recorded in a
  per-customer index (`customer:sessions:<id>`); changing a password deletes every other
  live session and keeps the caller signed in. Verified live in the production container
  (second device `401`, caller `200`) and covered by `spec/unit/session_spec.rb` (K-34).
- **Rate-limit visibility.** Every rate-limited response and every success within a limit
  now carries `X-RateLimit-Limit`, `X-RateLimit-Remaining`, and `X-RateLimit-Reset`, in
  addition to the existing `Retry-After` (K-26). Verified over HTTP: `201` with
  `remaining: 1`, then `429` with `remaining: 0`.
- Removed the unused `Crypto.data_key`; record keys derive from `SECRET` plus a per-record
  salt through a single function (K-09).

### Added (M3 simple-mode accounts, 2026-11-11) — verified

- Customer records backed by Redis: `customer:<id>` hash plus
  `customer:index:<sha256(normalized email)>` for uniqueness. Raw emails never appear in
  Redis keys; passwords are Argon2id hashes (bcrypt verified then rehashed on legacy login).
- Signup, signin, signout, `account/me`, `account/receipts`, and password change; signup
  and signin share `RATE_LIMIT_SIGNIN` (default 10/window). Duplicate email is `409
  email_taken`; login failures are a uniform `401 invalid_credentials`.
- Opaque session tokens stored under SHA-256-digest Redis keys with a sliding TTL.
  Cookie is `HttpOnly`, `SameSite=Lax`, `Secure` when `SSL=true`, path `/`.
- CSRF defense for cookie-authenticated mutations: `Sec-Fetch-Site: same-origin` or an
  `Origin` host matching `Host`; cross-site requests get `403 forbidden`.
- Owner receipts: authenticated conceal writes the owner sorted set; atomic reveal removes
  it. Dashboard lists the newest 50 receipts and prunes stale index entries.
- Vue views for signup, signin, and dashboard (receipts + password change), plus header
  Account link. Dashboard never receives or renders secret plaintext.
- `bin/ots customers create` / `customers reset-password`; hidden TTY prompt or
  `OTS_PASSWORD`. CLI does not accept passwords in argv and prints only id/email.
- Committed browser test `e2e/accounts.mjs` covering signup → owner receipt → reload →
  signout → signed-out prompt → signin.
- Backend suite grew to **68 examples, 0 failures**; Vitest remains 9 passing; production
  build emits 176.66 kB JS / 14.21 kB CSS.

### Added (production packaging, 2026-11-11) — verified

- Multi-stage `Dockerfile`: Node builds the SPA, Ruby runtime runs as UID 10001 with a
  read-only rootfs, no secrets in layers, and a `/health` HEALTHCHECK.
- `compose.yaml`: web + Redis 7.4 with AOF (`everysec`), `noeviction`, healthchecks,
  named volume, `no-new-privileges`; two Puma workers with post-fork Redis reset.
- CI workflow: backend RSpec against Redis DB 15, frontend typecheck/build, container
  build + Compose lifecycle smoke test.
- Boot-time `Config.validate!` fails closed on short/missing `SECRET`, invalid TTL/auth
  config, malformed proxy CIDRs, and non-positive limits.
- CSP, HSTS under `SSL=true`, Permissions-Policy, COOP, CORP, and
  `X-Permitted-Cross-Domain-Policies` on every response.
- Trusted-proxy client IP resolution: `X-Forwarded-For` is ignored unless the immediate
  peer is in `TRUSTED_PROXIES`; integration specs cover spoofing and trusted hops.
- Redacted request logging (`RequestLogger`): method/path/status/duration/request ID only;
  secret keys in API and UI paths become `<redacted>`.
- Vitest coverage for the Zod API client (9 tests); CI runs it before typecheck/build.
- Committed puppeteer E2E (`e2e/journey.mjs`) for create → reveal → gone and the
  wrong/correct passphrase path; CI runs it against the Compose stack.
- Immutable caching for hashed assets; `no-cache`/noindex for the SPA shell and deep
  links; HEAD served through GET with an empty body.
- HEAD served through GET routes with an empty body (`HeadRequests`).
- Redis connect/read/write timeouts and reconnect attempts from env.
- `PRODUCTION_READINESS.md` with verified gates, open ops items (T-70–T-77), and the
  minimum deployment checklist.
- Verified: image and Compose stack booted, non-root check, create → reveal → gone through
  the container, CSP headers on live responses, logs redacted; suite **55 examples, 0
  failures**.

### Added (M2 UI vertical slice, 2026-11-11) — verified

- `frontend/`: Vue 3 + TypeScript + Vite 6 + Tailwind 4 scaffold, strict `vue-tsc`
  typecheck, Vite build to `public/app`, dev proxy for `/api` and `/health`.
- Zod-validated API client (`config`, `conceal`, `reveal`) with typed `ApiError`.
- Conceal view: config-driven TTL, byte counter/cap, optional passphrase, copyable
  one-time link; plaintext is cleared after creation.
- Reveal view: explicit reveal action (no auto-reveal), passphrase prompt on 401,
  wrong-passphrase retry without consuming, destroyed state on 404, in-memory secret only.
- Accessible primitives (button, alert, copy, header/footer), skip link, focus moved to
  result headings, responsive layout at 375/768/1280 px.
- Rack serves the built SPA (`r.public`) with correct asset MIME and deep-link fallback;
  `X-Robots-Tag: noindex, nofollow` and `robots.txt` for secret paths.
- Verified: `npm run build` passes; headless Chrome completed create → reveal → gone and
  the wrong/correct passphrase path with `localStorage === "{}"`; backend suite now
  **41 examples, 0 failures**.
- Parity re-scored: **60.6/100, 10/11 must-haves**; the remaining must-have is the
  deliberate D-012 passphrase divergence. Report in `replica/parity.md`.
- Docs refreshed for M2.

### Added (M1 secret lifecycle, 2026-11-11) — verified

- Secret model + logic objects: encrypted JSON object and receipt hash written in one
  `MULTI`; verify → atomic consume → decrypt ordering; receipt/index cleanup on reveal.
- API v1 `POST /share`, `GET|POST /secret/:key` (form and JSON) and v3 guest
  `conceal` / `secret/:key[/reveal]`; owner aliases fail closed with `401` until sessions.
- Passphrase gate (Argon2id), TTL allowlist, 1 MiB cap, 413, per-IP limits with
  `Retry-After`, uniform 404s, request IDs, `no-store` and nosniff/frame/referrer headers.
- 14 new integration examples (40 total): create/reveal/gone, ciphertext-only Redis,
  wrong-passphrase preservation, 8-way reveal race, TTL expiry, v1 form+JSON, 413,
  429 (v1 + v3), full-mode 501, auth-disabled fail-closed.
- Design tokens (`replica/design/tokens.json`, `tokens.css`) and component specs; 12
  contrast pairs, 0 AA failures.
- `docs/DECISIONS.md` D-012: passphrase is an access gate, not zero-knowledge; K-21 is a
  documented parity gap. T-48 closed.
- Re-scored parity with `replica-diff`: **54.8/100, 9/11 must-haves** (from 5.8, 0/11);
  report in `replica/parity.md`.
- Verified live: Puma `:3100`, health `200`, create `201`, reveal `200`, second `404`;
  four parallel reveals → one `200`, three `404`. Suite: **40 examples, 0 failures**.
- Full docs refresh: README, API, DATABASE, SECURITY, TESTING, AGENTS, ROADMAP, TASKS,
  KNOWN_ISSUES.

### Added (documentation, 2026-11-11)

- `AGENTS.md` with OpenCode workflow, security rules, and definition of done.
- `README.md`, `PRD.md`, `ARCHITECTURE.md`, `TASKS.md`, `TECH_STACK.md`,
  `DESIGN_SYSTEM.md`, `DATABASE.md`, `API.md`, `SECURITY.md`, `TESTING.md`,
  `DEPLOYMENT.md`, `KNOWN_ISSUES.md`, `docs/DECISIONS.md`, `CHANGELOG.md`.
- `.env.example` (placeholders only) and `.gitignore`.

### Added (M0 runnable core, 2026-11-11) — verified

- `lib/onetime.rb`, `lib/onetime/version.rb`, `config.ru`, `config/puma.rb`, and a
  minimal Roda app serving `/health` and `/api/v3/config` with security headers,
  request IDs, typed JSON errors, and a no-store policy.
- Boot fails fast with an actionable message when `SECRET` is missing or shorter than
  32 bytes (verified: exit 1).
- `Gemfile.lock` (Docker/gems), `bcrypt` + `base64` declared, `.rspec`, RSpec harness
  pinned to Redis DB 15, 26 unit/integration examples.
- Hardened `Store.consume` to require the expected value, explicit `require "json"`,
  Argon2id parameters corrected (m_cost 16 = 64 MiB, p_cost 2), UTF-8 decrypt output.
- Verified: `bundle exec rspec` → **26 examples, 0 failures**; Puma boot + `/health`,
  `/api/v3/config`, and JSON 404 exercised with curl.

### Added (clone workflow, 2026-11-11)

- Installed the MIT `replica-*` skill pack (11 skills) under `~/.agents/skills/` and
  documented the mandatory clean-room workflow in `AGENTS.md`; pack's own tool tests
  pass (57).
- `replica/recon.md` and `replica/features.csv`: public-source recon of the Onetime
  Secret core loop, 20 screens (4 verified, 16 inferred), 10 flows, 7 entities, 27
  features. Baseline parity **5.8/100**, 0/11 must-haves.
- `replica/architecture.md`: v1 stack/schema/API/build order, adapted to Redis (no SQL).
- Recon gaps and the passphrase-parity discrepancy recorded (K-21, K-22, T-48).

### Added (scaffold, unverified)

- `Gemfile` declaring Roda, Rack 3, Puma, Redis, OJ, Argon2, dry-cli, i18n,
  SemanticLogger, and RSpec/rack-test. No lockfile yet.
- `lib/onetime/config.rb`: environment-driven settings, TTL parsing, auth-mode gate.
- `lib/onetime/crypto.rb`: AES-256-GCM with HKDF-derived per-record keys and
  constant-time comparison.
- `lib/onetime/store.rb`: Redis client, JSON helpers, atomic compare-and-delete Lua.
- `lib/onetime/limiter.rb`: fixed-window rate limiting in Lua.
- `lib/onetime/password.rb`: Argon2id hashing with bcrypt legacy verification.
- `lib/onetime/ids.rb`: opaque identifiers and hashed index keys.
- `lib/onetime/errors.rb`: typed errors with HTTP status and stable codes.

### Not yet present

HTTP server, API routes, models, logic objects, CLI, frontend, Docker packaging, tests,
OpenAPI document, LICENSE. See [TASKS.md](TASKS.md) and [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

## [0.1.0] — 2026-11-11

Initial scaffold checkpoint. No runtime behavior is verified; do not deploy.

[Unreleased]: https://github.com/aman-ali07/OneShotLink/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/aman-ali07/OneShotLink/compare/v0.1.0...v0.2.0
