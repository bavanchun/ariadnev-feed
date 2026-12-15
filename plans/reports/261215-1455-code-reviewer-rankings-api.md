# Code review: backend PR #86, rankings, repository and star-history API

Verdict: no blocking defect for merge into `develop`. Commit `5fa36ef` matches the spec. The shapes, nulls, cursors, limit bounds, ETag and 304 handling, Problem Details, alias resolution and gone/excluded filtering are all correct. The SQL is parameterised raw Npgsql with no string interpolation of input. Each request costs a fixed number of commands: 4 for a ranking, 4 for a repository and 2 for star history. The OpenAPI change is additive. Six non-blocking findings follow, ranked by severity. The two Medium findings are worth fixing before the frontend starts using these routes.

## Scope and method

- Diff: `git diff origin/develop...origin/feature/rankings-api`, 69 files, +4395/-202. Spec: `plans/261214-2002-repository-growth-rankings/phase-06-rankings-and-repository-api.md`.
- I read the reader, the handlers, the endpoints, the mapping, the cursors, the OpenAPI transforms, the root links, all four new test files, and the schema the queries depend on. The schema has unique `(period, as_of)` on runs, unique `as_of` on publications, unique `full_name_key` on repositories and on aliases, `(repository_id, snapshot_date)` and `(snapshot_date, repository_id) INCLUDE stars` on the monthly partitions, and `ClaimNameAsync` on rename.
- I ran `oasdiff breaking` (1.39.0) on the develop and branch copies of `api/openapi/v1.json`. It reported no breaking changes: 7 info items, which are 3 endpoints added and the `rankings` and `repositories` root links added as required properties in both media types. Only the `RootLinks` schema changed among the existing schemas and paths. The large line count in the diff comes from reordering, not content.
- I checked the diff for plan IDs, phase numbers, rule codes, TODOs, mocks and fakes and found none, so CORE-08 and CORE-10 hold. The integration tests seed real PostgreSQL through `IRepositoryStore` and the real `ComputeRankings` command.
- I did not rerun the test suite because CI is green. I did not run `EXPLAIN`.

## Findings

### 1. Medium (not blocking): the shared trend window makes old-run ranking pages read far more snapshot rows than they need

`src/AriadnevFeed.Application/Repositories/Queries/RepositorySummaries.cs:11-21` runs one `ListDailyStarsAsync` call over `[FirstDayRead(min(LastSnapshotOn)), max(LastSnapshotOn)]` for every id on the page (`RepositoryReader.cs:59-64`). Each repository needs only its own 90 days, but one stale `last_snapshot_on` widens the window for every repository.

Failure scenario: ranking cursors stay valid for as long as their run is published (`GetRankingHandler.cs:22-28`), so a cursor for a run from months ago still works. Suppose one of that run's 100 rows is now a repository paused 10 months ago. Its `last_snapshot_on` is about 300 days old, so the query reads about 100 × 390 rows across roughly 13 monthly partitions instead of 100 × 90. The same thing happens, at smaller scale, on a repository page for a long-paused repository with four current related repositories.

The command count stays fixed, but the rows read per command have no bound. Fix: keep one round trip, but bound the rows for each repository, for example:

```sql
SELECT s.repository_id, s.snapshot_date, s.stars, s.captured_at
FROM unnest(@ids, @ends) AS w(id, ends_on)
JOIN repositories.star_snapshots s
  ON s.repository_id = w.id AND s.snapshot_date BETWEEN w.ends_on - 89 AND w.ends_on
```

An alternative is to accept the cost and say so in the reader's summary.

### 2. Medium (not blocking): a test name claims coverage that its body does not provide

`tests/AriadnevFeed.Api.IntegrationTests/Repositories/RepositoriesApiTests.cs:173-186`, `ACursorOfAnotherPeriodOrPastTheReachablePlacesIsRejected`, tests only the cross-period case. Nothing in the suite sends a well-formed cursor that:

- carries `rank >= 100`, the `UnknownPosition` branch at `GetRankingHandler.cs:16-20`, or
- names a run that does not exist or is not published, the branch at `GetRankingHandler.cs:25-28`.

`MalformedRankingCursorsAreRejected` covers only codec-level rejection.

Failure scenario: a refactor that drops the `>= ReachableRanks` guard would let a crafted cursor (rank 99 → 100+) through. The `e.rank <= @lastRank` filter would then return an empty 200 page instead of 400, and CI would stay green because the test name says this case is covered. Fix: add both cases. Build the cursors with `RepositoryCursors.EncodeRanking(new RankingPosition(runId, 100))` and with a random v7 run id.

### 3. Low: no test checks that excluded repositories are hidden

`PublicRepositories.IsShown` (`PublicRepositories.cs:11`) hides both `excluded` and `gone`. The integration tests mark only a repository as gone (`RepositoriesApiTests.cs:237-257`). Nothing checks that an excluded repository:

- answers 404 on lookup and on star history,
- is left out of `_embedded.related`, or
- is left out of `languages` (`RepositoryReader.cs:43`).

Failure scenario: a change to `ShownStateKeys` that treats exclusion like pausing would show a repository the owner removed on purpose, and no test would fail. Fix: add an `ExcludeAsync` seed step and assert those four behaviours.

### 4. Low: an invalid owner is reported under the `name` field

`RepositoryEndpoints.cs:96-99` and `:139-143` put every failure from `RepositoryFullName.TryCreate` under `errors.name`. This includes an invalid owner, which the test at `RepositoriesApiTests.cs:157` (`/-acme/repo-1` → `name`) locks in.

Failure scenario: a client that maps `errors.<param>` to form fields or to path parameters highlights the wrong one. Fix: validate owner and name separately and report each under its own parameter name. The error keys are not part of the OpenAPI schema, so this is not a contract change.

### 5. Low: star-history cursors accept any date

`RepositoryCursors.TryDecodeStarHistory` (`RepositoryCursors.cs:66-83`) accepts any `DateOnly`, and `GetStarHistoryHandler.cs:16-19` uses it as `to` without checking it against `trackedSince` or the latest count. A hand-made cursor for 9999-12-31 or 0001-01-01 answers 200 with empty `points`, `Cache-Control: public, max-age=3600` and a `previous` link.

Failure scenario: a client that can encode base64url can create any number of distinct cacheable URLs for one repository, each costing two indexed queries. The rate limiter bounds the cost and nothing crashes. Fix, if wanted: answer 400 when the cursor date is after `LastSnapshotOn ?? TrackedSince`.

### 6. Low: a date fixed when the test class loads makes the tests depend on wall-clock time

`RepositoriesApiTests.cs:34` sets `Today` once, when the class loads, while `PublishAsync` passes `DateTimeOffset.UtcNow` into `ComputeRankings` (`:494`) and `RenameAsync` passes it into `RecordReadingAsync` (`:501`).

Failure scenario: a run that starts just before 00:00 UTC and crosses midnight mixes yesterday's `Today` with today's clock. Whether that breaks depends on how `ComputeRankings` treats `Late: false` for an `asOf` in the past. Fix: use a fixed `TimeProvider` or a fixed date if the hosts allow one.

## Not a defect (checked)

- **Alias precedence** (`RepositoryReader.cs:67-79`): when the current key belongs to a gone row, the lookup answers 404 even if an alias with the same key exists. This matches GitHub, because a reused name no longer redirects. `ClaimNameAsync` deletes aliases when a repository claims a name, and both keys are unique, so the lookup is deterministic.
- **Gaps in a ranking page** (ranks 2, 3 when the leader is gone): the rows are filtered after the run is stored, the cursor walks by rank, and `next` appears only when another stored row exists, so no row is skipped or repeated.
- **Cursor tampering**: the length and marker are checked and only the canonical base64url spelling is accepted (`RepositoryCursors.cs:85-105`). A ranking cursor is bound to its period by `n.period = @period` in `RunByIdSql`. `MaxLength` is 64.
- **SQL injection**: every value is passed as a typed `NpgsqlParameter`, and the interpolated constants are compile-time column lists.
- **ETag stability**: every list has a deterministic order (languages tie-break by name with `COLLATE "C"`, related by rank, entries by rank).
- **Semantics of embedded figures**: the summaries on a ranking page end on the repository's latest count (`trendEndsOn`), not on the run's `asOf`. So `gains.week` can differ from the entry's `gain` between a new snapshot and the next publication, or on a pinned older run. This follows the spec, because the summary carries its own figures, but the frontend should not present the two as the same number.

## Follow-ups outside this PR (not blocking)

- The spec's docs impact asks for the rankings read path in the workspace `docs/architecture/overview.md` (English and Vietnamese). That file does not mention it yet.
- API-09: the frontend must run `api:sync` after this merges, or `check-conformance.sh` will report the two OpenAPI copies as different.
- The spec text still says Dapper for `RepositoryReader.cs`. The implementation uses raw Npgsql as instructed, so the plan should be corrected.
- The plan's phase acceptance boxes can be ticked for the root links, the resource tests and the additive OpenAPI change. The k6 p95 < 100 ms threshold for a 100-row ranking (`load/smoke.js:10-12`) was not run in this review.

## Unresolved questions

1. Spec step 2 asks for an `EXPLAIN` check of the per-page queries. Was it done? Nothing in the PR records it.
2. Is it intended that ranking cursors stay valid for as long as their run is published (effectively forever)? If not, a retention bound would also limit finding 1.
