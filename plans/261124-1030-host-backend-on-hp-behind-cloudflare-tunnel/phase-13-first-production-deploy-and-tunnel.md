---
phase: 13
title: "Phase 13: First production deploy and tunnel"
status: in-progress
priority: P1
effort: 1d
dependencies: [3, 12]
repo: backend (runbook PR); HP runtime
branch: docs/production-hosting-runbook
pr_title: "docs(deploy): record the production tunnel and sign-in setup"
---

# Phase 13: First production deploy and tunnel

## Overview

Provision the production secrets from the reviewed `v0.3.0` tag (F4), deploy `v0.3.0` on HP, install and start the systemd units (F16), enable the tunnel via `tunnel-on.sh`, publish `feed-api.ariadnev.com`, wire the production GitHub OAuth App, prove reachability, non-localhost callback, production credentials and the persistent kill switch (F13), and record measured `MemAvailable` (F23). From this phase on, the production stack stays running and no command ever removes production volumes or containers (F5). The phase ends with the milestone "public URL live" and a backend docs PR completing the runbook.

## Context

- Read: `plan.md` (all of it, especially Safety rules and Owner-only steps), `reports/{runtime-spike,security-review,release-0.3.0}.md`, the backend runbook (`docs/runbooks/hosting-on-hp.md`) and `deploy/hp/` at `v0.3.0`.
- Entry conditions:
  - `v0.3.0` tagged on `main` (phase 12);
  - phase 3 hardening and owner steps complete (`O-8a..c`, `O-9`, `O-10`, `O-11`, `O-16`);
  - **Q1** (hostname), **Q2** (vault sync), **Q3** (docker group), **Q5** (first tag), **Q11** (synced vault on Internet-facing HP) and **Q17** (zone-wide min TLS 1.2) answered **before O-2** (F4). If Q1 chose another hostname, update it via a backend `bugfix/*` PR and patch tag before this phase.
- Production refs do not exist yet. They are created in step 2 (`O-2`) from `~/srv/ariadnev-feed/source` checked out detached at `v0.3.0` (F4).
- Memory rule (F23): no AppHost run or unrelated build runs during this phase.

## Skills

`ak-deploy`, `ak-devops`, `ak-security`, `ak-vault`, `ak-docs`, `ak-test`.

## Implementation steps

Steps marked **OWNER-ONLY** are escalated by the lead as one file each with the exact text from `plan.md`. Everything else runs in a visible pane started by HP-BE-Orchestrator (or the lead), with no worker running in parallel.

1. **Source clone (agent):** `git clone https://github.com/bavanchun/ariadnev-feed-backend.git ~/srv/ariadnev-feed/source` using the existing read credentials. Set `~/srv/ariadnev-feed` and `~/srv/ariadnev-feed/{backups,state,releases}` to mode 0700. Check that `git -C ~/srv/ariadnev-feed/source tag --list v0.3.0` prints the tag, then `git -C ~/srv/ariadnev-feed/source switch --detach v0.3.0` so provisioning and the first deploy run the reviewed scripts of the tag itself.
2. **OWNER-ONLY O-2 (F4):** run `bash ~/srv/ariadnev-feed/source/deploy/hp/provision-secrets.sh --prefix ARIADNEV_PROD_ --environment production` from `source` detached at `v0.3.0`. Prints ref names only.
3. **OWNER-ONLY O-7a, O-7b, O-7c:** create the production GitHub OAuth App with callback `https://feed-api.ariadnev.com/v1/connect/github/callback` (`O-7a`), then store `ARIADNEV_PROD_GITHUB_CLIENT_ID` (`O-7b`) and `ARIADNEV_PROD_GITHUB_CLIENT_SECRET` (`O-7c`).
4. **OWNER-ONLY O-4a, O-4b:** create the tunnel `ariadnev-feed-hp` (`O-4a`) and store `ARIADNEV_PROD_CLOUDFLARE_TUNNEL_TOKEN` (`O-4b`). Do not add the route yet.
5. **Deploy privately (agent, attended):** `bash ~/srv/ariadnev-feed/source/deploy/hp/deploy-release.sh v0.3.0 --check`, then without `--check`. **OWNER-ONLY O-3** whenever `ak` files exec-grant requests (exit 8, answer as chosen in Q13). Expected: images built, initial deploy (no existing `pg-data`), migrations applied (6 of 6), `current` switched, `install-units.sh` links and starts `ariadnev-feed.service` (F16), all private services healthy (`state/public-enabled` does not exist yet so `cloudflared` stays off).
6. **Enable public tunnel and check units (agent, F13, F16):** run `bash ~/srv/ariadnev-feed/current/deploy/hp/tunnel-on.sh` (**OWNER-ONLY O-3** if `ak` asks for `ARIADNEV_PROD_CLOUDFLARE_TUNNEL_TOKEN`). Confirm `state/public-enabled` exists, `systemctl --user is-enabled ariadnev-feed.service ariadnev-feed-tunnel.service ariadnev-feed-backup.timer ariadnev-feed-restore-check.timer ariadnev-host-audit.timer`, `systemctl --user is-active ariadnev-feed.service ariadnev-feed-tunnel.service`, and the tunnel shows "Healthy" in the Cloudflare dashboard (with no route yet).
7. **OWNER-ONLY O-5, O-6a, O-6b (& O-6c if Q17 is "yes"):** add the published application route `feed-api.ariadnev.com` → `HTTP` `api:8080` (or `172.30.250.20:8080` if spike step 11 showed service names do not resolve for cloudflared) (`O-5`). Apply **O-6a** (per-hostname cache bypass) and **O-6b** (per-hostname HTTP-to-HTTPS redirect) for `feed-api.ariadnev.com` only. Apply **O-6c** (zone-wide minimum TLS 1.2) only if the owner answered Q17 "yes" (F18).
8. **Reachability and isolation checks (outcome 1):**
   - From the Mac (over the Internet, not Tailscale): `curl -sS -o /dev/null -w '%{http_code} %{remote_ip}\n' https://feed-api.ariadnev.com/v1/health` (200, Cloudflare address), `curl -sS -H 'Accept: application/prs.hal-forms+json' https://feed-api.ariadnev.com/v1` (HAL-FORMS root), `curl -sSI https://feed-api.ariadnev.com/v1/feed/items?limit=5` (200, `ETag`, `cf-cache-status: DYNAMIC` or `BYPASS`), `curl -sS https://feed-api.ariadnev.com/v1/.well-known/openid-configuration | jq -r .issuer` (`https://feed-api.ariadnev.com/v1/`).
   - Negative checks: `/v1/health/ready`, `/v1/reference` and `/v1/openapi/v1.json` answer 404. `dig +short feed-api.ariadnev.com` gives Cloudflare addresses only. `curl -m 5 http://feed-api.ariadnev.com:8080/` fails.
   - Rate limit: 130 requests to `/v1` in under a minute from the Mac; confirm `429` with `Retry-After` and `RateLimit` fields, then recovery. Record that limits must be re-measured once the BFF is live (F8).
   - Owner opens `https://feed-api.ariadnev.com/v1/health` on mobile data (Wi-Fi off) and confirms "Healthy".
   - Isolation check from HP (throwaway SDK container removed right after, never touching production volumes): `curl -m 3 http://192.168.1.1/` fails from `ariadnev-feed_edge` and `ariadnev-feed_egress` (F6).
9. **Sign-in (outcomes 2 and 3), OWNER-ONLY O-14 and O-3c (F3, F18):** owner runs `bash ~/srv/ariadnev-feed/current/deploy/hp/sign-in-check.sh` (a one-off check against a fresh code), answers **O-3c** (`Allow once` for `/usr/bin/curl`, ref `ARIADNEV_PROD_WEB_CLIENT_SECRET`, purpose `ariadnev-feed-sign-in-check`), approves on GitHub, and pastes the final address-bar URL at the hidden prompt. Prints token `200`, `/v1/me` `200` with `githubLogin`, and revocation `200`. (If the live BFF already handles `feed.ariadnev.com/auth/callback`, it consumes the code first and `/v1/connect/token` fails with `invalid_grant`; test sign-in through the BFF in that case.)
10. **Operations and capacity evidence (agent, F23):** run `systemctl --user start ariadnev-feed-backup.service`, `ariadnev-feed-restore-check.service`, and `ariadnev-host-audit.service`, confirming `Result=success` and `ls -l ~/srv/ariadnev-feed/backups` (mode 0600, user-owned). Verify an ingestion trace in Grafana Tempo (`ssh -L 13000:127.0.0.1:13000` over Tailscale). Record `docker stats --no-stream` (memory per service vs limit) and `free -h` (**measured `MemAvailable`**), so the lead updates `PROTOCOL-HP.txt` worker headroom rules (F23).
11. **Kill switch drill with redeploy (agent, F13):**
    - Run `bash ~/srv/ariadnev-feed/current/deploy/hp/tunnel-off.sh`. Confirm the public health check fails (Cloudflare error 1033) within a minute.
    - Run `bash ~/srv/ariadnev-feed/current/deploy/hp/deploy-release.sh v0.3.0` while `state/public-enabled` is absent, and confirm the public health check **still fails** (the kill switch survives a redeploy).
    - Run `bash ~/srv/ariadnev-feed/current/deploy/hp/tunnel-on.sh` and confirm `https://feed-api.ariadnev.com/v1/health` returns `200` again.
12. **Runbook (worker, docs PR):** on branch `docs/production-hosting-runbook`, complete sections "Public hostname and tunnel" (O-4a..b, O-5, O-6a..c, token rotation, kill switch `tunnel-on.sh` / `tunnel-off.sh`), "Production sign-in" (O-7a..c, O-3c, callback URL, secret rotation, `sign-in-check.sh`), "Capacity" (measured service memory and `MemAvailable`), and link the tested rotation evidence from phase 8. Fill in any command that differed in practice. Vietnamese copy.
13. **Milestone (lead):** `RUN-HP/escalations/e-milestone-hp-public-live.md` with steps 5–11, and `RUN-HP/status/lead-hp.md` updated.
14. **Frontend hand-over note (lead to Vchun-Lead):** the BFF needs the API origin `https://feed-api.ariadnev.com`, the same `ariadnev-feed-web` client secret as `ARIADNEV_PROD_WEB_CLIENT_SECRET` (Workers secret set by owner on Mac), confirmation of phase 6a (`api:sync`), and a note to re-measure API rate limits once the BFF is live (F8).

## Files owned

Backend `docs/runbooks/hosting-on-hp.md` (the sections above plus any field corrections) and `docs/vi/runbooks/hosting-on-hp.md`. On HP: `~/srv/ariadnev-feed/**` and the user units (runtime state, not repo files).

## Roles and hand-off

Agents never run OWNER-ONLY steps, never print values, never edit `~/srv/ariadnev-feed/releases/` by hand, and never run `down -v` or volume/system prune on production (F5). HP-BE-Git opens the docs PR into backend `develop`. End with the status block, the evidence, the changed files and the PR body draft. The stack and units stay running from this phase on.

## Validation

```bash
systemctl --user is-active ariadnev-feed.service ariadnev-feed-tunnel.service
systemctl --user list-timers 'ariadnev-*' --no-pager
docker compose -p ariadnev-feed ps --format '{{.Service}} {{.Health}}'
cat ~/srv/ariadnev-feed/state/deployed-tag        # v0.3.0
test -f ~/srv/ariadnev-feed/state/public-enabled
ss -ltnH | awk '{print $4}' | sort -u             # only 127.0.0.1:13000 is new
# from the Mac: the curl checks of step 8
cd backend && bash .policy/check-docs-parity.sh . && lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| GitHub rejects the callback because of a hostname mismatch | One hostname constant in compose and in O-7a; discovery `issuer` checked in step 8 before O-14 |
| `cloudflared` logs connection warnings before the route exists | `tunnel-on.sh` starts `cloudflared`, then O-5 adds the route right away |
| Memory pressure with workers and the running stack | Step 10 records `MemAvailable`; no AppHost or concurrent build runs during deploy (F23) |

## Rollback

Never run `docker compose down -v` or remove production volumes (F5). Public exposure: `bash ~/srv/ariadnev-feed/current/deploy/hp/tunnel-off.sh` (immediate and persistent across deploys), then the owner deletes the route in the dashboard. Whole stack stop (volumes kept): `systemctl --user disable --now ariadnev-feed-tunnel.service ariadnev-feed.service`. Bad release: `rollback.sh`.
