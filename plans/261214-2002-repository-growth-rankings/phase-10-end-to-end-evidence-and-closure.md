---
phase: 10
title: "Phase 10: End-to-end checks, evidence and Stage 2 closure"
status: pending
priority: P1
effort: 1d plus the 30-day data wait
dependencies: [5, 7, 9]
---

# Phase 10: End-to-end checks, evidence and Stage 2 closure

## Goal

A local web-to-API journey proves rankings, star history, compare, live updates and the three 404 paths, which closes frontend #63. After 30 days of real collection, evidence shows the day, week and month rankings. The roadmap marks Stage 2 complete with the owner's approval.

## Decisions used

D12 and D18 (the data wait and where it is measured), D23 (journey data), D24 (closure approver).

## Context

- #63 is open only for its end-to-end check, which "waits for the first digests or repositories source" (`plans/261213-0712-close-stages-1a-to-3/plan.md`, success criteria). The repository and compare loaders already return 404 (frontend #80). Digests are not part of Stage 2, so this phase covers the repository and compare items. The digest item stays on #63 for the digest stage, unless the owner closes #63 with that remainder split into a new issue (ask in session).
- Journey runs are local only: CI has no backend (`frontend/README.md:81-90`). They use port 3000, the backend's development sign-in and the stand-in options. The feed journey needs `--seed-feed`, and this journey adds `--seed-repositories`.
- The Ingestion loopback health listener is mapped only when `GrpcPort` and `HealthPort` are set (`backend/src/AriadnevFeed.Ingestion/IngestionHost.cs:29-44`). The AppHost sets both (`backend/src/AriadnevFeed.AppHost/Program.cs:52-53`, checked on 2026-12-14), so the phase 5 development route is reachable on the Ingestion `http` endpoint that Aspire shows. Read the port from the Aspire dashboard; do not hard-code it.

## Requirements

1. New journey spec `frontend/tests/e2e/journey/repositories.spec.ts` (runs only in the `journey` project):
   - `/rankings`: rows render for `day`. Switching to `week` and `month` renders rows (the seeder provides 40 days) in both locales. Every browser request stays on the app's origin (the same check as `public.spec.ts`).
   - A known repository page answers 200 and draws the star-history chart, with a "tracked since" label when history is short.
   - `/repos/<owner>/<unknown>` answers HTTP 404 and shows the not-found copy in Vietnamese and English.
   - `/compare?ids=<known>,<owner>/<unknown>` answers HTTP 404 with the not-found copy. `/compare?ids=<known>,<known2>` answers 200 with two lines.
   - Live: with `/rankings` open, the test runner (not the browser) calls `POST /development/repositories/next-day`. Within 30 seconds the page shows the new `asOf` without a reload.
2. Run the whole journey project (`public`, `signed-in`, `repositories`) against one backend start (`--github-stand-in --seed-feed --seed-repositories`). Record the results in the frontend PR, the way #64 did.
3. Release R3 (phase 9) once the journey passes.
4. Run the backend k6 smoke at each release gate (TEST-04; done in phases 5 and 7). Link the results in the evidence.
5. After at least 30 daily publications on the D18 host, write `docs/roadmap/evidence/repository-rankings-evidence.md` with:
   - Collection start date, tracked count, and daily `sweep_coverage` (min and median).
   - GraphQL points used per day against the 5,000/hour budget, and storage used by `star_snapshots` against the phase 2 estimate.
   - The first date with all three periods published, and one sample of each period's top 10.
   - A star-history screenshot and the SSE `curl -N` transcript through Cloudflare.
   - The journey results and the release tags (backend `v0.5.0`, `v0.6.0`; frontend `v0.3.0`).
   - Standing exceptions, for example: no production web deploy, k6 has no SSE scenario, GH Archive state per D1.
6. Update `docs/roadmap/roadmap.md` "Current stage status": Stage 2 complete with the date and links. Add the Vietnamese translations of the roadmap and the evidence, with fresh hashes.
7. Ask the owner to approve the closure (D24), and quote the approval in the workspace PR.

## Files

- Frontend: create `tests/e2e/journey/repositories.spec.ts`. Modify `README.md` (journey options) and `playwright.config.ts` only if the journey project lists files explicitly (check; do not widen other projects).
- Workspace: create `docs/roadmap/evidence/repository-rankings-evidence.md` and its `docs/vi/` translation. Modify `docs/roadmap/roadmap.md` and its `docs/vi/` translation.
- No backend files.

## Steps

1. Branch `test/repositories-journey` in frontend. Write the spec and run it locally with Chromium on port 3000. Open the PR, and merge once CI is green (CI does not run the journey; the PR carries the local results).
2. Comment on #63 with the result and close it, or split the digest remainder (step in Context).
3. After the 30-day wait, branch `docs/stage-2-closure` in the workspace and write the evidence and the roadmap update.
4. Run the workspace checks, get the owner's approval, and merge.

## Verification

- `OIDC_ISSUER=http://localhost:18081/v1/ E2E_PORT=3000 PROTOTYPE_PORT=4139 pnpm playwright test tests/e2e/journey` (the frontend README's command form)
- `bash .policy/check-docs-parity.sh .`, `bash scripts/check-docs.sh`, `bash scripts/check-conformance.sh`, `lefthook run pre-commit`

## Acceptance criteria

- [ ] The journey spec passes locally, with results recorded in the PR. #63 is closed or split as the owner chose.
- [ ] The evidence shows at least 30 consecutive publications and a month ranking.
- [ ] The roadmap shows Stage 2 complete in both languages, with the owner's approval quoted.

## Docs impact

This phase's purpose: the roadmap and the evidence. The architecture, rules and observability docs were updated in phases 1-9.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The data host changes (ASUS cutover) during the 30 days and the database is reset | Medium | High: the clock restarts | Carry the `repositories` schema over at cutover (D18). If a reset still happens, record it and restart the count |
| The journey's live check is flaky because of poll timing | Medium | Medium | Use the configured poll interval plus margin. Never widen the timeout to hide a defect (TEST-02); find the cause with `ak-debug` |

## Rollback

Docs only for the closure: revert the workspace PR. The journey spec can be reverted alone. It runs only locally.
