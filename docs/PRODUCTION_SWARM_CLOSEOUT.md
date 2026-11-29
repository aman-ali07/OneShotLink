# Production-readiness swarm closeout — 2026-11-29

**Scope:** `onetime-secret` only. Branch `stage17-staging-prep`, HEAD `b5fe5a6` plus an
uncommitted working tree. No commit, tag, push, deploy, key rotation, credential use or host
firewall change was made.

**Method (agent.md §1 / .claude rules):** 14 agents in three waves.
1. Eight parallel read-only `.claude` persona audits: backend security, frontend/browser,
   docs/evidence, release gates, test integrity, dependency/config hygiene, API contract, diff
   scope. Each re-read findings against source; no finding was accepted on assertion alone.
2. Three disjoint fixer lanes (config/specs, status docs, frontend a11y/tokens), each with
   file-boundary constraints.
3. Three independent adversarial reviewers (code quality, security, test quality) attacking the
   final diff (§6).

## 1. Finding ledger

| ID | Sev | Finding (evidence) | Fix | Status |
| --- | --- | --- | --- | --- |
| F-01 | S2 | `Config.valid_ttl!` called bare `Integer("01800")` → `ArgumentError` → HTTP 500 on two public endpoints; `"010"` parsed as octal (reproduced in `ots-dev`) | Parse digit strings with `Integer(candidate, 10)`; shape guard kept; red→green spec (16/16) | CLOSED |
| F-02 | S3 | `body_key_aliases_spec.rb` defined top-level `JSON_HEADERS`/`PASSWORD`, colliding with two existing specs ("already initialized constant" warnings captured) | Renamed to `ALIAS_JSON_HEADERS`/`ALIAS_PASSWORD`; three files loaded together: 57/0, zero warnings | CLOSED |
| F-03 | S3 | Six preview/burn/GET ops emitted live 422 but did not document it (live probe + `openapi_spec.rb` gate) | Added 422 to all six ops; extended the gate; red (2 failures) → 31/31 green | CLOSED |
| F-04 | S3 | Both request-respond routes emit 403 with a cookie but documented only 201/404/409/413/422/429/503 | Added 403 to both ops; new red→green gate; 31/31 green | CLOSED |
| F-05 | S4 | `maxLength` documented as characters while the server enforces bytes; SDK claimed public-request aliases never need origin proof; API.md promised 501 for *every* /api path though HEAD v1 returns 405 | Added byte-limit descriptions, corrected SDK copy, documented both HEAD exceptions | CLOSED |
| F-06 | S2 | Vitest first SFC mount took 4.8–5.2 s (jsdom environment creation 62–84 % of runtime), so the 5 s default timed out: 2 failed / 38 passed | `testTimeout: 10000` in `frontend/vite.config.ts` with rationale; 8 files / 40 tests green twice | CLOSED |
| F-07 | S4 | Responder byte-limit status was outside `aria-describedby`; `tokens.json` lacked the two type sizes already in `tokens.css` | Associated `#request-secret-limit`; added `section: 34` / `hero: 56`; axe contrast 12/12, 40/41 Vitest | CLOSED |
| F-08 | S3 | Status docs called K-46 "CLOSED for staging", said env protection was 0, liveness detection "prose only", CLI still used a path capability, competitor matrix still reported alias drift | Reconciled all five to point-in-time vs current state; stale-string sweep found none | CLOSED |
| F-09 | S3 | Duplicate task ID T-152 and stale current-state counts (307/328/35 vs actual 342/41) across banners | Renamed the earlier row to T-155; synced TESTING.md (source of truth), AGENTS.md, README.md, KNOWN_ISSUES.md, SECURITY.md, PRD.md, TEST_REPORT.md, DESIGN_SYSTEM.md, site banner, FEATURE_MATRIX.md, ARCHITECTURE.md, IMPLEMENTATION_PLAN.md, GO_LIVE_REMINDER.md, RELEASE_CHECKLIST.md, CHANGELOG.md, TASKS.md | CLOSED |
| F-10 | S3 | Two required spec files are untracked, so a fresh HEAD checkout runs 307 examples; the full working tree is 342 (`ci.yml:77` runs plain rspec on a fresh checkout) | Both files are now **staged index-only** (reversible with `git restore --staged …`, `git diff --cached --check` exit 0); **human commit of the full tree** is still required for CI to see them | OPEN (commit) |
| F-11 | S3 | a11y journey audits only signed-out `/dashboard` and gone-phase `/request/:key`; new signed-in controls were not browser-audited | Re-ran the full `verify-deployment.sh` against an isolated local stack: axe 0 violations across 40 states including negative control; signed-in-only states still not separately audited | CLOSED (gate); signed-in-only states remain an accepted gap |
| F-12 | S4 | Full e2e journeys not re-run in this session | Started an isolated Compose project with throwaway secrets and ran `BASE_URL=http://127.0.0.1:3000 script/verify-deployment.sh`: **10 checks run, 0 failed — DEPLOYMENT VERIFIED** (all eight journeys) | CLOSED |
| F-13 | S3 | Adversarial security review: SDK copy claimed cross-site cookie requests to guest aliases yield 403, but those routes call no origin check | Narrowed the copy to the routes that actually read the cookie (owner aliases + `requests/respond`); kept `API.md` §1 canonical | CLOSED |
| F-14 | S2 | Adversarial security review: a queue item whose delivery hash is gone reset `attempts` to 0 on every pass and re-queued forever (~7 days of capability-bearing retries) | `return :skipped if record.empty?` in `Webhook.deliver`; new red→green spec (RED `:failed`, GREEN 22/22) | CLOSED |
| F-15 | S3 | Adversarial code review: `DELETE /api/v3/secret/{key}` and both v1 reveals emit 422 but did not document it; the "every operation" gate was a curated 12-op list | Added 422 (LegacyError for v1) to all three ops; extended the gate; RED `DELETE … must document validation errors` → 31/31 green | CLOSED |
| F-16 | S3 | Adversarial code review: `aria-describedby` referenced `#request-secret-limit` when config was pending/unreachable and that element was not rendered | Computed `answerDescribedBy` from the same predicate; new `RequestView.test.ts` regression asserts every referenced id exists; 41/41 Vitest | CLOSED |

No S1 finding and no change to the one-time-reveal invariant, atomic Lua consume, or crypto
ordering was found in any code lane. No new dependency, protected-path edit, or secret value was
introduced.

## 2. Closure table (red → green evidence)

| Finding | RED evidence | GREEN evidence |
| --- | --- | --- |
| F-01 | `rspec spec/unit/config_spec.rb`, seed 16361: `ArgumentError: invalid value for Integer(): "01800"`, 16 examples / 1 failure | same command, seed 23425: 16 / 0 |
| F-02 | three spec files together: four `already initialized constant` warnings | same command, seed 41235: 57 / 0, warnings `(none)` |
| F-03/F-04 | two new OpenAPI gates, seed 48703: 2 examples / 2 failures with `GET /api/v3/requests/{key} must document validation errors` and `POST /api/v3/requests/{key}/respond must document origin rejection` | `rspec spec/integration/openapi_spec.rb`, seed 6134: 31 / 0 |
| F-06 | default `npm run test`: 2 failed / 38 passed (5 s timeout on first mount) | `npm run test`: final tree 9 files / 41 tests, exit 0 |
| F-14 | new missing-delivery-hash spec: `expected :skipped, got :failed` (seed 47882) | `rspec spec/unit/webhook_spec.rb`: 22 / 0 (seed 43146) |
| F-15 | extended "every operation" gate: `DELETE /api/v3/secret/{key} must document validation errors` (seed 33477) | `rspec spec/integration/openapi_spec.rb`: 31 / 0 (seed 708) |
| F-16 | fresh reviewer's throwaway mount: `missing ids: ["request-secret-limit"]` when config rejects | new `RequestView.test.ts` asserts every describedby id exists: 41 / 41 Vitest |

## 3. Gate evidence (final tree)

| Gate | Command | Result |
| --- | --- | --- |
| Backend suite | `docker run --rm --network=host -v "$PWD":/app -v ots-bundle:/bundle -e BUNDLE_PATH=/bundle -w /app ots-dev bundle exec rspec` | **342 examples, 0 failures**, 1m21s, seed 24053 |
| Frontend tests | `cd frontend && npm run test` | **41 passed / 41**, 9 files, exit 0 (twice; `pool: "vmThreads"`, default 5 s timeout restored) |
| Typecheck + build | `npm run typecheck && npm run build` in `frontend/` | both exit 0; `index-B34FU9er.js` 256.67 kB, CSS 24.19 kB |
| Deployed-path verification | `BASE_URL=http://127.0.0.1:3000 script/verify-deployment.sh` against an isolated local Compose project | **10 checks run, 0 failed — DEPLOYMENT VERIFIED**; eight browser journeys pass; axe 0 WCAG 2.2 AA violations across 40 states plus negative control detected |
| Diff hygiene | `git diff --check` | exit 0, no output |
| Brand gate | `script/brand-sweep.sh` | `Clean. Nothing of the original's name, domain or colours found.` exit 0 |
| Parity | `python3 ~/.agents/skills/replica-diff/parity.py replica/features.csv` | 80.8 / 100, 23 counted, 11/11 must-haves |
| Preflight negative controls | `script/preflight_selftest.sh` | `PREFLIGHT SELFTEST PASSED (5 assertions)` — good config passes; bad cert, plain HTTP 200, reachable Redis and missing HOST all fail |
| TLS app side (T-70 rehearsal) | `script/tls-rehearsal.sh` | `PREFLIGHT PASSED (1 skipped)`: chain, HSTS, headers, cookie flags, 301; Redis isolation skipped |
| Contrast | `python3 ~/.agents/skills/replica-design/contrast.py replica/design/tokens.json` | 12 pairs, 0 failing AA |

## 4. Operator-owned blockers (cannot be closed from the repository)

| Gate | State |
| --- | --- |
| T-70 TLS on a real hostname | App side rehearsed twice; no production hostname/DNS/real certificate chain |
| T-71 Redis isolation | Compose network isolated and host rule proven on the reference host; deployed Upstash endpoint is publicly TCP-reachable — TLS + token AUTH only, no allowlist/ACL/Private Link |
| K-46 webhook worker | Signed delivery/HMAC/replay proven manually; **0 scheduled runs**, liveness job merged to `main` (`ba659a9`) but no scheduled run, workflow-level check masked by manual dispatch, failure-only queue alert, no egress restriction |
| Disclosed staging token | Must be rotated by the operator in the provider/GitHub secrets and the transcript purged |
| Release artifact | Uncommitted branch `stage17-staging-prep`; no commit/tag identifies the tree that produced the 342/0 run; protected-path sign-off and final go/no-go unsigned |
| CI coverage | The two required specs are staged but not committed; a fresh CI checkout still runs HEAD's 307 examples. A human commit of the full tree makes CI run 342 (no workflow change needed) |

## 5. Verdict

**Code-level GO; public launch NO-GO.** Every in-repo defect found by the swarm is closed with
red→green evidence or explicitly recorded as an evidence gap. The launch blockers above require
credentials, host/provider access or an explicit human decision; none was worked around. Copy
stays "free-tier beta — go-live pending"; no zero-knowledge/server-cannot-decrypt or production-ready
claim is made (D-012, PRODUCTION_READINESS.md §21).

## 6. Independent adversarial review

All three reviewers first returned **CHANGES REQUIRED** on the then-current diff; every finding
was closed and each reviewer re-reviewed the fixed tree.

| Reviewer | First pass | Re-review |
| --- | --- | --- |
| Security threat model | SDK CSRF overclaim; infinite webhook retry; partial capability-log gate | **APPROVE** — source-verified closures, no new finding, protected paths untouched, copy rules and NO-GO intact |
| Code quality | Curated 422 gate omitted DELETE/v1; dangling `aria-describedby` | **APPROVE** — served document carries all new 422s (v1 with `LegacyError`), 31/31 OpenAPI; mutation removing DELETE 422 kills the gate; new ARIA test fails on the old binding; sentinel hang still fails at default 5 s; 342/0 backend (seed 56159), 41/41 frontend |
| Test quality | Blanket 10 s timeout was unjustified (five cold-cache runs passed at 5 s; slowest 1.8 s) | **APPROVE** — no `testTimeout` remains; scratch removal of `vmThreads` still passed 41/41 at the default 5 s; re-runs 342/0 backend (seed 36365) and 41/41 frontend; scratch `console.info(url)` / `console.debug(key)` injections killed by the broadened gate |

The timeout override was removed and replaced with `pool: "vmThreads"`; two consecutive 41/41
runs passed with Vitest's default 5 s timeout, and jsdom's share of tracked time fell from
72–78 % to 49–54 %.
