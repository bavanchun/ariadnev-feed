---
title: "Move AriadnevFeed development and production to ASUS"
description: "Restore the backend on ASUS with a clean production database."
status: pending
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
| 1 | [Development and repository preparation](phase-01-start.md) | Pending |
| 2 | [Private rehearsal and host isolation](phase-02-private-rehearsal.md) | Pending |
| 3 | [Production cutover and owner approvals](phase-03-production-cutover.md) | Pending |
| 4 | [Recovery, reboot and handoff](phase-04-recovery-handoff.md) | Pending |

Each phase depends on the preceding phase passing and coordinator approval. [HP dependency inventory](hp-inventory.md) records the Stage 1 inspection.

## Success Criteria

- [ ] Pinned local tooling passes doctor and focused checks. Required CI passes for affected repos.
- [ ] Feed production runs privately with the expected release, fresh database and verified feed-only egress isolation. Capstone and CI pass their baseline checks.
- [ ] The public API, fresh ingestion and GitHub sign-in work through the existing public URLs.
- [ ] An ASUS backup restores in isolation and the feed recovers after owner LUKS unlock. The bilingual ADR and runbooks describe the verified operating route.
