# Plan writer report: host the backend on HP behind a Cloudflare Tunnel

Date: 2026-11-24 (Asia/Saigon). From hp-plan-public-host / hp-fix-public-host-plan to vchun-lead-hp.

## Outcome

The plan is revised after the red-team review (`reports/red-team-review.md`, F1–F26) and the lead's fix order (`answers/lead-hp-fix-public-host-plan.md`). It now has fourteen execution phases (plus phase 6a in `frontend`): phases 3 and 7 were split into worker-sized PRs (F17), host hardening moved up to phase 3 so it finishes before the rehearsal stack in phase 8, and production secret provisioning moved to phase 13 from the reviewed `v0.3.0` tag (F4). Every scope bullet of `pm-order-hp-public-host.md` and each of the seven hosting gaps in the HP smoke milestone maps to a phase in [plan.md](../plan.md#coverage-of-the-order-and-the-smoke-gaps). Nothing outside the plan directory was changed: no repo file, no install, no container, no vault entry.

Four findings from the machine and the docs shape the design (plus the red-team updates):

1. **Hostname.** Cloudflare's free Universal SSL covers only one subdomain level, so `api.feed.ariadnev.com` would get no certificate without a paid add-on. The plan uses `feed-api.ariadnev.com` (Q1).
2. **Boot cannot read the vault.** `ak secrets run` starts only real binaries (no shells), needs exec grants pinned to the program and project slot, and refuses a caller it cannot identify. Boot never reads the vault: attended deploys read it (`ak secrets run --project ~/srv/ariadnev-feed --purpose … -- /usr/bin/docker compose … up`), and boot starts the existing containers. Phase 1 proves this in the exact `read_only`, non-root container shape before any code is written (F2, F3, Q6).
3. **Firewall and subnets.** `ufw` is already enabled on HP with default `DROP` on INPUT and allows container DNS to `172.17.0.1:53` only from `172.16.0.0/12` and `192.168.0.0/16` (not `10.0.0.0/8`), while `DOCKER-USER` returns any private source (allowing container egress to the LAN and probably the tailnet). Every stack network now uses fixed subnets in `172.30.224.0/19`, `Hosting:TrustedProxyNetworks` trusts only cloudflared's `/32`, and `O-8b` blocks container-to-LAN/tailnet forwarding (F1, F6, F7, F19).
4. **The machine itself.** Root disk is LUKS-encrypted (console passphrase on reboot, Q8). Arch has no `unattended-upgrades` (Q4). `docker` group is root-equivalent and agents run as the same user (Q3). The keyring is passwordless behind LUKS/mode 0600, and `ak sync` is on with 428 items (F14, Q2, Q11). `v0.2.0` cannot run behind the tunnel; the first deployable tag is `v0.3.0` (Q5).

## What the plan covers

| Phase | Repo | Delivers |
|---|---|---|
| 1 Runtime spike | none | Subnets DNS/egress, 23 env-secrets in hardened chiseled `aspnet`/`cloudflared` containers, `ak` multi-ref/project-slot/cool-down, unattended refusal, no-`-f` `compose start` + `docker kill` restart, profiles, Postgres local auth + dump ownership, RabbitMQ/Valkey secret files, `otel-lgtm` retention/RAM, current LAN/tailnet reach, `cloudflared` DNS/token file, vault sync scope |
| 2 Decision records | workspace | ADR 0032 (`0031` taken by ws#33), amendments to ADRs 0008, 0013 and 0027 (explicit on cert rotation), Stage 9, architecture overview, DEP-04 table, all residual risks (F6, F14, F22, F24), EN+VI |
| 3 Host hardening and threat model | none (report), owner sudo | Read-only firewall state (`O-8a`), container egress deny rules (`O-8b`), LocalSend choice (`O-8c`), `sshd` check (`O-9`), router (`O-10`), `arch-audit` (`O-11`), 2FA one-line check (`O-16`), scratch-network egress test, threat model with synced vault + attacker reach |
| 4 Proxy and hosting configuration | backend | `Hosting:TrustedProxyNetworks` (`/32`), `GrpcListenAddress`, `--health-probe` (`localhost` URL), host filtering tests, Production tests, README EN+VI |
| 5 Secrets and certificates | backend | `SecretsDirectory` key-per-file source (added last), `SigningCertificates`/`EncryptionCertificates`/`DataProtectionCertificates` lists (current + optional previous), encrypted DP key ring (`ProtectKeysWithCertificate` / `UnprotectKeysWithAnyCertificate`), startup guard, rollover order in README EN+VI |
| 6 Rate limits and challenge headers | backend | Keyed rate limits (Q14: navigation IP, OAuth client/subject, REST subject/IP, IPv6 `/64`), API-07 `RateLimit` + `Retry-After` on `429` (`application/problem+json`), `Cache-Control: no-store` on `401`/`403` (no `Vary` change), additive OpenAPI change |
| 6a Frontend `api:sync` | frontend (Vchun-Lead) | Frontend `api:sync` PR right after phase 6 merges so the workspace conformance gate stays green (F11) |
| 7 Container images | backend | Multi-stage `Dockerfile` (`api`, `ingestion` targets) pinned by digest, chiseled non-root runtime, build peak memory recorded, CI `images` job (C1, O-15) |
| 8 Compose stack rehearsal | backend | `deploy/hp/compose.yaml` + `projects/{production,rehearsal}.yaml` (`172.30.250-253` / `240-243`, `/32` proxy, `stop_grace_period`, `shm_size`, `oom_score_adj`, `DOTNET_gcServer=0`), `secret-refs.txt`, `lib.sh` production-teardown guard, `provision-secrets.sh` with `--rotate` and `--project`, `compose-up.sh` reading `state/public-enabled`, `rehearsal-teardown.sh`, `run.sh --static/--host`, live rehearsal + live password/cert rotation rehearsal, runbook start; milestone "stack running privately" |
| 9 Backups and restore | backend | `backup.sh` (starts stopped `postgres` if needed, fails if `pg-data` orphaned, 0600 user-owned dump, retention), `verify-restore.sh`, `restore.sh` (no unrequested `CREATE EXTENSION vector`), backup/restore-check units, `--static` + `--host` tests, runbook EN+VI |
| 10 Release scripts and units | backend | `deploy-release.sh` (main tags, pre-deploy dump gate, `state/migration-applied`, BuildKit cache prune, `preflight.sh` with build peak & notebook checks), `rollback.sh` (image rebuild if pruned, explicit migration paths), `tunnel-on.sh`/`tunnel-off.sh` (`state/public-enabled`), `install-units.sh` (starts units, respects `state/public-enabled`), stack + tunnel units (no `-f`), `--static` + `--host` tests (rehearsal project only; deletes rehearsal refs), CI `deploy-scripts` job (C2, O-15), runbook EN+VI |
| 11 Sign-in check and host audit | backend | `sign-in-check.sh` (fixed `--project`/`--purpose`, O-3c curl grant, BFF race failure message), `host-audit.sh` + `ariadnev-host-audit.{service,timer}` (`checkupdates`, `arch-audit`, 60-day cert expiry alarm, notebook sleep checks), `--static` + `--host` tests, runbook EN+VI |
| 12 Release v0.3.0 | backend | Release gate (tests, `--static` + `--host`, images, AppHost + k6 with no concurrent build, workspace conformance check), `release/0.3.0` → `main` after O-12, tag `v0.3.0`, back-merge |
| 13 First production deploy and tunnel | backend docs, HP runtime | Clone at `v0.3.0`, **production secrets (`O-2`) created only here**, `O-7a..c`, `O-4a..b`, private deploy, `tunnel-on.sh`, `O-5`/`O-6a..c`, external + isolation checks, `O-14`/`O-3c` sign-in, backup/audit evidence, `MemAvailable` recorded, kill-switch-across-redeploy drill, runbook PR EN+VI, frontend hand-over; milestone "public URL live" |
| 14 Reboot test and handover | workspace | Real reboot with no vault use and no desktop dependency; roadmap status; reports committed; milestone "reboot test passed" |

Sizing: about 1.6 GiB expected and 3.3 GiB at the limits (`otel-lgtm` 1 GiB, `api` 512 MiB, `postgres` 512 MiB, `rabbitmq` 512 MiB, `ingestion` 384 MiB, `valkey` 128 MiB, `cloudflared` 128 MiB). Retention is 7 days for logs and metrics and 3 days for traces, and Docker logs are capped at 3 × 10 MB per service. One worker at a time, no AppHost or concurrent build during a release gate or deploy (F23), and phases 1 and 4–11 stop only their own non-production containers (never `ariadnev-feed`, F5).

## Owner-only steps

Each owner-only step is escalated as one file containing **exactly one command or click path** (values never pasted). Full commands are in [plan.md, Owner-only steps](../plan.md#owner-only-steps), listed in execution order:

| Id | Phase | Step |
|---|---|---|
| O-1 | 1 | Answer the spike's throwaway `ak secrets approve` requests (`ARIADNEV_SPIKE_PROBE*`, `/usr/bin/docker`, `ariadnev-feed-spike`, **Allow once**) |
| O-15 | 2 (deadline: before phase 7) | Agree to the CORE-16 backend `ci.yml` changes C1 and C2 |
| O-8a | 3 | Read-only firewall state (`sudo ufw status verbose` and `iptables` rules on INPUT, FORWARD, DOCKER-USER, ufw-user-forward) |
| O-8b | 3 | Add `ufw route deny` rules stopping stack containers (`172.30.224.0/19`) from opening connections to LAN, `10.0.0.0/8`, tailnet and link-local |
| O-8c | 3 (if Q12 = close) | Delete LocalSend `53317/tcp` and `53317/udp` ufw rules |
| O-9 | 3 | Check `sshd -T` authentication settings (read-only; drop-in command escalated only if needed) |
| O-10 | 3 | Router: confirm no port forwarding to HP and UPnP is off |
| O-11 | 3 | Install `arch-audit` (`sudo pacman -S --needed arch-audit`) and keep weekly `sudo pacman -Syu` cadence |
| O-16 | 3 | One-line confirmation: 2FA is enabled on GitHub and Cloudflare |
| O-3 | 8, 10, 13 and every deploy | Answer `ak secrets approve` for `/usr/bin/docker` (`ariadnev-feed-rehearsal` / `ariadnev-feed-deploy`) with the Q13 choice (**Allow for a while** recommended) |
| O-12 | 12 | Agree to merge `release/0.3.0` into `main` (CORE-05; and press Merge unless pre-granted per GIT-04) |
| O-2 | 13 | Run `provision-secrets.sh --prefix ARIADNEV_PROD_ --environment production` from `source` detached at `v0.3.0` (only after reviewed PRs merged and Q2/Q3/Q11 answered) |
| O-7a | 13 | Create production GitHub OAuth App (`https://feed-api.ariadnev.com/v1/connect/github/callback`) |
| O-7b | 13 | Store `ARIADNEV_PROD_GITHUB_CLIENT_ID` with `ak secrets set` |
| O-7c | 13 | Store `ARIADNEV_PROD_GITHUB_CLIENT_SECRET` with `ak secrets set` |
| O-4a | 13 | Create Cloudflare Tunnel `ariadnev-feed-hp` and copy its Docker token |
| O-4b | 13 | Store `ARIADNEV_PROD_CLOUDFLARE_TUNNEL_TOKEN` with `ak secrets set` |
| O-5 | 13 | Add published application route `feed-api.ariadnev.com` → `api:8080` (or `172.30.250.20:8080` per spike step 11) |
| O-6a | 13 | Cloudflare Cache Rule scoped to `feed-api.ariadnev.com` only: Bypass cache |
| O-6b | 13 | Cloudflare Redirect Rule scoped to `feed-api.ariadnev.com` only: Redirect HTTP to HTTPS |
| O-6c | 13 (if Q17 = yes) | Zone-wide minimum TLS 1.2 on `ariadnev.com` |
| O-3c | 13 | Approve exec grant for `/usr/bin/curl` (`ARIADNEV_PROD_WEB_CLIENT_SECRET`, purpose `ariadnev-feed-sign-in-check`, **Allow once**) |
| O-14 | 13 | Run `sign-in-check.sh` once against a fresh code with a real GitHub account |
| O-13 | 14 | Reboot test: `systemctl reboot` and enter the LUKS passphrase at the console |

## CORE-16 items (need owner agreement)

Both items are flagged as CORE-16 and require owner agreement (**O-15**, deadline before phase 7):

| Id | Phase | Change |
|---|---|---|
| C1 | 7 | Backend `.github/workflows/ci.yml`: new `images` job building both Dockerfile targets (no push, no secrets), verifying non-root user, `--health-probe` exit `2` on non-loopback URL, and absence of `*.pfx`/`*.p12`/`*.key`/`*.env`; added to `required.needs` |
| C2 | 10 | Backend `.github/workflows/ci.yml`: new `deploy-scripts` job installing `shellcheck` `0.11.0` by sha256, linting `deploy/hp/**/*.sh` and running **`bash deploy/hp/tests/run.sh --static`** only (no `ak`, no containers, no network; `--host` runs on HP and goes in the PR body); added to `required.needs` |

No ruleset change and no workspace workflow change. If either is refused, the phase runs the same checks locally and the gap is recorded.

## Open questions and recommendations

Merged from the original plan-writer questions (Q1–Q10) and the nine red-team owner questions (Q11–Q17 plus updates to Q2, Q9, Q10), plus the migration rule proposal (Q18). **None are answered by the agent; the lead escalates them.**

| # | Question | Source | Blocks phase | Recommendation |
|---|---|---|---|---|
| Q1 | Public hostname: `api.feed.ariadnev.com` needs paid Cloudflare Advanced Certificate Manager / Total TLS; `feed-api.ariadnev.com` is covered by free Universal SSL | Plan + RT #9 | **Blocks phase 2** | `feed-api.ariadnev.com` |
| Q2 | `ak sync` replicates encrypted refs across devices, while the order says production values live only in the HP `ak` vault | Plan + RT #2 | **Blocks phase 13** (before O-2) | Decide before O-2. Keep non-shared production refs HP-only if phase 1 step 12 finds a way; otherwise accept sync and record in ADR. The Mac needs `ARIADNEV_PROD_WEB_CLIENT_SECRET` for the BFF anyway |
| Q3 | Membership of `docker` is root-equivalent and agents run as the same user, so any agent process can inspect containers via `docker exec` | Plan + RT #9 | **Blocks phase 13** (before O-2) | Accept for the private milestone as a recorded residual risk; schedule a dedicated service user with rootless Docker before public launch |
| Q4 | "Automatic security updates": Arch has no `unattended-upgrades`, and unattended `pacman -Syu` is discouraged | Plan + RT #9 | No | Weekly owner-run `sudo pacman -Syu` plus the weekly `ariadnev-host-audit` timer (`checkupdates`, `arch-audit`); images updated by hand (DEP-05) |
| Q5 | Order says `v0.2.0` first, but `v0.2.0` cannot run behind the tunnel (no forwarded headers, loopback gRPC, no images) | Plan + RT #9 | **Blocks phase 12** | Deploy `v0.3.0` first (or `release/0.2.1` if a patch number is wanted, though these are features) |
| Q6 | Fallback if phase 1 shows attended `ak secrets run` cannot pass values into hardened containers | Plan | No (only if spike fails) | Stop and pick with owner: `ak secrets bundle` with a deploy-time passphrase, or `systemd-creds`, plus an ADR line |
| Q7 | Rate limiting at the Cloudflare edge in addition to the API | Plan | No | Not now; API rate limits are tested and free; add an edge rule later if abuse appears |
| Q8 | Unattended reboots (power cut, kernel update) pause at the LUKS console prompt | Plan + RT #9 | No | Accept and document; revisit TPM2 auto-unlock separately only if unattended availability outweighs physical disk risk |
| Q9 | Nightly backups live on the same disk as the database | Plan + RT #9 | No (before public launch) | Schedule an `age`-encrypted off-site copy to a dedicated R2 bucket (write-only expiring token) before public launch |
| Q10 | External uptime alerting beyond internal Grafana and failing user timers | Plan + RT #9 | No (before public launch) | Schedule a free external uptime check on `/v1/health` before public launch |
| Q11 | HP holds the owner's whole synced vault (428 items, passwordless keyring) while becoming an Internet-facing host — keep it that way? | RT #1 (F14) | **Blocks phase 2** (and phase 13) | Accept for the private phase, record in ADR 0032 and the threat model, and move hosting to a dedicated service user without the synced vault (Q3) before public launch |
| Q12 | Add `ufw` route deny rules blocking container egress to the home LAN and tailnet (`O-8b`), and close the open LocalSend `53317` port (`O-8c`)? | RT #3 (F6, F7) | **Blocks phase 3** | Yes to both; the lead verifies `O-8a` first and escalates the exact single command |
| Q13 | How to answer the `ak secrets approve` exec-grant prompts during deploys (`O-3`) | RT #4 (F3) | **Blocks phase 8** | **Allow for a while** (24 h expiry, keeps the owner in the loop per release without standing access; **Allow until revoked** gives permanent access) |
| Q14 | Rate-limit keying once the Workers BFF is live | RT #5 (F8) | **Blocks phase 6** | Browser navigations by IP; `/v1/connect/token`, `/revoke`, `/userinfo` by authenticated `client_id` (plus IP limit for unauthenticated attempts, and token subject for `userinfo`); REST by token subject or IP; IPv6 by `/64` |
| Q15 | Add a policy-bundle guard rule (`policy/hooks/agent-guard.sh`) asking before any `docker` command that removes containers or volumes (GIT-06) | RT #6 (F5) | No (separate workspace PR after phase 2) | Yes, via a separate workspace PR following GIT-06 after phase 2 |
| Q16 | Certificate lifetime and rotation design (730 days, current + previous entries, decrypt-only previous Data Protection certs, 60-day alarm, tested rollover) | RT #7 (F9) | **Blocks phase 5** | 730 days with the rollover design and expiry alarm implemented in this plan (ADR 0027 already requires rotation before production traffic) |
| Q17 | Set zone-wide Minimum TLS 1.2 on `ariadnev.com` (`O-6c`, affects every hostname on the zone) | RT #8 (F18) | **Blocks phase 13** | Agree if nothing on `ariadnev.com` needs TLS <1.2; otherwise leave zone setting alone and rely on per-hostname rules in `O-6a`/`O-6b` |
| Q18 | Propose the expand-then-contract (backward-compatible migrations) expectation as a new `DATA` rule | RT F10 | No | Document in the phase 10 runbook now and adopt as a `DATA` rule if agreed |

Also for the lead:
- ADR number `0032` confirmed by PM (`0031` taken by ws#33; do not backfill `0029`).
- Notify Vchun-Lead before phase 6 starts so phase 6a (`api:sync`) runs immediately after phase 6 merges (F11).
- Remind Vchun-Lead in phase 13 about the API origin, `ARIADNEV_PROD_WEB_CLIENT_SECRET`, and re-measuring rate limits once the BFF is live (F8).

## Unresolved questions

Blocking deadlines (escalated by the lead; agent does not answer):
- **Before phase 2:** Q1 (hostname), Q11 (whole synced vault on HP).
- **Before phase 3:** Q12 (`O-8b` egress deny rules and `O-8c` LocalSend port).
- **Before phase 5:** Q16 (certificate lifetime and rotation).
- **Before phase 6:** Q14 (rate-limit keying).
- **Before phase 7:** O-15 (owner agreement to CORE-16 items C1 and C2).
- **Before phase 8:** Q13 (`ak` approval prompt answer choice).
- **Before phase 12:** Q5 (`v0.3.0` first tag).
- **Before phase 13 (before O-2):** Q2 (vault sync for production refs), Q3 (`docker` group / future service user), Q17 (zone-wide minimum TLS 1.2).
- **Non-blocking / post-private-milestone:** Q4, Q6 (only if spike fails), Q7, Q8, Q9 (schedule before launch), Q10 (schedule before launch), Q15 (separate GIT-06 workspace PR), Q18.

## Review fixes

- **F1:** fixed in [plan.md](../plan.md#facts-found-on-hp-that-shape-this-plan-2026-11-24-read-only-checks) (`ufw` state + `172.30.224.0/19` subnets), [phase-08](../phase-08-compose-stack-rehearsal.md#implementation-steps) step 5 (`curl` DNS/egress check on `_edge`), and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) step 1.
- **F2:** fixed in [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 1 (`read_only` fallback contract), [phase-03](../phase-03-host-hardening-and-threat-model.md#requirements) requirement 5, and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) step 2 (23 env secrets incl. 5 KB in hardened chiseled `aspnet` & `cloudflared`).
- **F3:** fixed in [plan.md](../plan.md#owner-only-steps) (`O-3`, `O-3c`, re-approval triggers), [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 6 (fixed `--project`/`--purpose`), [phase-11](../phase-11-sign-in-check-and-host-audit.md#requirements) requirement 1, and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) step 3.
- **F4:** fixed in [plan.md](../plan.md#decisions-taken-in-this-plan-owner-or-lead-may-overrule) & [Open questions](../plan.md#open-questions), [phase-08](../phase-08-compose-stack-rehearsal.md#implementation-steps) step 3, [phase-10](../phase-10-release-scripts-and-units.md#implementation-steps) step 4 (rehearsal refs only until deleted), and [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) step 2 (`O-2` at `v0.3.0` tag after Q2/Q3/Q11).
- **F5:** fixed in [plan.md](../plan.md#safety-rules-for-production-on-hp-f5), [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirements 4 & 7 (`lib.sh`, `rehearsal-teardown.sh`), [phase-10](../phase-10-release-scripts-and-units.md#implementation-steps) steps 3–4, [phase-13](../phase-13-first-production-deploy-and-tunnel.md#rollback), [phase-14](../phase-14-reboot-test-and-handover.md#risks), and Q15 here.
- **F6:** fixed in [plan.md](../plan.md#owner-only-steps) (`O-8b`), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1 (residual risk), [phase-03](../phase-03-host-hardening-and-threat-model.md#requirements) requirements 1–2 & 5, [phase-08](../phase-08-compose-stack-rehearsal.md#implementation-steps) step 5, [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) step 8, and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) step 10.
- **F7:** fixed in [plan.md](../plan.md#facts-found-on-hp-that-shape-this-plan-2026-11-24-read-only-checks) & [Owner-only steps](../plan.md#owner-only-steps) (`O-8a` read-only first, `O-8c` LocalSend), [phase-03](../phase-03-host-hardening-and-threat-model.md#requirements) requirements 1 & 3 (moved before phase 8; `tailscale status` & ACL note), and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) step 10 + `O-8a`.
- **F8:** fixed in [plan.md](../plan.md#decisions-taken-in-this-plan-owner-or-lead-may-overrule), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1, [phase-06](../phase-06-rate-limits-and-challenge-headers.md#requirements) requirement 1, [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) steps 8 & 14 (re-measure when BFF is live), and Q14 here.
- **F9:** fixed in [plan.md](../plan.md#decisions-taken-in-this-plan-owner-or-lead-may-overrule), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 2 (ADR 0027 amended explicitly), [phase-05](../phase-05-secrets-and-certificates.md#requirements) requirements 2–4 & 6, [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 5 & step 6 (live rotation + rollover rehearsal), and [phase-11](../phase-11-sign-in-check-and-host-audit.md#requirements) requirement 2 (60-day expiry alarm).
- **F10:** fixed in [phase-09](../phase-09-backups-and-restore.md#requirements) requirement 1 (`pg-data` backup & stopped-postgres handling), [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirements 1.4–1.8, 2 & 8 (verified-dump gate, `state/migration-applied`, first-deploy failure, explicit rollback paths, expand-then-contract in runbook), and Q18 here.
- **F11:** fixed in [plan.md](../plan.md#phases) (phase 6a row & dependencies of 12 and 14), [phase-06](../phase-06-rate-limits-and-challenge-headers.md#implementation-steps) step 4, [phase-12](../phase-12-release-v0-3-0.md#context), and [phase-14](../phase-14-reboot-test-and-handover.md#context).
- **F12:** fixed in [plan.md](../plan.md#core-16-items-need-owner-agreement-o-15) (C2 uses `--static`), [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 9, [phase-09](../phase-09-backups-and-restore.md#requirements) requirement 6, [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirements 6–7 (stub-HOME `systemd-analyze`, `--static` vs `--host`), and [phase-11](../phase-11-sign-in-check-and-host-audit.md#requirements) requirement 3.
- **F13:** fixed in [plan.md](../plan.md#target-runtime) & [Acceptance criteria](../plan.md#acceptance-criteria), [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 6 (`compose-up.sh` reads `state/public-enabled`), [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirements 1.7, 2, 3, 4 & 5 (`tunnel-on.sh`, `tunnel-off.sh`, `install-units.sh`, `ConditionPathExists`), and [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) step 11 (kill switch + redeploy drill).
- **F14:** fixed in [plan.md](../plan.md#facts-found-on-hp-that-shape-this-plan-2026-11-24-read-only-checks), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1 (residual risk), [phase-03](../phase-03-host-hardening-and-threat-model.md#requirements) requirement 5 (assets & attacker reach), and Q11 here.
- **F15:** fixed in [phase-04](../phase-04-proxy-and-hosting-configuration.md#requirements) requirement 3 and [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 1 (`http://localhost:8081/v1/health/ready`).
- **F16:** fixed in [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirements 4–5 (`install-units.sh` starts units; no `-f` on unit `start` unless fallback), [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) step 5, and settled by [phase-01](../phase-01-runtime-spike-on-hp.md#steps) steps 5–6.
- **F17:** fixed in [plan.md](../plan.md#phases), [Execution order](../plan.md#execution-order-for-hp-be-orchestrator), and phases 3–14 ([phase-04](../phase-04-proxy-and-hosting-configuration.md), [phase-05](../phase-05-secrets-and-certificates.md), [phase-06](../phase-06-rate-limits-and-challenge-headers.md) from old phase 3; [phase-10](../phase-10-release-scripts-and-units.md), [phase-11](../phase-11-sign-in-check-and-host-audit.md) from old phase 7; stale files removed).
- **F18:** fixed in [plan.md](../plan.md#owner-only-steps) (`O-1`, `O-4a`/`O-4b`, `O-6a`/`O-6b` per-hostname, `O-6c` gated by Q17, `O-7a`–`O-7c`, `O-14` one-off check, `O-15` deadline before phase 7, `O-16` ordered in phase 3), [phase-11](../phase-11-sign-in-check-and-host-audit.md#requirements) requirement 1 (`invalid_grant` / live BFF explanation), and [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) steps 3, 4, 7 & 9.
- **F19:** fixed in [plan.md](../plan.md#decisions-taken-in-this-plan-owner-or-lead-may-overrule), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1, [phase-04](../phase-04-proxy-and-hosting-configuration.md#context), and [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 2 (`172.30.250.10/32` and `172.30.240.10/32`).
- **F20:** fixed in [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 1 (`stop_grace_period`, `shm_size`, `oom_score_adj`, `DOTNET_gcServer=0`).
- **F21:** fixed in [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirement 1.9 (`docker builder prune --filter until=168h -f`).
- **F22:** fixed in [plan.md](../plan.md#facts-found-on-hp-that-shape-this-plan-2026-11-24-read-only-checks), [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1 (Wi-Fi/battery residual risk), [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirement 1.2 (`preflight.sh`), and [phase-11](../phase-11-sign-in-check-and-host-audit.md#requirements) requirement 2 (`host-audit.sh`).
- **F23:** fixed in [plan.md](../plan.md#safety-rules-for-production-on-hp-f5), [phase-07](../phase-07-container-images.md#implementation-steps) step 3, [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirement 1.2 (`preflight.sh` threshold from build peak), [phase-12](../phase-12-release-v0-3-0.md#context), and [phase-13](../phase-13-first-production-deploy-and-tunnel.md#implementation-steps) step 10 (record `MemAvailable`).
- **F24:** fixed in [phase-02](../phase-02-hosting-decision-records.md#requirements) requirement 1 (residual risks for 15-minute access-token window and manual Cloudflare setup vs ADR 0016).
- **F25:** fixed in [phase-10](../phase-10-release-scripts-and-units.md#requirements) requirement 2 (`rollback.sh` rebuilds missing images from `releases/<tag>`).
- **F26:** fixed in [phase-08](../phase-08-compose-stack-rehearsal.md#requirements) requirement 1 & [phase-09](../phase-09-backups-and-restore.md#requirements) requirement 4 (removed `CREATE EXTENSION vector`), [phase-06](../phase-06-rate-limits-and-challenge-headers.md#requirements) requirement 4 (removed `Vary` change), and [phase-03](../phase-03-host-hardening-and-threat-model.md#requirements) requirement 1 (`O-16` kept as a one-line owner 2FA check in the security review phase, renumbered from old phase 8 to phase 3).

## Sources used for versions and behaviour

- Docker Hub tag API, read 2026-11-24: `hub.docker.com/v2/repositories/{pgvector/pgvector,library/rabbitmq,valkey/valkey,grafana/otel-lgtm,cloudflare/cloudflared,curlimages/curl}/tags/...`. The cloudflared and Valkey index digests were cross-checked with `docker buildx imagetools inspect` (read-only registry query).
- Microsoft Container Registry manifests (`Docker-Content-Digest` header with the OCI index `Accept`): `mcr.microsoft.com/v2/dotnet/aspnet/manifests/10.0.15-noble-chiseled-extra`, `.../sdk/manifests/10.0.404`. Tag list `mcr.microsoft.com/v2/dotnet/aspnet/tags/list`.
- .NET release metadata: `https://builds.dotnet.microsoft.com/dotnet/release-metadata/10.0/releases.json` (10.0.15, 2026-11-10, security release, SDK 10.0.404).
- cloudflared release: `https://api.github.com/repos/cloudflare/cloudflared/releases/latest` (2026.11.2, 2026-11-23); licence Apache-2.0 from the repository's `LICENSE`.
- shellcheck release: `https://api.github.com/repos/koalaman/shellcheck/releases/latest` (v0.11.0; asset sha256 published by GitHub).
- Cloudflare docs: [Universal SSL](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/) and [limitations](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/limitations/) (one subdomain level); [tunnel run parameters](https://developers.cloudflare.com/tunnel/reference/run-parameters/) (`TUNNEL_TOKEN`, `TUNNEL_TOKEN_FILE` from 2025.4.0); [tunnel tokens](https://developers.cloudflare.com/tunnel/reference/tunnel-tokens/); [Kubernetes guide](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/deployment-guides/kubernetes/) (`/ready` on the metrics port); [HTTP headers in Worker subrequests](https://developers.cloudflare.com/fundamentals/reference/http-headers/).
- Docker Compose specification, secrets: `https://raw.githubusercontent.com/docker/docs/main/content/reference/compose-file/secrets.md` (`environment` source, Compose only).
- ASP.NET Core 10 breaking change: [IPNetwork and KnownNetworks obsolete](https://learn.microsoft.com/en-us/aspnet/core/breaking-changes/10/ipnetwork-knownnetworks-obsolete?view=aspnetcore-10.0); field report [dotnet/aspnetcore#63627](https://github.com/dotnet/aspnetcore/issues/63627).
- Local, read-only: `ak secrets --help`, `run --help`, `grant --help`, `set --help`, `recovery --help` and `sync status --json` (ak 3.3.0-beta.3); `docker version`, `docker compose version`, `loginctl`, `ss`, `lsblk`, `/etc/sddm.conf.d/`, `/etc/mkinitcpio.conf.d/`, `/etc/docker/daemon.json`, `/etc/systemd/resolved.conf.d/`, `/etc/ufw/{ufw.conf,user.rules,user6.rules,after.rules}`, `/etc/default/ufw`.

Each worker re-checks the pins on the day with `ak-docs-seeker` before pinning (CORE-09).
