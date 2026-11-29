# Zero-budget posture until traffic — OneShotLink

**Date:** 2026-11-29. **Constraint:** $0/month, no card, no paid custom domain, no credential use by
an agent. **Method:** six parallel read-only `.claude` persona lanes (release-infra,
security-threat-model, network/datastore, scheduler, docs/runbook, right-sized-design), applying
`agent.md` §1 (state assumptions, smallest change, evidence before claims). Provider facts were
re-fetched from official docs on 2026-11-29; each is cited with its URL below.

## 1. Verdict and the one sentence to remember

**$0 buys an unadvertised, synthetic-only free-tier beta — not a public production launch.**
Spending money cannot substitute for missing host evidence: T-70 needs a real hostname plus a
clean preflight, T-71 needs datastore-side isolation or written risk acceptance, K-46 needs an
observed scheduled run, egress proof and working alerts, and all release gates need human
signatures (`GO_LIVE_REMINDER.md:3,45-53,214-219`; `docs/PRODUCTION_SWARM_CLOSEOUT.md §4`).
Keep the copy **"free-tier beta — go-live pending"**. Never write "production ready" or
zero-knowledge while T-70/T-71 are open (`AGENTS.md` copy rules; D-012).

**Assumption stated explicitly:** "real hostname" has two readings. (a) An owned/brandable domain
— impossible at $0; (b) a stable publicly resolvable hostname with a publicly trusted certificate
— achievable free. This plan ranks the (b) substitutes and marks (a) as still OPEN.

## 2. Best $0 workaround per blocker

| Blocker | Best $0 workaround | What it actually closes | Residual / still OPEN |
| --- | --- | --- | --- |
| **T-70** real hostname + cert | Keep Render Free's managed TLS on a **new dedicated `*.onrender.com` service** (`HOST=<app>.onrender.com`, no scheme; `SSL=true`). If a stable free name is acceptable, DuckDNS + Caddy autocert (DNS-01) on a host you already control, or a free `eu.org` subdomain attached as a Render custom domain, can produce a full preflight with 0 skips. | Public CA chain, HSTS, hardening headers, cookie flags, 301, DNS you can change (DuckDNS/eu.org). | Provider-owned or third-level name — not an owned/brandable domain. Docs' T-70 definition stays **OPEN**; record as risk-accepted beta evidence, not closure. |
| **T-71** Redis isolation | **Replace Upstash Free with Aiven for Valkey Free**: datastore-side IP allowlist (no `0.0.0.0/0`/`::/0`), three Valkey ACL users (`ots_app`, `ots_backup`, `ots_worker`), `noeviction`, TLS on, backups on. Put the username in `REDIS_URL` (`rediss://ots_app@…`), otherwise `config.rb:224` forces the unrestricted `default` user. | **Public reachability closed** — unauthorised hosts time out; backup/worker credentials cannot consume secrets. | No VPC/Private Link/static IP; Render and GitHub egress CIDRs are shared — shared-CIDR co-tenancy remains. If the acceptance criterion is "no other tenant can ever route to the datastore", T-71 stays OPEN. **Verify IP filtering on the Free plan in the console before relying on it.** |
| **T-71 fallback** (no provider change) | Rotate the token; test `ACL SETUSER` on Upstash Free; split backup/worker users; keep `rediss://`, eviction OFF, no card. | Blast-radius reduction only. | Upstash IP allowlist is **not available on Free**; endpoint stays publicly TCP-reachable — T-71 **NOT ACHIEVED**. Record that exact wording. |
| **K-46** worker schedule + monitor | Keep GitHub Actions (public repo → free minutes) and add an **independent external monitor**: a secret-free cron-job.org job every 30–60 min GETs the public Actions API and alerts on a stale `created_at`. Fix the existing `worker-liveness` job to query `event=schedule` and widen queue alerting to depth **and** oldest-item age **and** `unknown`. If you already own an always-on box, a systemd timer + host ufw rules is more reliable at $0 (box already paid for). | Real scheduled run, missing-run detection, queue-lag alert, egress rule (443 + DNS only, block `169.254.0.0/16`). | GitHub schedules can be delayed/dropped and public repos disable them after 60 days of inactivity; the monitor detects that but does not fix it. Protected-path edits need your approval and merge. |
| **Token rotation** | Rotate in Upstash/Aiven console, update Render + GitHub `REDIS_URL`/`REDIS_PASSWORD`, redeploy, purge the transcript. | Removes the disclosed credential. | Credentials and chat purge are human-only; `gh secret list` shows names, not values, so it is not proof of rotation. |
| **CI coverage / commit** | Commit the whole tree (no workflow change): `ci.yml:77` runs plain `rspec` and `ci.yml:91` runs `npm --prefix frontend test`; both auto-discover files. | CI goes from HEAD's 307 to the tree's 342 backend and 35 → 41 Vitest. | Commit/push/tag are human-only; no agent will do them. |

### Explicit rejects at $0
- **Render Key Value Free** as system of record: in-memory only, all data lost on restart (`DATABASE.md:15`).
- **Upstash PAYG "free until traffic"**: adding a card immediately converts Free to paid; do not do it in the $0 phase.
- **Redis Cloud Free**: no TLS and no CIDR allowlist. **Dragonfly/Oracle/Koyeb/Railway/Fly**: need a card.
- **Cloudflare Workers KV / Durable Objects**: not a drop-in for the atomic Lua CAS (`store.rb:47-60`).
- **Cloudflare Quick Tunnel**: random hostname per run — not durable evidence.
- **Partial Cloudflare setup / Origin CA cert**: CNAME setup is paid-only; Origin CA is not publicly trusted.
- **mTLS or Workers TCP proxy in front of Upstash Free**: no first-party $0 evidence; does not change datastore reachability.
- **App-layer tricks as "isolation"**: ACLs limit commands/keys, not source IP; a proxy still holds the token.

## 3. Shield profile (no code changes)

From `deploy/free-tier/env.production.example`:
- `AUTH_MODE=disabled` → guest sharing works; account/webhook routes 403, so no K-46 work exists.
- `UI_ENABLED=false` → SPA shell 404; change to `true` only for an operator-approved proof window, then revert (account records written during the window remain in Redis).
- `METRICS_ENABLED=false`, `METRICS_TOKEN=` → uniform 404 on `/metrics` (staging verified).
- `TRUST_PROXY=false`, `TRUSTED_PROXIES=` empty → spoofed `X-Forwarded-*` ignored; all clients share one coarse rate-limit bucket (fail-safe, not per-client).
- Keep all rate limits at documented defaults (conceal 30, reveal 60, passphrase 5/900 s, etc.); never loosen them.
- `WEBHOOK_ALLOW_PRIVATE` unset; `SSL=true`; `HOST=<host>` without scheme; `WEB_CONCURRENCY=1`; `REDIS_URL` explicitly `rediss://`.
- Daily **GPG-encrypted** backup (`gpg --symmetric --cipher-algo AES256`, passphrase via stdin), `0600` source, short retention; restore only on a scratch instance (`script/restore-drill.sh`).
- CDN: exclude `ClientRequestURI`/`ClientRequestPath` and bodies from any Cloudflare logging; keep hash-fragment links and static-path body-key aliases; re-verify on the deployed host (local CDP proof is not deploy proof).

## 4. When to spend (trigger thresholds)

All triggers are policy proposals derived from documented caps (70–80% rule from
`FREE_TIER_DEPLOYMENT_PLAN.md:389`), not measured production usage.

| Resource | $0 ceiling (repo-documented) | Spend trigger |
| --- | --- | --- |
| Upstash commands | 500k/month; Free over-limit behaviour **unverified** | 350k–400k commands/month |
| Upstash storage | 250 MB, eviction OFF (enabling it destroys unexpired secrets) | 175–200 MB, or first write/reveal 503 at the ceiling |
| Render compute | 750 instance-h, 5 GB egress, 500 build-min; 15-min idle spin-down | 525–600 h, 3.5–4 GB, 350–400 build-min, any quota notice, or a real-user cold-start 503 |
| GitHub Actions | Public repo free; private draws $12 allowance; schedules drop/delay, 60-day inactivity disable | Repo goes private, budget nears $12, or a missed run loses a real delivery |
| Rate limits | 30 conceal / 60 reveal per 60 s in one shared bucket | First legitimate 429 under real traffic |
| Isolation/compliance | Shared egress CIDRs, no HA/SLA/encryption-at-rest | Token control fails or a customer/compliance requirement appears |
| Domain | No paid domain in $0 phase | Signed public-launch decision (then buy hostname and re-run clean preflight) |

Cheapest first paid step on Upstash: PAYG $0.20/100k commands, hard monthly budget cap set
**immediately** after adding a card; IP allowlist becomes available. Prod Pack (+$200/mo/database)
only if SLA/HA/encryption-at-rest/SOC2 is actually required; Private Link is Enterprise-only.
If on Aiven, upgrade the Valkey plan for VPC/static IP/SLA (check `aiven.io/pricing` before buying).
Render dedicated outbound IP is $100/mo and Pro-plan only.

## 5. Human-only runbook (commands for you; none were executed by an agent)

**A. Rotate the disclosed token**
1. Rotate in the Upstash/Aiven console for DB `oneshotlink_redis_DB` (`ap-south-1`). Keep Free plan,
   Auto Upgrade OFF, eviction OFF, no card. Operator verifies `REDISCLI_AUTH='<token>' redis-cli -u
   'rediss://<host>:6379' PING` → `PONG`; plaintext attempt fails; tokenless TLS → `NOAUTH`.
2. Update Render env `REDIS_PASSWORD` **and** `REDIS_URL` (token is in both), and the GitHub
   `staging` environment secrets with the same two names. Keep `SECRET` and `BACKUP_PASSPHRASE`
   unchanged, `WEBHOOK_ALLOW_PRIVATE` empty, the required reviewer (`aman-ali07`) intact.
3. Redeploy staging; verify `curl -fsS https://oneshotlink.onrender.com/health` → `200`.
4. Purge the transcript that carried the token. `gh secret list` shows names only — it cannot prove
   rotation. Evidence: `GO_LIVE_REMINDER.md:47,88-93`, `docs/STAGING_PHASE0.md:58-60`.

**B. Commit the release tree**
```bash
cd /home/aman/projects/onetime-secret
git status --short                    # review all paths
git diff --check                      # exit 0
git diff --cached --name-only         # the 2 specs are already staged (index-only)
git add -A                            # stage the full tree (reversible: git reset)
git diff --cached --check
git diff --cached --stat
# re-run gates on the staged tree: rspec 342/0, vitest 41/41, typecheck, build,
# brand sweep, preflight self-test; then commit manually:
git commit -m "release: commit stage-17 tree with CI-complete specs"
# tell the human before pushing; draft PR only, never auto-merge:
git push -u origin HEAD
gh pr create --draft --title "<title>" --body "<body>" --base <base>
```
The current branch is `stage17-staging-prep` at HEAD `b5fe5a6`; there is no tag. Tag only if you
declare a release boundary (`CHANGELOG.md` work is under `[Unreleased]`). Protected paths
(`crypto.rb`, `web/app.rb`, `compose.yaml`, `.github/workflows/`, `.env*`, `*.pem`/`*.key`) are
**not** modified in this working tree; sign-off closes the release record, not a new diff.

**C. Make CI run 342** — no workflow edit needed. After push, check the Actions run for
`342 examples, 0 failures` and `41 passed`. Do not weaken or skip tests to get green.

**D. Sign the gates** — `RELEASE_CHECKLIST.md §6` and `docs/GO_LIVE_HANDOFF.md` signature lines
must be filled by a person, not from an agent report. Flip the verdict only after real host
evidence for T-70/T-71/K-46, token rotation, CDN decision and the final go/no-go.

**K-46 protected-path fixes (need your approval and merge):** correct `ci.yml:181-218` to query
`event=schedule` (its current `status=success&per_page=1` is refreshed by its own
`workflow_dispatch` runs and can mask a dead cron); make the queue alert unconditional on depth,
oldest-item age (`ZRANGE webhook:queue 0 0 WITHSCORES`) and `unknown`; test scoped runner egress
(443 + DNS, deny `169.254.0.0/16`) with a rollback; mirror changes in
`deploy/free-tier/ops-free-tier.yml`. Then prove with
`gh run list --workflow=ops-free-tier.yml --event=schedule` that a real run fired.

**T-70 host evidence (minimal free beta):**
```bash
curl -fsS -o /dev/null -w 'http=%{http_code} verify=%{ssl_verify_result}\n' https://<host>/health
HOST=https://<host> PREFLIGHT_ALLOW_SIGNUP=1 script/preflight.sh --skip-redis
openssl s_client -connect <host>:443 -servername <host> </dev/null 2>/dev/null \
  | openssl x509 -noout -issuer -dates -ext subjectAltName
```
Record output and the risk acceptance in `docs/GO_LIVE_HANDOFF.md`. Label it free-tier beta.

## 6. What was actually done in this session

- Six parallel research lanes executed; all were read-only. Findings and official sources are in
  this file; no provider console, credential, payment method or deploy was touched.
- Corrected stale claims from earlier passes using live evidence: `git ls-remote origin main` →
  `ba659a9`, and `git show origin/main:.github/workflows/ci.yml | grep worker-liveness` → line 181.
  The liveness job is **on main**; the real K-46 gap is 0 scheduled runs, a workflow-level check
  that manual dispatch can mask, and no egress proof. Docs now say so.
- Corrected the CI count claim: HEAD has **307** backend examples; the full working tree has
  **342**. The difference is committed-tree content, not a workflow defect.
- Staged the two required spec files index-only: `spec/integration/body_key_aliases_spec.rb`,
  `spec/unit/customer_spec.rb` (`git diff --cached --check` exit 0). Undo:
  `git restore --staged <paths>`. Nothing was committed or pushed.
- Verified no protected path is modified in the working tree; `git diff --name-only` contains no
  `crypto.rb`, `web/app.rb`, `compose.yaml`, `Dockerfile`, `config.ru`, `config/puma.rb`,
  `.github/workflows/` or key/certificate file.

## 7. Official sources (fetched 2026-11-29)
- TLS/domain: https://render.com/docs/free , https://render.com/docs/tls , https://render.com/docs/custom-domains , https://render.com/docs/configure-other-dns , https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/ , https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/ , https://www.duckdns.org/faqs.jsp , https://caddyserver.com/docs/automatic-https , https://letsencrypt.org/docs/rate-limits/ , https://www.eu.org/
- Datastore: https://upstash.com/docs/redis/howto/ipallowlist , https://upstash.com/pricing/redis , https://aiven.io/docs/products/valkey/concepts/valkey-free-tier , https://aiven.io/docs/platform/howto/restrict-access , https://aiven.io/docs/products/valkey/howto/configure-acl-permissions , https://render.com/docs/key-value , https://redis.io/docs/latest/operate/rc/security/cidr-whitelist/
- Scheduler: https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule , https://docs.github.com/en/billing/concepts/product-billing/github-actions , https://upstash.com/pricing/qstash , https://cron-job.org/en/faq/ , https://developers.cloudflare.com/workers/configuration/cron-triggers/ , https://www.oracle.com/cloud/free/

**Unverified, stated honestly:** Aiven IP filtering on the Free plan must be confirmed in the
console; DuckDNS certificate issuance for a specific name was not confirmed (CT service returned
502); `eu.org` delegation rules were not confirmed; Upstash Free ACL availability conflicts across
its docs; the GitHub-runner iptables egress recipe is designed but untested; no live provider
console was accessed and no host evidence was recorded in this session.
