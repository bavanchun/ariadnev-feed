---
phase: 5
title: "Phase 5: Ranking computation and backend release 0.5.0"
status: in-progress
priority: P1
effort: 2d
dependencies: [4]
---

# Phase 5: Ranking computation and backend release 0.5.0

## Goal

After each day's sweep, the Ingestion host computes the day, week and month rankings for that as-of date from stored snapshots. It stores the top 1,000 rows per period and writes one `ranking_publications` row. Then backend `v0.5.0` is released and deployed, so real data starts accumulating while the API and frontend are built.

## Decisions used

D5-D9 (formula, minimums, depth, previous rank), D12 (no backfill), D18 (where data accumulates), D24 (release).

## Ranking definition (defaults; replace with the owner's answers)

For as-of date `A` and period `P` of `d` days (day 1, week 7, month 30):

- `stars_end` is the snapshot on `A`, and `stars_start` is the snapshot on `A - d`. The snapshot on `A` must exist. When the one on `A - d` is missing, the repository is eligible only if GitHub created it at or after 00:00 UTC on `A - d`; `stars_start` is then 0, because the repository did not exist at the window start (D7). Nothing is interpolated (CORE-10).
- `gain = stars_end - stars_start`. A repository is eligible when `gain >= 1`, its state is `active` or `paused`, and it is not excluded.
- `growth_ratio = gain / stars_start` when `stars_start >= 100`. Otherwise it is null.
- Order: `gain DESC`, then `growth_ratio DESC NULLS LAST`, then `full_name_key ASC`. The rank is the row number, so ranks are unique and deterministic.
- `eligible_count` is the number of eligible repositories, and the top 1,000 rows are stored (D8).
- `previous_rank` is the rank of the same repository in the run of the same period for `A - 1` (D9). It is null when that run is missing or the repository was not in its stored rows.
- The day ranking for `A` measures the stars gained during UTC day `A - 1`. The API and UI say so (phase 6).

Computation:

- One SQL statement per period. It joins the two snapshot dates (partition pruning on equality), applies the filters, uses `row_number()` and inserts into `ranking_entries` with `LIMIT 1000`. It runs inside one `UnitOfWork` with the `ranking_runs` row.
- The three periods and the `ranking_publications` row commit in one transaction. A period whose baseline date has no snapshots at all (the first 30 days, D12) is left out of `periods` instead of being published empty.
- Gate: compute only when that day's sweep job has finished and `sweep_coverage >= 0.99`. Otherwise wait, and retry every 15 minutes until 06:00 UTC. After that, publish with the coverage recorded in `job_runs.detail` and the `ariadnevfeed.repositories.rankings_late` counter raised. The owner's answer on this policy goes into the Validation Log if they change it.
- Idempotent: `job_runs (job = rank, run_key = A)` plus the unique `(period, as_of)` key.

Span `compute rankings`. Metrics: `ariadnevfeed.repositories.rankings_published` (counter; tag `period`), `ariadnevfeed.repositories.ranking_eligible` (gauge; tag `period`), `ariadnevfeed.repositories.last_publication_age` (gauge, seconds since the last publication, for a later alert), `rankings_late`.

## Files (backend repo, owned by this phase)

- Create in `src/AriadnevFeed.Domain/Repositories/`: `RankingRules.cs` (eligibility, growth ratio and tie order as pure functions, used by the unit tests and mirrored in SQL).
- Create in `src/AriadnevFeed.Application/Repositories/`: `ComputeRankings.cs`, `ComputeRankingsHandler.cs`, `IRankingStore.cs`.
- Create in `src/AriadnevFeed.Infrastructure/Repositories/`: `RankingStore.cs` (the SQL), and a migration `AddRankingQueryIndexes` only if `EXPLAIN` shows a sequential scan over a partition.
- Modify: `RepositoryCollectionService.cs` (add the ranking job after housekeeping), `RepositoriesServices.cs`, `RepositoriesTelemetry.cs`.
- Modify `src/AriadnevFeed.Ingestion/DevelopmentRepositorySeeder.cs` and `IngestionHost.cs` (only if D23 is accepted). Add `POST /development/repositories/next-day` on the loopback health listener. It is mapped only when the seeder is active, and the code sits under `#if DEBUG`. It writes one more day of stand-in snapshots through the snapshot store, then runs the real ranking job for that day. The local journey (phase 10) uses it to produce a publication while a page is open. A Release-build test proves the route and type are absent.
- Tests:
  - Unit `tests/AriadnevFeed.Domain.Tests/Repositories/RankingRulesTests.cs`: ties, null growth, minimums, window arithmetic across month and year ends.
  - Integration `tests/AriadnevFeed.Ingestion.IntegrationTests/Repositories/RankingComputationIntegrationTests.cs`: seeded 35 days of snapshots in real PostgreSQL. It checks the exact expected ranks for a hand-computed set (including equal gains), a missing baseline, a repository created inside the window (start of 0, null growth), an excluded repository, the month ranking absent before day 30 and present after, `previous_rank`, the coverage gate, an idempotent rerun, and `EXPLAIN` showing partition pruning.

## Release R1: backend `v0.5.0`

1. Before the release branch: run the local load smoke (`load/smoke.js`, TEST-04) with collection enabled against the stand-in, so the new jobs do not disturb the API.
2. `release/0.5.0` from backend `develop`. git-cliff changelog (GIT-03). Ask the owner in session for the merge into `main`, and quote the answer in the PR (CORE-05, GIT-04). The git agent merges, tags `v0.5.0` and merges back.
3. Deploy following `backend/docs/runbooks/hosting-on-asus.md`:
   - Back up PostgreSQL before the migration (DATA-04).
   - Provision `GITHUB_API_TOKEN` through the secrets script, without printing it.
   - Deploy, then check the next day's `job_runs` rows, `sweep_coverage` and the first `ranking_publications` row.
   - The host follows D18. If the ASUS cutover (`plans/261129-1349-asus-production-migration/`) is not done, deploy to the ASUS rehearsal stack. At cutover the `repositories` schema is dumped from the rehearsal database and restored into production after a backup (DATA-04), so the 30-day count continues. The owner confirms that restore at cutover.
4. Record the deployment date: it starts the 30-day clock for phase 10.

## Verification

- `dotnet test tests/AriadnevFeed.Domain.Tests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Ingestion.IntegrationTests --filter FullyQualifiedName~Ranking`
- `bash tools/check-migrations.sh`
- After deploy: one SQL check with read-only access, `SELECT period, as_of, eligible_count FROM repositories.ranking_runs ORDER BY as_of DESC LIMIT 3`

## Acceptance criteria

- [x] The integration test ranks a hand-computed fixture exactly, ties included (backend #83).
- [x] A day with low coverage waits, then publishes late with the late counter raised. It never publishes twice (backend #83).
- [ ] `v0.5.0` is tagged on `main` with the owner's quoted agreement, deployed on the D18 host, and the first publication exists. Tagged on 2026-12-15 (backend #84); not deployed, because the GitHub token and the ASUS host are not ready (owner, 2026-12-15).

## Docs impact

- Workspace `docs/roadmap/roadmap.md` "Current stage status": Stage 2 in progress, backend `v0.5.0` collecting since a given date. Workspace `docs/rules/observability.md`: the ranking metrics. English and Vietnamese, in one workspace PR made in this phase.
- Workspace `docs/roadmap/evidence/backend-release-0-5-0.md` (and its translation), following `backend-release-0-3-0.md`.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| SQL and `RankingRules` disagree | Medium | High | The integration test compares SQL output with `RankingRules` over the same fixture |
| The release waits on the ASUS cutover | Medium | High: the 30-day clock starts late | D18 fallback; release as soon as phase 5 merges |
| One slow day delays publication past 07:00 Asia/Saigon | Low | Low | The late-publish policy and the late counter |

## Rollback

- Code: hotfix, or set `Repositories__Collection__Enabled=false`. Rankings simply stop being written.
- Release: `deploy/host/rollback.sh` to the `v0.4.0` images. The `repositories` schema can stay, because `v0.4.0` ignores it. Restore from the pre-migration backup only if the migration itself damaged data.
