---
title: "Close roadmap stages 1A, 1B and 3"
description: "Clear every open item left after the backend first slice and the frontend web shell, fix the debt that was recorded as known limits for frontend 0.2.0, and close Stages 1A, 1B and 3 in the roadmap with evidence."
status: in-progress
priority: P1
effort: 7.75d
branch: develop
tags: [docs, frontend, backend, bugfix, tech-debt]
blockedBy: []
blocks: []
created: 2026-12-13
---

# Close roadmap stages 1A, 1B and 3

## Overview

Clear every open item left after the backend first slice and the frontend web shell, fix the debt that was recorded as known limits for frontend 0.2.0, and close Stages 1A, 1B and 3 in the roadmap with evidence. The plans that built these stages (`261123-1302-backend-first-slice-and-github-sign-in`, `261123-1302-frontend-web-from-prototype`) were marked complete and removed from `develop` in workspace #45; read them at `b48bfad^` when a detail is needed. The leftovers exist only as GitHub issues with no plan.

Evidence gathered on 2026-12-13:

- `bash scripts/check-conformance.sh` reports API-09 **PASS** for backend and frontend, and the frontend OpenAPI file is byte-identical to backend `origin/develop`. The roadmap still lists API-09 as open.
- Frontend `v0.2.0` is tagged and merged back (#70, #74). The roadmap still says #70 is open and `v0.2.0` is unreleased.
- The account-menu `label-content-name-mismatch` part of #66 was fixed by frontend #69.
- The unpushed fix-attempt branch mentioned in #66 no longer exists in `frontend/`; its findings survive only in the issue comments.

## Phases

| # | Phase | Status |
|---|-------|--------|
| 1 | [Roadmap sync and Stage 1A closure](./phase-01-roadmap-sync.md) | Pending |
| 2 | [Signed-in check repairs](./phase-02-signed-in-check-repairs.md) | Pending |
| 3 | [Product defects](./phase-03-product-defects.md) | Pending |
| 4 | [CI reliability and open pull requests](./phase-04-ci-reliability-and-open-pull-requests.md) | Pending |
| 5 | [Landing first-load size](./phase-05-landing-first-load-size.md) | Pending |
| 6 | [Stage 1B and Stage 3 closure](./phase-06-stage-closure.md) | Pending |

Order: phase 1 first (docs only, unblocks nothing else but removes stale status). Phase 2 before phase 3, because the `#67` proof uses the first-paint spec that phase 2 repairs. Phases 4 and 5 can run alongside 2 and 3: their files do not overlap. Phase 6 runs last.

## Items covered

| Item | Repo | Phase |
|---|---|---|
| Stale Stage 1A status (API-09), stale frontend 0.2.0 status | workspace | 1 |
| #66 signed-in visual checks, #68 account frame check | frontend (+ backend if the admin stand-in is approved) | 2 |
| #63 404 for unknown digest, repo, compare items; #67 phone home layout shift | frontend | 3 |
| #65 first service-worker test, #71 licence unit test, PR #75, draft PR #49 | frontend | 4 |
| #52 flaky read-model integration test | backend | 4 |
| #72 landing first-load scripts | frontend | 5 |
| #73 owner's real GitHub sign-in, fidelity approval, roadmap closure | workspace, frontend, owner | 6 |

## Constraints

- No check, tolerance, timeout or retry is loosened or skipped (CORE-13). Every fix proves its cause first (`ak-debug`).
- GitFlow branches into `develop` by squash; no merge into `main` without the owner's agreement in session (CORE-05).
- Docs change in English and Vietnamese with fresh `source_sha256` (CORE-12).
- Workflow changes (PR #75) need the owner's agreement (CORE-16).
- Heavy runs (Playwright suites, backend integration tests) go through `ak host gate --`.

## Success Criteria

- [ ] Roadmap shows Stage 1A closed with the API-09 evidence, and frontend 0.2.0 as released.
- [ ] Frontend issues #66, #67, #68, #71 and backend #52 are closed by merged PRs, each with its proof. #63 keeps only its end-to-end check, which waits for the first digests or repositories source; #65 is closed with measurements as host load, not a defect; #72 stays open by the owner's decision (Validation Session 3, answer 8).
- [ ] PR #75 and draft PR #49 are merged or closed with a written reason.
- [ ] #73 is recorded with all ten lines "yes", and the fidelity closure is approved.
- [ ] Roadmap shows Stages 1B and 3 closed, in both languages; docs parity, docs check and conformance pass.

## Decisions (settled in validation)

See the Validation Log for the answers.

1. Admin frames in #66: add an admin option to the backend's development sign-in, or record them as a limit outside this plan.
2. PR #75: confirm the owner still agrees to this workflow change once its failing shard is fixed.
3. Who approves the Stage 1B/3 closure: the project lead (as the removed plan delegated) or the owner.
4. Whether the fixes ship as frontend `v0.2.1` on `main`.

## Validation Log

### Session 1 (2026-12-13)

| # | Question | Owner's answer |
|---|---|---|
| 1 | Admin frames in #66 | Add an admin option to the backend's development sign-in (development only, never in the production bundle) |
| 2 | PR #75 workflow change | Agreed to merge into `develop` once its failing shard is fixed and the input list is reviewed |
| 3 | Closure approver for Stages 1B and 3 | Claude, as project lead, approves; the owner is invited to look |
| 4 | Frontend `v0.2.1` | Release it; the merge into `main` still needs the owner's agreement in session (CORE-05) |

Propagated to phases 2, 4 and 6. Sweep: phase dependencies, file lists and success criteria agree with these answers; effort raised by 0.5d for the admin stand-in.

### Session 2 (2026-12-13)

The phase 2 worker found that no backend code assigns roles and `GET /v1/me` has no `roles` field, while the frontend grants admin access only from that field. An admin stand-in alone would still show the 403 screen.

| # | Question | Owner's answer |
|---|---|---|
| 5 | Add `roles: string[]` to `GET /v1/me` ahead of Stage 5 (additive contract change) | Approved; backend first, frontend `api:sync` after the backend merge |
| 6 | Where the development admin grant lives | Compiled out of Release builds (`#if DEBUG`); Development only, only while the stand-in is active, guarded at startup and logged |

Phase 2 delivers three PRs: backend `/v1/me` roles, backend development admin flag and grant, frontend admin session. Effort raised by 1d.

### Session 3 (2026-12-13)

Execution changed three earlier assumptions; the owner answered in session.

| # | Question | Owner's answer |
|---|---|---|
| 7 | Backend #66 moved the EF Core packages to 10.0.16 while `ci.yml` installed `dotnet-ef` 10.0.15, so the migration check failed. Change the workflow pin? | "Allow the change (Recommended)": the pin moved to 10.0.16 in #66 |
| 8 | `/` is 294.2 kB gzip after frontend #84; 200 kB needs Base UI and animations deferred | "Accept for now (Recommended)": the stage closes at the current size, the 200 kB limit stays, #72 stays open |
| 9 | The admin stand-in (answer 1) is built, but every admin route shows the designed "admin unavailable" screen until an admin API exists, so the 32 admin frames cannot match without a fake API or a weaker check | "Move to the admin API stage (Recommended)": the frames fail honestly here and become the acceptance check of the stage that builds the admin API (frontend #83) |

Propagated: phase 2 goal (admin frames run with the admin session; their match belongs to #83), phase 5 success criterion (#72 recorded, not closed), and the Stage 3 evidence lists the 200 kB limit as unmet and accepted.

<!-- slug: close-stages-1a-to-3 -->
