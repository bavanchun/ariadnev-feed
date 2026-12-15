# Rankings, repository and star-history API: implementation report

## Outcome

The rankings, repository and star-history read API is implemented on backend branch `feature/rankings-api`. The pull request into `develop` is [backend #86](https://github.com/bavanchun/ariadnev-feed-backend/pull/86); it is not merged. Local builds, tests, `oasdiff` and Spectral are green. CI status is recorded below.

- `GET /v1/rankings/{period}{?cursor,limit}`, `GET /v1/repositories/{owner}/{name}` and `GET /v1/repositories/{owner}/{name}/star-history{?cursor}` serve HAL-FORMS and HAL, with strong ETags, `304`, and Problem Details. They cache for 300, 300 and 3600 seconds.
- The root advertises templated `rankings` (`/v1/rankings/{period}{?cursor,limit}`) and `repositories` (`/v1/repositories/{owner}/{name}`) links. `oasdiff breaking` 1.39.0 against `develop` reports no breaking change.
- A request runs a fixed number of SQL commands, whatever the page size: 4 for a ranking, 4 for a repository and 2 for star history. The integration test measures this with the Npgsql activity source.

## Checks run

| Check | Result |
|---|---|
| `dotnet build AriadnevFeed.slnx -warnaserror` | Pass |
| `dotnet format AriadnevFeed.slnx --verify-no-changes` | Pass |
| `dotnet test` Api.ContractTests | 91/91 |
| `dotnet test` Application.Tests | 83/83 |
| `dotnet test` ArchitectureTests | 17/17 |
| `dotnet test` Domain.Tests | 64/64 |
| `dotnet test` Api.IntegrationTests | 103/103, including the 20 new `RepositoriesApiTests` cases |
| `dotnet test` Ingestion.IntegrationTests | 155 passed and 1 skipped (`MeasureTheImport`, the existing measurement test that is skipped by design) |
| `oasdiff breaking` 1.39.0 against `develop` | No breaking changes |
| Spectral 6.17.1 (the CI image) | Only the existing `/v1/me` scope warning |
| `EXPLAIN (ANALYZE)` on seeded data | The daily-count read visits only the partitions of its 90-day window. Star history uses the `(repository_id, snapshot_date)` index. Entry pages use `IX_ranking_entries_run_id_rank`, and the closing-count lookup uses the `(snapshot_date, repository_id)` index. On 120-row tables the planner picks sequential scans, as expected. |
| k6 smoke | Pass against the local AppHost with `--github-stand-in --seed-repositories`: 0% failed requests, all 14,190 checks passed, overall p95 25.4 ms. The ranking (`limit=100`) p95 was 32.5 ms, the repository 21.7 ms and star history 10.4 ms, all under the 100 ms threshold the feed uses. The stand-in tracks 40 repositories, so the ranking page carried 38 rows, not 100. The command-count integration test covers a 100-row page. |
| CI on #86 | All jobs green: `build`, `contract` (including `oasdiff` and Spectral), `integration`, `images`, `licences`, `deploy-scripts`, `policy` and `required` |

All heavy commands ran through `ak host gate`. A temporary EXPLAIN probe test was removed before the commit.

For the local stack, the AppHost needed `web-client-secret`. I exported a throwaway random `ARIADNEV_WEB_CLIENT_SECRET` in the command's environment, without printing it, as the README describes. Nothing was written under `~/.aspire/secrets`.

Port 18080, the dashboard's port, was already held by a process that is not mine, so the dashboard did not bind. The API and Ingestion ran normally. The stack, its containers and the DCP processes were stopped afterwards.

## Deviations from the spec

1. **Npgsql instead of Dapper.** Dapper is not a dependency of the solution, and adding it is avoidable. ADR 0008 allows Dapper or Npgsql, so `RepositoryReader` uses Npgsql commands on the module connection. No dependency was added.
2. **Files outside the list.**
   - `Hypermedia/HalOpenApi.cs` documents the new operations: cache headers and `304`, parameter descriptions and bounds, the `period` enum, and optional `next` and `previous` links as plain `Link` references.
   - The same file also types the new resources' numbers as JSON numbers. The generator had typed them as `integer | string`.
   - `Infrastructure/Repositories/RepositoriesServices.cs` registers the reader and the three queries in `AddRepositoriesModule`.
   - `tests/.../HalResultsTests.cs` builds `RootLinks` with the two new links.
   - `README.md` and `docs/vi/_root/README.md` in the backend list the new routes, as the backend `AGENTS.md` asks.
3. **`dailyNetChange` is `(integer | null)[]`, not plain integers.** A day whose own count or the previous day's count is unknown is `null`. Writing 0 would invent data (CORE-10). Phase 9 should map `null` to a missing bar.
4. **Hidden states.** `excluded` repositories answer 404 like `gone` ones. Both are also left out of ranking pages, the `languages` totals and related lists. Rank numbers of the other rows are kept, so a page can skip a place.
5. **Ranking cursor pins the run.** The cursor encodes the run identifier and the last rank. A walk stays on one publication even when a newer one arrives. A cursor of another period's run answers 400.
6. **Problem type URI.** `ranking-not-published` uses `https://feed.ariadnev.com/problems/ranking-not-published`. No problem-type base existed before.

## Definitions chosen where the spec left room

- **`trackedCount`** is the number of repositories with a star count on `asOf`. An eligible repository needs that count.
- **`snapshotAt` (ranking)** is the latest `captured_at` of the closing counts of the run's first 100 rows. It is `null` for a run without rows.
- **`snapshotAt` (repository)** is when its latest count was read.
- **`updatedAt` (repository)** is the later of `snapshotAt` and `state_changed_at`. The table has no other change time.
- **Gains, `trend` and `dailyNetChange`** end on the repository's latest count (`trendEndsOn`). Starting counts follow `RankingRules.StartingStars`, as in the ranking. `trend` is `null` before the first count, and it holds `null` on days without a count.
- **`weeklyRank`** is the repository's place in the latest published week run (stored depth 1,000). It is `null` when the repository is not among the stored rows.
- **`weeklyRankHistory`** covers the 30 days that end on that run.
- **Related repositories** come from the latest published week run. Rows that share a topic come first, then rows with the same primary language, each ordered by week gain.
- **Star history** windows are 366 days, ending on the latest count or on the cursor's date. The `previous` cursor jumps to the newest count before the window, so empty windows are skipped.
- **`growthPercent`** is `growth_ratio × 100`, rounded to two decimals.

## Open questions

1. Is `https://feed.ariadnev.com/problems/ranking-not-published` the problem-type URI the owner wants? Phase 9 matches on it.
2. Should `excluded` repositories stay hidden (404) as implemented, or be shown?
3. Is `dailyNetChange` as `(integer | null)[]` acceptable for phase 9? It departs from the spec wording "30 integers".
4. The workspace `docs/architecture/overview.md` update (the rankings read path, in English and Vietnamese) is left to the orchestrator, as instructed.

## Review fixes

All six findings from `261215-1455-code-reviewer-rankings-api.md` are fixed on `feature/rankings-api` in commits `524587e` and `24f1060`, pushed to PR #86. The owner decisions of 2026-12-15 resolve open questions 1 to 3 without a code change.

1. **Trend read bound per repository.** `IRepositoryReader.ListDailyStarsAsync` now takes one `StarsWindow` (id, first day, last day) per repository. It is still a single command: a lateral subquery over `unnest(@ids, @firstDays, @lastDays)`, kept unflattened with `OFFSET 0`. The reviewer's plain join was flattened into a hash join that sequentially scanned every partition in the overall span, which I checked with EXPLAIN. The lateral form gives a nested loop: each window probes the snapshot index in only its own partitions, and the months between windows show "never executed".
2. **Ranking cursor guards.** Added `AWellFormedCursorPastTheReachablePlacesOrOfAnUnpublishedRunIsRejected`. It checks that rank 100, rank `int.MaxValue` and an unknown v7 run id each answer 400 with `errors.cursor`, and that rank 99 still answers 200. The cross-period test is now named `ACursorOfAnotherPeriodIsRejected`.
3. **Excluded repositories.** Added `AnExcludedRepositoryIsHiddenWhileTheOthersKeepTheirPlaces`. It checks:
   - lookup and star history answer 404;
   - the repository leaves `related`;
   - ranks are 1, 2, 4, so the other places are not renumbered;
   - the Go language total drops by exactly that repository's week gain.
4. **Owner errors.** `RepositoryEndpoints` reports `errors.owner` and `errors.name` separately, using `RepositoryFullName.IsValidOwner` and `IsValidName`. These were private and are now public in the Domain type, which needed one file outside the original list, with a Domain test added. The theory cases cover owner and name on both routes, and a separate test covers both errors at once.
5. **Star-history cursor range.** `GetStarHistory` now returns a `StarHistoryResult` whose outcome is Found, NotFound or WindowOutOfRange. A cursor answers 400 in two cases: its window ends after `LastSnapshotOn ?? TrackedSince`, which is never after today UTC; or it ends before `trackedSince` while holding and preceding no stored count. This deviates from the literal "before trackedSince" rule. Counts can be older than the tracking day: the existing walk-back test has one, and a sweep that crosses midnight can write one. The API's own `previous` links point at such counts, so a strict rule would reject cursors the API issued. Requests still cost at most 2 commands, and a future cursor costs 1. Test: `AStarHistoryCursorOutsideTheRepositoryHistoryIsRejected`.
6. **Clock consistency.** The seed takes every timestamp from a `Now` derived from `Today` (12:00 UTC), and `DateTimeOffset.UtcNow` is gone from the test class.

The backend README and its Vietnamese translation now describe the `errors.owner`/`errors.name` fields and the new 400 cursor cases; the parity check passes.

| Check (all gated) | Result |
|---|---|
| `dotnet build AriadnevFeed.slnx -warnaserror` | 0 warnings, 0 errors |
| `dotnet format --verify-no-changes` | pass |
| Api.IntegrationTests | 109/109 |
| Api.ContractTests | 91/91 |
| Domain.Tests / Application.Tests / ArchitectureTests | 80/80, 83/83, 17/17 |
| `oasdiff breaking` 1.39.0 vs `develop` | no breaking changes; `v1.json` unchanged by these fixes |
| Docs parity | pass |

The PR body now has a "Review fixes" section and the EXPLAIN (ANALYZE) evidence, and still ends with the session line. The PR is not merged.
