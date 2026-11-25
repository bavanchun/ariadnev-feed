# HP Hosting Verification Evidence

This report records the live rehearsal, production deployment, sign-in, and reboot verification evidence for hosting `ariadnev-feed-backend` on `vchun-hp` behind the `ariadnev-feed-hp` Cloudflare Tunnel. Only secret ref names, timestamps, HTTP statuses, and unit/container states are recorded.

## 1. Private Compose Stack Rehearsal (`2026-11-24`)

- **Project & images:** `ariadnev-feed-rehearsal` using `ariadnev-feed-api:dev-56f385c` and `ariadnev-feed-ingestion:dev-56f385c` (zero production resources touched).
- **Migrations & health:** `migrate` completed cleanly (`MIGRATE=OK`); all 6 private services (`postgres`, `rabbitmq`, `valkey`, `otel-lgtm`, `ingestion`, `api`) reported `healthy`.
- **Host ports:** `ss -ltn` confirmed only `127.0.0.1:13100` (rehearsal Grafana loopback) listening.
- **Network & hardening checks:**
  - From `_edge`: `http://api:8080/v1/health` (`Host: feed-api.ariadnev.com`) returned `200`; `http://api:8081/v1/health/ready` refused (`rc=7`); outbound `https://github.com` returned `HTTP/2 200`; tailnet `100.69.28.98:22` timed out (`rc=124`).
  - From `_data` (`internal: true`): `https://github.com` DNS blocked (`rc=6`); `http://otel-lgtm:3000/api/health` returned `200` (`database: ok`, `13.3.1`).
  - `api` hardening: `User=1654`, `CapDrop=[ALL]`, `SecurityOpt=[no-new-privileges:true]`.
- **Credential & certificate rollover:**
  - Live `POSTGRES_APP_PASSWORD` rotation + `compose-up.sh` redeploy kept all 6 services `healthy`.
  - `IDENTITY_SIGNING_PFX` rollover to `_PREVIOUS` + `compose-up.sh` redeploy served both keys (`key_count: 2`) on `GET /v1/.well-known/jwks`.
- **Cleanup:** `rehearsal-teardown.sh` left `0` rehearsal containers and `0` dev containers.

## 2. Production Deploy, Tunnel, Operations, and GitHub Sign-In (`2026-11-25`)

- **Deployed release progression:** `v0.3.0` (`2a6fe6f2`) -> `v0.3.1` (`c6fde24`, PR `#47`) -> `v0.3.2` (`e0ac233`, PR `#49`) -> `v0.3.3` (`866a674`, PR `#51`, `~/srv/ariadnev-feed/current -> releases/v0.3.3`, `previous-tag = v0.3.2`). Runbook completed in backend PR `#54` (`6dbd61a`); CI runner labels split in backend PR `#55` (`562cae3`).
- **Reachability, TLS, and isolation (`https://feed-api.ariadnev.com`):**
  - `GET /v1/health`: `200` via Cloudflare edge (`2606:4700:3032::6815:6eb`).
  - `GET /v1` (`Accept: application/prs.hal-forms+json`): HAL-FORMS root JSON.
  - `GET /v1/feed/items?limit=5`: `HTTP/2 200`, `etag`, `cf-cache-status: DYNAMIC`.
  - `GET /v1/.well-known/openid-configuration`: `.issuer = https://feed-api.ariadnev.com/v1/`.
  - Negative checks: `/v1/health/ready`, `/v1/reference`, and `/v1/openapi/v1.json` returned `404`; `http://feed-api.ariadnev.com/v1/health` returned `301` to HTTPS; `--tlsv1.0 --tls-max 1.1` rejected (`rc=35`) while `--tlsv1.2` returned `200`; `ss -ltnH` on HP exposed only `127.0.0.1:13000`.
  - Rate limits: `130` concurrent requests to `/v1` produced `40` x `200` and `90` x `429` (`application/problem+json`, `ratelimit-policy: "rest";q=120;w=60`, `retry-after: 26`), then recovered to `200`.
  - Container isolation (`ariadnev-feed_edge` and `ariadnev-feed_egress`, throwaway container removed): `192.168.1.1` (`rc=28`), `10.0.0.1` (`rc=28`), `100.69.28.98:22` (`rc=124`), and `169.254.169.254` (`rc=28`) blocked; `https://github.com/` returned `200`.
- **Operations, observability, and capacity:**
  - `ariadnev-feed-backup.service`, `ariadnev-feed-restore-check.service`, and `ariadnev-host-audit.service` all finished with `Result=success` (`ExecMainStatus=0`); backup dumps stored mode `0600` owned by `vchun-hp`; `host-audit.txt` reported `overall_status: ok` (3 `ARIADNEV_PROD_*` PFX certs with `729` days remaining).
  - Grafana (`13.3.1`, `database: ok`) and Tempo traces live on `127.0.0.1:13000`.
  - Live RSS across all 7 containers: `~1.19 GiB` (`1,219 MiB`) of `3.13 GiB` (`3,200 MiB`) configured limits, leaving `3.2 GiB` (`3,338,048 kB`) `MemAvailable`.
- **Persistent kill-switch drill on `v0.3.3`:**
  - `tunnel-off.sh` removed `state/public-enabled` and stopped `cloudflared` (`/v1/health` -> `502`).
  - `deploy-release.sh v0.3.3` with `state/public-enabled` absent succeeded cleanly while keeping `cloudflared` stopped and `ariadnev-feed-tunnel.service` inactive (`/v1/health` -> `530`).
  - `tunnel-on.sh` restored `state/public-enabled` (`0600`), enabled/started `ariadnev-feed-tunnel.service`, and restored `/v1/health` `200`.
  - Reboot-path unit restart drill completed in `39s` total outage (`tunnel-off.sh`, `systemctl --user restart ariadnev-feed.service`, `tunnel-on.sh`).
- **Frontend handover:** Delivered public API origin (`https://feed-api.ariadnev.com`), `ARIADNEV_PROD_WEB_CLIENT_SECRET` pairing instructions, `api:sync` status, and post-BFF rate-limit re-measurement note (`fe-handover-public-api.md`).
- **Owner GitHub sign-in check (`O-14` + `O-3c`, `2026-11-25 23:54 +07`):** Owner ran `deploy/hp/sign-in-check.sh` from the Mac against `https://feed-api.ariadnev.com`:
  - `token_http: 200`
  - `me_http: 200`
  - `revoke_http: 200`
  - `githubLogin: bavanchun`
  - `token_type: Bearer, expires_in: 899`

## 3. Real Reboot & LUKS Survival Test (`O-13`, `2026-11-25` to `2026-11-26`)

- **Boot & recovery timeline (+07):**
  - `23:55:27`: Kernel boot (LUKS passphrase prompt waited at console).
  - `00:04:27`: LUKS passphrase unlocked by owner; root filesystem switched.
  - `00:04:30`: User linger manager started (`loginctl`: session `1`, `Class=manager`, `Timestamp=Thu 2026-11-26 00:04:30 +07`), preceding desktop Wayland session `2` (`Type=wayland`, `Class=user`, `Timestamp=Thu 2026-11-26 00:04:32 +07`).
  - `00:04:31`–`00:04:32`: `ariadnev-feed.service` started containers; `cloudflared` started.
  - `00:04:37`: Cloudflare Tunnel connection registered (~10 s after LUKS unlock, inside the 5 min target).
  - `00:05:03`: `ariadnev-feed.service` finished (`ActiveState=active`, `SubState=exited`, `NRestarts=0`).
  - `00:05:05`: `ariadnev-feed-tunnel.service` finished (`ActiveState=active`, `SubState=exited`, `NRestarts=0`).
  - `00:12`: Mac check `https://feed-api.ariadnev.com/v1/health` returned `200`.
- **Post-reboot host verification (`00:14 +07`):**
  - `deployed-tag`: `v0.3.3`; `state/public-enabled`: present.
  - `docker compose -p ariadnev-feed ps`: all 7 services (`api`, `cloudflared`, `ingestion`, `otel-lgtm`, `postgres`, `rabbitmq`, `valkey`) `running healthy`.
  - `systemctl --user list-timers 'ariadnev-*'`: all 3 timers (`ariadnev-feed-backup.timer`, `ariadnev-feed-restore-check.timer`, `ariadnev-host-audit.timer`) active and scheduled.
  - `ak secrets audit`: `GRANTS (no grants recorded)` and `LEDGER (no ledger rows matched)` — zero vault calls at boot.
  - Public API persistence check: `GET https://feed-api.ariadnev.com/v1/health` returned `200` (`Healthy`), and `GET https://feed-api.ariadnev.com/v1/feed/items?limit=1` returned persisted item `01a210e5-49a9-7350-bf0d-89ffcc9cc377` (`"New to the web platform in September"`, `listedAt: 2026-10-02T07:00:00+00:00`).
- **Cross-repo conformance:** `bash scripts/check-conformance.sh` exited `0` across all 4 repositories (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend`, `ariadnev-feed-infra`).

## 4. Non-Blocking Owner Follow-Ups

- `O-10`: Verify router NAT / port-forwarding and UPnP remain disabled at `http://192.168.1.1` when the owner is next on the home LAN.
- Optional phone mobile-data check: `https://feed-api.ariadnev.com/v1/health` was verified externally from the Mac over the Internet (`200`, Cloudflare edge `2606:4700:3032::6815:6eb`); the owner's phone-on-mobile-data spot check remains optional.
