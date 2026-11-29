# Go-live decision memo — OneShotLink

Snapshot: **2026-11-20**, verified on the `dd14fa7` tree plus the final `REDIS_PASSWORD`
sentinel guard (both pushed). Companion artifact:
[FEATURE_EVIDENCE.md](FEATURE_EVIDENCE.md).

> **Historical snapshot.** Spec counts and scores below are from that date (133/149 specs,
> 12 Vitest tests, parity 63.0). The current authoritative figures are in `TESTING.md`
> (285 backend specs, 28 Vitest tests) and `README.md` (parity 66.7). Do not treat the numbers
> in this memo as current; it is kept for the operator sequence and approval line only.

## Production audit: 84/100 — code-level only, NOT launchable

Every in-repo gap found by the four-role production audit is closed and verified below. The
remaining risks are operator-owned: TLS on a real hostname, a domain serving the legal
pages, trademark/handle screening, and a green preflight on the real host. The repo's binding
rule (`AGENTS.md`, `PRODUCTION_READINESS.md` §Verdict) still forbids calling this
"production ready" while T-70/T-71 are open. A **free-tier staging deployment now exists** at
`https://oneshotlink.onrender.com` with synthetic data (see `STAGING_TEST_REPORT.md`); no
production deploy or public release has been authorized.

## Gates re-run at `dd14fa7` (command → result)

| Gate | Command | Result |
| --- | --- | --- |
| Backend suite | `docker run … ots-dev bundle exec rspec` (Redis on :6400/15) | **133 examples, 0 failures** (seed 21790) |
| Frontend unit | `npm --prefix frontend run test` | **12 passed** (Vitest 5.1.0) |
| Frontend typecheck + build | `npm --prefix frontend run typecheck && npm --prefix frontend run build` | clean `vue-tsc`; 212.69 kB JS / 14.21 kB CSS |
| Rebrand gate | `script/brand-sweep.sh` | clean |
| Feature parity | `parity.py replica/features.csv` | **66.7 / 100**, must-haves **11 / 11** |
| Compose config | `SECRET=… REDIS_PASSWORD=… docker compose config --quiet` | OK |
| Image build | `docker build -t ots-prod:final-check .` | built `8180a4d41b81` |
| TLS rehearsal (app side of T-70) | `script/tls-rehearsal.sh` | `PREFLIGHT PASSED (1 skipped)` — validated chain, HSTS, headers, cookie flags, HTTP→HTTPS redirect |
| Browser lifecycle | `BASE_URL=… npm --prefix e2e test` | `ok: true`, zero console errors |
| Browser accounts | `BASE_URL=… npm --prefix e2e run test:accounts` | `accounts journey ok` |
| Load / single-use | `docker run … ruby script/loadtest.rb 100 20` | **100/100 revealed exactly once**, 0 wrong, 104 creates/s |
| Preflight self-test | `script/preflight_selftest.sh` | **5 assertions passed**, including both negative controls |
| Dependency audits | `bundler-audit check --update` / `npm audit --audit-level=high` | **0 vulnerabilities** across 1379 advisories / **0** |
| CI YAML | `ruby -ryaml -e 'YAML.load_file(…)'` | parses |

All local verification resources (`ots-final`, `ots-final-redis`, `ots-test-redis`) were
throwaway and have been torn down.

## In-repo gaps closed in this pass

| ID | Gap | Fix / evidence |
| --- | --- | --- |
| K-41 | Login/signup CSRF; CSRF checked only `uri.host` | Shared full-origin proof on signin/signup and cookie mutations; 5 specs red→green; 133/0 (T-104) |
| K-42 | Key rotation could resurrect a consumed secret | Lua compare-and-swap `Store.rewrite_if_unchanged` with `KEEPTTL`; 4 specs red→green (T-105) |
| K-43 | Backup lost owner receipts and customer zsets | Receipt hashes with TTL exported/restored; zset/set restore added; 2 specs red→green (T-106) |
| K-44 | `.env.example` placeholder passed boot validation (32 bytes) | Placeholders now `CHANGE-ME`; boot rejects both the short `SECRET` and the `REDIS_PASSWORD=CHANGE-ME` sentinel, with specs reading the committed example (T-107) |
| T-108 | Rollback prescribed a `docker pull` no-op; stale counts | Rollback checks out a known-good commit and rebuilds; live spec counts reconciled to 133 |
| T-109 | CI omitted brand sweep and Compose validation | Both added; rebrand tool pinned to SHA `77c9436` (hash verified locally against the installed tool) |

Earlier in the session K-38 cleared four newly disclosed Puma 7.2.1 advisories with a
7.2.3 lockfile bump (0 vulnerabilities today). Protected paths (`app.rb`, workflows) were
edited only with explicit operator approval.

## Product and developer pass (same date, pushed)

The three-pillar pass added `PROJECT_AUDIT.md`, `FEATURE_MATRIX.md` and
`IMPLEMENTATION_PLAN.md`, then executed Phases 1 and 2:

- **Product:** premium SPA shell, brand masthead, two-column conceal/reveal, dashboard
  summary and grouped settings, finished empty/loading/terminal states, and a wider static
  site with a CSS product preview. All e2e selectors and button labels were preserved.
- **Developer:** `docs/SDK.md` plus runnable curl/TypeScript/Python examples in `examples/`,
  and a code-grounded `docs/CRYPTO_SPEC.md` (the README's previously dangling links).
- **Honesty fixes:** landing FAQ now states that v3 `GET` is a preview, and the spec count was
  corrected to 134; no "zero-knowledge" or production-ready claim was added.
- **File secrets (T-116):** v3 accepts `kind: "file"` with strict base64 content, a safe
  filename and a 512 KiB decoded ceiling; the SPA has a Text/File switch and a browser-side
  download button. API.md, OpenAPI and the SDK guide were updated in the same change. v1 is
  untouched.
- **Evidence at the file-secret tree:** 149 backend examples / 0 failures, 12 Vitest, clean
  build (225.65 kB JS / 22.46 kB CSS), five browser journeys (text, accounts, file, requests, webhooks) green on
  a live stack, brand sweep clean, 12/12 AA contrast pairs, parity 63.0 with 11/11 must-haves,
  Compose config valid. File secrets are an unscored "not in the original" row; incoming
  secret requests are a scored `should` row and moved parity from 63.0 to 66.7.
  Screenshots at 375 px and 1280 px were reviewed with zero horizontal overflow.

Phase 4 (deployment readiness) is unchanged: the items below still need an operator and a
real host. Staging verification is recorded in `STAGING_TEST_REPORT.md`; no production deploy was performed.

## Phase 4 verification (full gate battery, re-run)

| Gate | Result |
| --- | --- |
| `bundle exec rspec` (Docker, Redis DB 15) | **149 examples, 0 failures** |
| Vitest / typecheck / build | **12 passed**; clean; 225.65 kB JS / 22.46 kB CSS |
| `script/brand-sweep.sh` | clean |
| Contrast check (`replica/design/tokens.json`) | **12 pairs, 0 failing AA** |
| `parity.py replica/features.csv` | **66.7 / 100**, must-haves **11 / 11** |
| `docker compose config --quiet` | OK |
| `docker build -t ots-prod:phase4 .` | built `709cc557e47d` |
| Three browser journeys | lifecycle `ok: true`, accounts `ok`, file `{"ok":true,"bytes":8,"replay":"404"}` |
| `script/loadtest.rb 100 20` | **100/100 revealed exactly once**, 0 wrong |
| `script/tls-rehearsal.sh` | `PREFLIGHT PASSED` (Redis isolation skipped by design) |
| `script/preflight_selftest.sh` | **5 assertions passed**, including negative controls |
| `bundler-audit check --update` / `npm audit --audit-level=high` | **0 vulnerabilities** / **0** |

The in-repo portion of Phase 4 is complete. It does **not** close T-70/T-71: a real hostname,
a public certificate chain, a green preflight on that host and the per-host firewall rule are
still operator actions. All verification containers and stacks were torn down.

## Incoming secret requests (T-117)

Owner-created public links accept exactly one encrypted text answer; the owner reveals it
once. Creation/listing/reveal require a session, preview/respond are public, and the
submission is guarded by `SET NX` so two responders cannot both win. Audit events use the
stable `request.*` names. The SPA has a responder route (`/request/:key`) and dashboard
create/list/reveal controls. Added API.md §5.3, OpenAPI paths/schemas, SDK guide, and a fourth
browser journey (`e2e/requests.mjs`): `{"ok":true,...,"errors":[]}` against a live Puma. No
passphrase on submitted answers — documented, not hidden.

## Signed webhooks (T-118)

Owners can register endpoints in the dashboard; events are metadata-only and delivered by
`bin/ots webhooks:work` with HMAC-SHA256, a stable `SET NX` delivery id and three-attempt
backoff. Verified with seven specs (including a local receiver that checked the signature and
single delivery), the worker CLI (`claimed=1 delivered=1`, receiver logged a signed
payload containing only identifiers), and a fifth browser journey. **Operator action:** the
worker is not scheduled by the web process and must be run periodically from the container.
Payloads never contain secret material; this is not end-to-end encrypted delivery.

## Open items — all require a human or a real host

| ID | Item | Owner | State |
| --- | --- | --- | --- |
| T-70 | TLS on a real hostname + public CA chain | operator | App side rehearsed twice: direct and behind Caddy. DNS and the real chain cannot be proved from the repo |
| B2 | Domain with legal pages actually served | operator | `site/privacy.html` / `site/terms.html` exist; no DNS, so `og:image` is still relative |
| B4 | Trademark/handle screening remainder | human + lawyer | Core markets screened; adjacent US marks, WIPO/Canada/handles and open-web search remain (`replica/brand.md` §2) |
| B5 | Preflight green on the real host | operator | Never run against a live domain; go/no-go for the managed tier |
| B6 | Host → Redis:6379 drop rule | operator (per host) | Applied and proven here (T-85/T-96); a new host must apply `DEPLOYMENT.md` §4.0 again. `replica/deploy.md` is now current on this point |
| — | Feature-matrix discrepancy | human decision | Four shipped capabilities are still `clone: no` in `replica/features.csv`; see `FEATURE_EVIDENCE.md`. Not changed — flipping them to raise the score would be invented parity |

## Operator sequence for a real go decision

1. Buy the domain; point `app.` and apex at the VM; serve `site/` at apex. Replace
   `https://app.your-domain.example/` in `site/index.html` (hero "Create a secret" CTA) with the
   real app URL before publishing — on the split-host topology `href="/"` just reloads the landing page.
2. Terminate TLS at the proxy; set `SSL=true`, `HOST=https://app.<domain>`, `TRUST_PROXY=true`,
   `TRUSTED_PROXIES=<proxy CIDRs>`; generate `SECRET`/`REDIS_PASSWORD` into a `0600` `.env`.
   The example placeholders now fail closed, so an unfilled copy cannot boot.
3. Apply the per-host Redis firewall rule (`DEPLOYMENT.md` §4.0).
4. Run `HOST=https://app.<domain> PREFLIGHT_ALLOW_SIGNUP=1 script/preflight.sh` and paste the
   output into `replica/deploy.md` §1. Exit 0 closes B5.
5. On the live domain: create → reveal → second reveal `404`; restore a backup into a scratch
   instance (receipts and owner index now come back too); re-run preflight after any change.
6. Only then record the live URL at the top of `replica/deploy.md`, close B2/B4/B5/B6, and ask
   the human for the go. Until then keep saying "production-packaged, go-live pending".

### Stage 17 staging preparation

Phase 0 decisions, the staging-isolation waiver awaiting operator acceptance, and the outstanding
human gates are recorded in [`STAGING_PHASE0.md`](STAGING_PHASE0.md). The staging resource now
exists; real target-host evidence is recorded in [`STAGING_TEST_REPORT.md`](../STAGING_TEST_REPORT.md).
K-46 is **NOT closed**, even for staging: signed delivery, HMAC and replay were proven manually,
but there have been 0 scheduled runs, the worker-liveness monitor is on `main` (`ba659a9`) but has never fired and its check can be masked by manual dispatch, and no worker egress restriction exists. T-70/T-71 remain operator-owned.
Public launch stays **NO-GO**.

### Free-tier (₹0) alternative sequence

For the approved free-tier stack (Render Free + Upstash Redis Free + GitHub Actions + Cloudflare
Pages), use [`deploy/free-tier/README.md`](../deploy/free-tier/README.md) instead of steps 1–4
above. It contains the Render environment contract (`rediss://`, `HOST` without a scheme, proxy
trust decision), the one-off migration gate, the ≥60 s health-check grace, the proposed ops
workflow, and the non-deploying verification script. On that stack T-71 is **substitute controls
only** (TLS + token AUTH; no IP allowlist/ACL/Private Link), and a `preflight.sh --skip-redis`
PASS proves nothing about Redis isolation. Nothing there has been deployed.

## Decisions not taken here

- `.claude/` remains untracked. D-011 keeps root `AGENTS.md` as the single instruction file;
  using the installed `production-audit` / `dev-team` skills is not a reason to vendor the tree.
- No deferred product features were added; they remain `no`/`skip` in the feature matrix.
- No deploy, key rotation, backup restore, or public "production ready" / "zero-knowledge"
  claim. Copy rules D-012 and the T-70/T-71 prohibition remain in force.

## Approval

Go/no-go owner: ______________________  Date: __________  Decision: __________
