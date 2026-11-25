# 0032 Host the backend on the owner's machine behind a Cloudflare Tunnel

## Status

Accepted on 2026-11-24 under the project owner's decision (`"Host công khai luôn"`, 2026-11-24 10:22 +07), accepted owner recommendations `Q1–Q18` (`"Đồng ý thay đổi backend ci.yml C1 và C2, và chấp nhận các khuyến nghị Q1–Q18"`, 2026-11-24 11:39 +07), and the project manager's delegated decisions for `Q2` and `Q6` under the owner's 11:55 delegation. Amends [ADR 0008](0008-use-postgresql-ef-core-and-dapper.md), [ADR 0013](0013-use-aspire-for-local-development.md) and [ADR 0027](0027-issue-tokens-to-the-bff-through-openiddict.md).

## Context

The owner decided to host the AriadnevFeed backend publicly from the owner's HP notebook (`vchun-hp`) rather than provisioning a Stage 9 VPS and managed PostgreSQL first, requiring four concrete outcomes: public HTTPS reachability, a non-localhost GitHub OAuth callback, a dedicated production GitHub OAuth App with production secrets in the `ak` vault, and unattended stack survival across reboots once unlocked.

Read-only inspection and the [HP runtime spike](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/runtime-spike.md) established the host constraints shaping this design:

- **Host OS and hardware:** Omarchy (Arch Linux, systemd 262) on a Wi-Fi-only (`wlo1`) notebook with a LUKS-encrypted root disk (requiring console passphrase entry on reboot), SDDM autologin, and user `linger` enabled. Rootful Docker 29.9.2 and Compose 5.6.1 run with `vchun-hp` in the `docker` group (~7.4 GB RAM total).
- **Firewall and subnets:** `ufw` is enabled with default `DROP` on `INPUT` (no port `22` rule on LAN) and permits container DNS to `172.17.0.1:53` only from `172.16.0.0/12` and `192.168.0.0/16`. Docker's `DOCKER-USER` chain returned all private sources, and Tailscale's `ts-forward` chain stood ahead of `DOCKER-USER` in `FORWARD`.
- **Cloudflare Universal SSL:** Free edge certificates cover the apex (`ariadnev.com`) and one subdomain level only (`feed-api.ariadnev.com`, not `api.feed.ariadnev.com`).
- **Vault and `ak` runtime:** The `ak` vault (`3.3.0-beta.3`) uses a passwordless `gnome-keyring` (428 synced items) behind LUKS. The spike established that unattended `systemd --user` boot cannot call `ak secrets run`, and direct `ak secrets run --env` caps at 16 pairs, rejects unregistered project directories, and rejects direct `agy` agent callers.
- **Public launch boundary:** Reachability from the Internet does not open public invitations; Stage 9's approved IaC ([ADR 0016](0016-use-opentofu-with-r2-state.md)), production-like load scenarios, and qualified legal review still gate public launch.

## Decision

### Runtime

- Run the production backend (`AriadnevFeed.Api`, `AriadnevFeed.Ingestion`, `pgvector/pgvector:0.8.7-pg18`, `rabbitmq:4.3.7`, `valkey/valkey:9.2.0`, `grafana/otel-lgtm:0.41.1`, and `cloudflare/cloudflared:2026.11.2`) as standard containers on the owner's HP machine under Docker Compose 5.6.1 and systemd 262 user units (`ariadnev-feed.service`, `ariadnev-feed-tunnel.service`, plus backup, restore-check, and host-audit timers). Keep Aspire ([ADR 0013](0013-use-aspire-for-local-development.md)) local-only, and do not introduce Kubernetes.
- Build API and Ingestion container images directly on HP from reviewed release tags using `backend/Dockerfile` with digest-pinned `.NET 10` base images (verified 2026-11-24: `mcr.microsoft.com/dotnet/sdk:10.0.404` and `mcr.microsoft.com/dotnet/aspnet:10.0.15-noble-chiseled-extra`); keep no container-registry credential on HP.
- Maintain one shared Compose definition (`backend/deploy/hp/compose.yaml`) with per-project overrides (`deploy/hp/projects/production.yaml` and `rehearsal.yaml`). Production uses Compose project `ariadnev-feed` under `~/srv/ariadnev-feed/`; tests and rehearsals use distinct project names (`ariadnev-feed-rehearsal`, `ariadnev-feed-test`, `ariadnev-spike`). Shared safety helpers (`deploy/hp/lib.sh`, `rehearsal-teardown.sh`) refuse `docker compose down`, `volume rm/prune`, and `system prune` against `ariadnev-feed`.

### Exposure

- Expose the backend exclusively through a remotely managed Cloudflare Tunnel (`ariadnev-feed-hp`) terminating on `cloudflared` (`172.30.250.10`) and forwarding over Docker DNS to `api:8080` (`172.30.250.20:8080`, verified in spike step 11). Open zero inbound ports on the home network.
- Serve public HTTPS at **`feed-api.ariadnev.com`** (Q1) with OpenIddict issuer `https://feed-api.ariadnev.com/v1/`. Configure `Hosting:TrustedProxyNetworks` strictly as `cloudflared`'s single `/32` IP (`172.30.250.10/32` in production) and reject all forwarded headers from any other peer.
- Assign all Compose stack networks fixed subnets inside `172.30.224.0/19` (`172.30.250.0/24` `edge`, `172.30.251.0/24` internal `data`, `172.30.252.0/24` `egress`, `172.30.253.0/24` `ops`; rehearsal uses `172.30.240–243.0/24`) so host DNS resolution on `172.17.0.1:53` works without colliding with the home LAN.
- Apply Cloudflare Cache (`Bypass cache`) and Redirect (`HTTP -> HTTPS`) rules scoped strictly to hostname `feed-api.ariadnev.com` (`O-6a`, `O-6b`), and enable zone-wide Minimum TLS 1.2 (`O-6c`, Q17 — active and verified on 2026-11-25). Keep OAuth redirect URIs at `https://feed.ariadnev.com/auth/callback` and `https://feed.ariadnev.com/` with no CORS (`FE-02`). Management port (`8081`), `/v1/health/ready`, OpenAPI/Scalar, PostgreSQL, RabbitMQ, Valkey, and Grafana (`127.0.0.1:13000`) are never exposed publicly.

### Database

- Run self-hosted PostgreSQL 18 (`pgvector/pgvector:0.8.7-pg18`) on a named Docker volume with a non-superuser application role (`ariadnev_app`).
- Run nightly verified `pg_dump -Fc` backups (`mode 0600`, user-owned, retained by schedule), weekly automated restore verification (`verify-restore.sh`), and a mandatory pre-migration dump before any EF Core migration runs. Refusing migrations without a same-run verified dump and using expand-then-contract compatible schema changes (Q18) preserves rollback safety. Managed PostgreSQL remains the target when moving to a VPS.

### Secrets

- Store secrets in the `ak` vault (`ak 3.3.0-beta.3`). Generate and write production secrets (`ARIADNEV_PROD_*`, environment `production`) only after the reviewed `v0.3.0` release tag is checked out and owner decisions `Q2`, `Q3`, and `Q11` are recorded.
- Attended deploys read vault secrets into Compose `secrets:` (`/run/secrets/*`) using an ephemeral `age` bundle (`ak secrets bundle keygen` + `ak secrets bundle create` + `ak secrets run --bundle` + immediate `shred -u` of key and bundle), decided as `Q6` under the owner's 11:55 delegation after the spike proved direct `ak secrets run --env` caps at 16 pairs and enforces AK-directory/adapter restrictions.
- Boot and crash recovery (`ariadnev-feed.service`) reuse existing containers and never call `ak` (verified by spike steps 4–5). Because spike step 6 showed `docker compose start` without `-f` also starts `public`-profiled containers, `ariadnev-feed.service` explicitly starts private services only, and `tunnel-off.sh` stops and removes the `cloudflared` container alongside clearing `state/public-enabled`.
- **Spike F2 & Step 8 adjustments:** Because Docker Compose 5.6.1 refuses `environment:`-sourced secrets when `read_only: true` is set (`file is the sole supported option`), secret-taking services set `read_only: false`; hardened stateless/cache/edge services (`api`, `ingestion`, `migrate`, `valkey`, `cloudflared`) retain `cap_drop: [ALL]`, `no-new-privileges:true`, `tmpfs: [/tmp]`, and non-root UIDs, while `postgres` and `rabbitmq` use standard entrypoint privilege drop. Because `rabbitmq:4.3.7` rejects `RABBITMQ_DEFAULT_PASS_FILE` as deprecated, its entrypoint writes `/etc/rabbitmq/conf.d/20-secrets.conf` (`umask 077`, `chown rabbitmq:rabbitmq`) from `/run/secrets/` before dropping to `rabbitmq`.

### Certificates

- Store base64-encoded PKCS#12 certificates and their passwords in the `ak` vault for OpenIddict signing, OpenIddict encryption, and ASP.NET Core Data Protection.
- Each certificate kind accepts a `current` and an optional `previous` entry; previous Data Protection certificates only decrypt old keys while new keys encrypt with the current certificate (`ProtectKeysWithCertificate` / `UnprotectKeysWithAnyCertificate`), closing ADR 0027's certificate-rotation requirement before production traffic (Q16). Certificate validity is 730 days, with a 60-day expiry alarm in `ariadnev-host-audit` and a rehearsed rollover procedure in the backend runbook.

### Rate limits

- Enforce route-keyed rate limits (Q14):
  - Browser navigations (`/v1/connect/authorize`, `/v1/connect/github/callback`, `/v1/connect/endsession`): keyed by client IP.
  - `/v1/connect/token`, `/v1/connect/revoke`, and `/v1/connect/userinfo`: keyed by client IP for unauthenticated attempts, and by authenticated `client_id` (plus token subject on `userinfo`) with a high allowance for the first-party BFF.
  - REST endpoints (`/v1/feed/*`, `/v1/me`): keyed by token subject when carrying a valid bearer token, or client IP otherwise.
  - IPv6 clients are bucketed by `/64` prefix.
- Emit `RateLimit` headers and `Retry-After` on `429` Problem Details responses, and emit `Cache-Control: no-store` on bearer `401`/`403` challenges. Re-measure rate limits once the Cloudflare Workers BFF is live.

### Telemetry

- Run `grafana/otel-lgtm:0.41.1` on the internal `data` network (spike step 9 established that `network_mode: none` causes Pyroscope exit, whereas `data` runs all six services healthy at `583.9 MiB / 1 GiB` idle) and `ops` network, publishing Grafana strictly on `127.0.0.1:13000` with Grafana telemetry/update checks disabled. Limit container memory to `1 GiB` (stack total ~1.6 GiB idle / 3.3 GiB limit sum), keep 7-day retention for Prometheus/Loki and 3-day retention for Tempo, and configure Docker's `local` log driver (`10m` × `3`).

### Releases and later VPS migration

- Deploy exclusively from annotated release tags reachable from `origin/main`, starting with **`v0.3.0`** (Q5; `v0.2.0` lacks trusted proxy headers, container gRPC/probe configuration, rate limits, and images).
- Moving later to a VPS reuses the same `compose.yaml` stack and container images: restore a verified PostgreSQL dump on the VPS, run `cloudflared` there, and add OpenTofu management before opening to the general public alongside Stage 9 load and legal gates.

## Consequences

- Public testing and BFF integration against `https://feed-api.ariadnev.com` proceed immediately on existing hardware with zero cloud spend while keeping the runtime portable to a VPS.
- The backend requires explicit hosting, file-secret, certificate-rollover, rate-limit, Compose/systemd, and backup-verification implementations before `v0.3.0` is tagged.
- Container hardening (`cap_drop: [ALL]`, non-root users, internal `data` network, `O-8b` host egress rules) isolates exposed workloads from the LAN and tailnet, even without rootfs `read_only` on secret-taking containers.
- Operational procedures are split cleanly between unattended host recovery (`systemd --user` without `ak`) and attended secret/release operations (`ak secrets bundle` + `shred -u`).

## Residual risks

All residual risks below were accepted by the project owner's hosting order (`2026-11-24 10:22`) and `Q1–Q18` / PM delegated answers (`2026-11-24 11:39` and `11:55`) for the private hosting milestone:

- **Host availability, LUKS, Wi-Fi, and battery (F22, Q8):** Reboots stop at the LUKS console passphrase prompt; power cuts, ISP interruptions, Wi-Fi-only (`wlo1`) connectivity, and notebook battery wear can interrupt availability. The `2026-11-26` real reboot test confirmed unattended post-unlock recovery (~10 s from LUKS unlock to Cloudflare Tunnel registration, zero `ak` vault calls).
- **Single-disk backups (Q9):** Nightly dumps sit on the same physical SSD as the database until an `age`-encrypted off-site copy (e.g., to a scoped R2 bucket) is scheduled before public launch.
- **`docker` group privilege equivalence (Q3):** `vchun-hp` is in group `docker` (root-equivalent) and runs AI agent sessions, so any process as `vchun-hp` could inspect containers via `docker exec`. A dedicated service user with rootless Docker is scheduled before public launch.
- **Secret files in Docker's root-only storage (F2):** Because Compose 5.6.1 requires `read_only: false` on services using `environment:`-sourced Compose secrets, unencrypted secret files exist inside root-owned container overlay storage while containers live.
- **Synced vault across devices (Q2):** Keeping production refs in the synced `ak` keyring replicates them to the owner's other synced machines (where the Mac also needs `ARIADNEV_PROD_WEB_CLIENT_SECRET` for the BFF).
- **Entire synced vault on an Internet-facing host (F14, Q11):** HP holds all 428 items of the owner's synced vault in a passwordless `gnome-keyring` behind LUKS, readable by any process running as `vchun-hp`. Accepted (`Q11`) for the private milestone; hosting moves to a dedicated service user without the synced vault before public launch.
- **Container egress boundary (`O-8b`, F6):** Blocked on 2026-11-24 by four `ufw route deny` rules (to `192.168.0.0/16`, `10.0.0.0/8`, `100.64.0.0/10`, `169.254.0.0/16`) plus `ariadnev-container-tailnet-drop.service` ahead of Tailscale's `ts-forward`. Tailnet peer probes (`100.107.130.68:22`, `100.69.28.98:22`) flipped from connected to timed-out after `O-8b` while `github.com` DNS + HTTPS returned `200`, LAN blocking is proven by the `ufw-user-forward` `DROP` rules in `/etc/ufw/user.rules`, and live production probes on 2026-11-25 from `ariadnev-feed_edge` and `ariadnev-feed_egress` confirmed `192.168.1.1`, `10.0.0.1`, `100.69.28.98:22`, and `169.254.169.254` all timed out while `https://github.com/` returned `200`. Were those host rules absent or disabled, a container compromise could probe the home LAN or tailnet.
- **LocalSend & router check (Q12, `O-10`):** LocalSend port `53317` was closed on HP on 2026-11-24 (`O-8c`); router port-forwarding / UPnP verification (`O-10`) remains deferred until the owner is on the home LAN (`ufw` `DROP` on `INPUT` still protects HP itself).
- **Arch Linux manual update cadence (Q4):** No `unattended-upgrades` package exists on Arch; mitigated by weekly owner-run `sudo pacman -Syu`, weekly `ariadnev-host-audit` timer (`checkupdates` + `arch-audit`), and manual digest updates per DEP-05.
- **Development-grade telemetry bundle:** `grafana/otel-lgtm` is an all-in-one development bundle, accepted for single-node private observability with 7d/3d retention caps and loopback-only binding.
- **Post-revocation access token window:** Self-contained access tokens stay valid up to 15 minutes after sign-out ([ADR 0027](0027-issue-tokens-to-the-bff-through-openiddict.md)).
- **Manual Cloudflare configuration vs OpenTofu (F24):** Tunnel, DNS route, cache rule, and redirect rule are created in the Cloudflare dashboard rather than OpenTofu ([ADR 0016](0016-use-opentofu-with-r2-state.md)); Stage 9 public launch still requires approved IaC.
- **Pre-BFF rate-limit tuning (F8):** Rate limits are verified with synthetic client tests before live Workers BFF traffic arrives and will be re-measured once the BFF is connected.

## Rejected alternatives

- **Provision a VPS and managed PostgreSQL now:** Rejected by the owner's 2026-11-24 10:22 decision to deploy immediately on existing HP hardware with no monthly cloud cost.
- **Router port forwarding (`NAT` / dynamic DNS):** Exposes the residential IP address directly and requires TLS termination and router configuration on the home gateway.
- **Tailscale Funnel:** Rejected in favour of Cloudflare Tunnel on the owner's `ariadnev.com` domain (`O-4`/`O-5`).
- **`k3s` or Kubernetes:** Adds excessive RAM and control-plane overhead for a single ~7.4 GB notebook host.
- **Publishing directly with .NET Aspire:** Explicitly ruled out by [ADR 0013](0013-use-aspire-for-local-development.md).
- **Rootless Podman or a dedicated service user immediately:** Stronger host isolation against `F14`/`Q3`, but requires `sudo` host reconfiguration and network re-engineering while the owner is remote; deferred as the planned pre-public-launch step.

## Sources

- [Public hosting implementation plan](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/plan.md)
- [HP runtime spike report](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/runtime-spike.md)
- [Host hardening and threat model review](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/security-review.md)
- [Backend v0.3.0 release report](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/release-0.3.0.md)
- [HP hosting verification evidence](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/hosting-evidence.md)
- [Red-team plan review](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/red-team-review.md)
- [Plan writer report](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/plan-writer-report.md)
- [ADR 0008 Use managed PostgreSQL, EF Core and Dapper](0008-use-postgresql-ef-core-and-dapper.md)
- [ADR 0012 Use OpenTelemetry and the Grafana stack](0012-use-opentelemetry-and-grafana.md)
- [ADR 0013 Use Aspire for local development](0013-use-aspire-for-local-development.md)
- [ADR 0016 Use OpenTofu with encrypted state on R2](0016-use-opentofu-with-r2-state.md)
- [ADR 0027 Issue tokens to the BFF through OpenIddict](0027-issue-tokens-to-the-bff-through-openiddict.md)
- [Cloudflare Universal SSL documentation](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/)
- [Cloudflare Tunnel documentation](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)
