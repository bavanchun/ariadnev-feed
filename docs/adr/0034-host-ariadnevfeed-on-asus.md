# 0034 Host AriadnevFeed on ASUS

## Status

Accepted host and database decisions on 2026-11-29 (Asia/Saigon). Repository preparation and cutover are tracked separately. Supersedes the host-specific portions of [ADR 0032](0032-host-the-backend-on-the-owners-machine.md). CI is governed by [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md), which superseded [ADR 0033](0033-run-ci-on-self-hosted-runners.md) on 2026-12-13 and no longer uses the host.

Amended by [ADR 0036](0036-move-the-feed-subnets-out-of-the-docker-address-pool.md) on 2026-12-14: the feed subnets move from `172.30.224.0/19` to `10.130.224.0/19`, and the feed runs on the native Docker engine.

## Decision

- The owner's ASUS workstation, `vchun-asus`, supports both development and production. HP is retired. Start with a new PostgreSQL database and let ingestion refill the feed. Existing HP accounts, sessions and data are retired.
- Use the backend deployment bundle at `deploy/host/`, system Docker Compose, the `ariadnev-feed` production project and user systemd units under `vchun`. Keep development on Aspire. Start production from a reviewed annotated release tag reachable from `origin/main`. Initialize PostgreSQL and verify a fresh pre-migration backup on first deployment as well as on later releases.
- Keep the same public API, issuer and OAuth callbacks. Use the proposed ASUS Cloudflare Tunnel `ariadnev-feed-asus` with the existing public API hostname. Forward only to the API service and retain its connector-specific trusted proxy. Use distinct feed production and rehearsal subnets within `172.30.224.0/19`; verify host routes and Docker IPAM first. Keep the admin listener on loopback and avoid publishing service ports already used by Capstone.
- Establish and prove feed-source-scoped firewall isolation before exposing the backend. Validate private egress denial, required public egress, and unchanged Capstone and CI reachability using the live ASUS network configuration. Use a feed-only persistence and rollback procedure.
- The owner designated the `ak` vault on ASUS as production vault on 2026-11-29. Keep production references under `ARIADNEV_PROD_*`. An attended operator manages credentials through approved input and grants. Existing containers support recovery without vault access at boot. Secret or certificate creation requires separate approval.
- Retain nightly PostgreSQL backups, restore verification and same-deploy pre-migration dumps. An encrypted off-host copy is strongly recommended against single-disk failure and remains scheduled before public launch.
- LUKS needs an operator at the console after a reboot. After unlock, verify firewall readiness, private health and the public marker before tunnel recovery. Measure recovery time and confirm that Capstone and CI remain healthy.

## Consequences

Production shares the machine with Capstone, CI and agent sessions. Processes under the owner's ASUS user can read production secrets, which makes compromise of that user a production risk. CI's separate runner user remains a distinct boundary. Check CPU, available RAM, swap and disk before heavy feed work and verify capacity with the other workloads present. Public launch retains the IaC, load and legal gates from ADR 0032. The HP evidence continues to describe the retired deployment.
