---
title: "Move AriadnevFeed development and production to ASUS"
description: "Restore the backend on ASUS with a clean production database."
status: in-progress
priority: P1
effort: "Four gated phases"
tags: [hosting, migration]
created: 2026-11-29
---

# Move AriadnevFeed development and production to ASUS

The owner selected ASUS for development and production on 2026-11-29. Start with empty PostgreSQL and let ingestion refill the feed. Old accounts, sessions and data are retired with HP. Use ASUS and Cloudflare for recovery. Preserve the HP records and existing worktrees.

## Phases

| # | Phase | Status |
|---|---|---|
| 1 | [Development and repository preparation](phase-01-start.md) | In progress |
| 2 | [Private rehearsal and host isolation](phase-02-private-rehearsal.md) | Pending |
| 3 | [Production cutover and owner approvals](phase-03-production-cutover.md) | Pending |
| 4 | [Recovery, reboot and handoff](phase-04-recovery-handoff.md) | Pending |

Each phase depends on the preceding phase passing and coordinator approval. [HP dependency inventory](hp-inventory.md) records the Stage 1 inspection.

## State on 2026-12-14

- Phase 1 is in progress. The ADR and the backend bundle are merged into `develop` (workspace #46; backend #58, #62, #63). Backend `v0.4.0` was tagged on 2026-12-14 ([release evidence](../../docs/roadmap/evidence/backend-release-0-4-0.md)). Local build and test on ASUS, shell activation and host validation are open. See the [step status](phase-01-start.md#step-status-on-2026-12-14).
- Production is not running. One request to `https://feed-api.ariadnev.com/v1` on 2026-12-14 11:25:14 +07 returned HTTP 530. There is no `~/srv/ariadnev-feed` on ASUS and no `ariadnev*` user unit.
- A backend release tag must exist before any deployment (ADR 0034: an annotated tag reachable from `origin/main`). Tag `v0.4.0` meets this and contains `deploy/host/`; nothing is deployed.
- Phase 2 cannot start on the current host state: a Docker network on the current Docker context overlaps the reserved feed subnets, and several host gates fail. See [phase 2](phase-02-private-rehearsal.md#blockers-found-on-2026-12-14).

## Needed from the owner for phases 2 to 4

- [x] Agreement to merge the backend release into `main`: quoted in backend #76.
- [x] A decision on which Docker engine runs the feed, and on the overlapping `172.30.0.0/16` network: [ADR 0036](../../docs/adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md).
- [ ] Attended `sudo`: the host firewall snapshot, the feed firewall install, the lid-switch setting and the missing host packages (phases 2 and 3).
- [ ] `ak` vault on ASUS: approval to provision, rehearsal and production secrets and certificates, provider values and exec grants (phases 2 and 3).
- [ ] Cloudflare: the `ariadnev-feed-asus` tunnel, its token, the DNS cutover and the edge rules (phase 3). Also the Workers variables and secret, and a production deploy of the web app, which does not exist yet.
- [ ] GitHub: the production OAuth App, its credentials and account 2FA (phase 3).
- [ ] A reboot window with console access to enter the LUKS passphrase (phase 4).

## Success Criteria

- [ ] Pinned local tooling passes doctor and focused checks. Required CI passes for affected repos.
- [ ] Feed production runs privately with the expected release, fresh database and verified feed-only egress isolation. Capstone and CI pass their baseline checks.
- [ ] The public API, fresh ingestion and GitHub sign-in work through the existing public URLs.
- [ ] An ASUS backup restores in isolation and the feed recovers after owner LUKS unlock. The bilingual ADR and runbooks describe the verified operating route.
