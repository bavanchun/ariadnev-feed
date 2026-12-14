---
phase: 4
title: "Phase 4: Candidate discovery and star snapshot collection"
status: pending
priority: P1
effort: 3d
dependencies: [3]
---

# Phase 4: Candidate discovery and star snapshot collection

## Goal

The Ingestion host discovers candidate repositories every day, from the Search API and (if D1 keeps it) GH Archive. It takes one star snapshot of every active tracked repository each UTC day, keeps partitions ahead, applies tracking eviction and retention, and resumes safely after a crash. Each job reports what it did through metrics and a `job_runs` row.

## Decisions used

D1 (sources), D2 (criteria), D3 (cap and eviction), D4 (daily cadence), D5 (UTC), D13 (retention), D14 (renamed and gone), D20 (exclusion list), D23 (development seeder).

## Context

- `SourcePollingService` (`backend/src/AriadnevFeed.Ingestion/SourcePollingService.cs`) is the pattern for a hosted loop. It uses `TimeProvider`, makes HTTP calls outside any transaction, writes through `UnitOfWork`, and records failures under a guard so a database outage cannot crash the loop (ADR 0026 section 3).
- The Ingestion container has a 384 MB memory limit (`compose.yaml:203`). GH Archive hourly files for UTC day 2026-12-12 totalled 117 MB compressed for all 24 files, with 4,685 WatchEvents over 3,446 repositories (downloaded and counted on 2026-12-14, Validation Log session 1). Sizes have fallen steadily, so measure one file's `Content-Length` again before fixing the cap. Stream it, and never hold a whole file in memory.
- The phase 3 client keeps the GraphQL point reserve. A daily sweep of 50,000 repositories is about 500 calls and 500 points (`cost-and-limits.md`).

## Jobs (one hosted service, `RepositoryCollectionService`, runs them in order each tick)

Each job claims `(job, run_key)` in `job_runs` by insert. A unique violation means another run owns it. An unfinished claim with a heartbeat older than 2 hours can be taken over. Each job updates `heartbeat_at` while it works.

1. **Ensure partitions** (`run_key` = UTC date). Create `star_snapshots` partitions for the current month and the next two with `CREATE TABLE IF NOT EXISTS ... PARTITION OF`. Count failures in `ariadnevfeed.repositories.partition_failures`.
2. **Discover from search** (`run_key` = date, from 00:00 UTC). Run the D2 queries. Each query is sliced by star range so no slice exceeds the 1,000-result cap. Upsert into `repositories` with `discovered_via = search`, skipping forks, archived repositories and the D20 exclusion list. Respect the D3 cap. When it is reached, a new candidate displaces the active repository with the lowest 30-day net gain among those tracked for at least 30 days and absent from every stored top 1,000; that repository is paused and keeps its history. Candidates created in the last 30 days are admitted first, then the rest by stars. When nothing can be displaced, the candidate is skipped and counted. Count admitted, displaced and skipped by reason.
3. **Discover from GH Archive** (only when `Repositories:Archive:Enabled`; `run_key` = previous date; from 01:00 UTC). Stream the 24 hourly files `https://data.gharchive.org/YYYY-MM-DD-H.json.gz` for the previous UTC day. Decompress with `GZipStream` and read lines with `Utf8JsonReader`. Count `WatchEvent` by `repo.name`. Unknown names at or above the D2 threshold (5 WatchEvents in the day, a configuration value) are resolved through `ResolveByNamesAsync` and admitted as in step 2 when they have at least 50 stars. The same `AddressGuard` and `UseProxy = false` apply, with a per-file byte cap set from the measured size plus headroom, a 30-second connect timeout and a 10-minute total timeout per file. A failed hour is recorded and does not stop the remaining hours.
4. **Snapshot sweep** (`run_key` = date, from 00:00 UTC). Select active repositories with `last_snapshot_on < today` in batches of 100, ordered by `id`, and call `ReadByNodeIdsAsync`. Write the results in one transaction per batch:
   - Insert `star_snapshots` with `ON CONFLICT (repository_id, snapshot_date) DO NOTHING`. The first capture of the day wins, so a rerun cannot move the window.
   - Update the `repositories` fields, `stars` and `last_snapshot_on`.
   - Renamed: update `owner`, `name` and `full_name_key`, and insert the old key into `repository_aliases`.
   - Missing node: set `state = gone` (D14) only when GitHub reports the node as not found. A transport error, a rate limit or any other GraphQL error leaves the state unchanged and the repository is retried. The sweep keeps reading `gone` repositories until their snapshots are deleted (housekeeping, 30 days) and sets them back to `active` when the node answers again.

   A crash resumes from the remaining rows. Record coverage as snapshotted divided by active in `ariadnevfeed.repositories.sweep_coverage`, and the sweep time in `ariadnevfeed.repositories.sweep_duration`.
5. **Housekeeping** (`run_key` = date, after the sweep):
   - Eviction under D3: set `state = paused`, keeping the history.
   - Delete the snapshots of repositories `gone` for more than 30 days (D14).
   - Thinning under D13: in partitions older than 13 months, delete the rows whose `snapshot_date` is not a Monday. This is a bounded delete per run.

Spans (OBS-04; internal job spans use short, low-cardinality names): `discover repositories`, `import gh archive`, `collect star snapshots`, `maintain repositories`. Tags: `ariadnevfeed.job.run_key`, `ariadnevfeed.job.outcome`.

Metrics: `ariadnevfeed.repositories.candidates` (counter; tags `source`, `outcome` = `admitted`/`skipped`), `ariadnevfeed.repositories.tracked` (gauge by `state`), `ariadnevfeed.repositories.snapshots_written` (counter), `sweep_coverage`, `sweep_duration`, `partition_failures`.

## Development seeder (D23; only if accepted)

- `--seed-repositories` (requires `--github-stand-in`, Development only; extend `StandInOptions.cs` the way `--seed-feed` is handled). It admits the stand-in fixtures as `seed`, then writes 40 past days of snapshots from the fixture series through the same snapshot store method the sweep uses.
- The seeder code sits under `#if DEBUG`, like `Api/Identity/DevelopmentAdminGrant.cs:1`. Extend `DevelopmentAdminBundleTests`-style coverage to prove the Release build has no seeder type.

## Files (backend repo, owned by this phase)

- Create in `src/AriadnevFeed.Ingestion/`: `RepositoryCollectionService.cs`, `DevelopmentRepositorySeeder.cs` (Debug only).
- Create in `src/AriadnevFeed.Application/Repositories/`: `DiscoverFromSearch*.cs`, `ImportArchiveCandidates*.cs`, `RecordSnapshotBatch*.cs`, `MaintainRepositories*.cs` (command and handler pairs through the existing `Dispatcher`), `DiscoveryCriteria.cs`, `IRepositoryStore.cs`, `IJobRunStore.cs`, `IArchiveReader.cs`.
- Create in `src/AriadnevFeed.Infrastructure/Repositories/`: `RepositoryStore.cs`, `JobRunStore.cs`, `PartitionMaintenance.cs`, `GhArchiveReader.cs`.
- Modify: `IngestionHost.cs` (register the hosted service after line 25), `RepositoriesServices.cs`, `RepositoriesOptions.cs`, `RepositoriesTelemetry.cs`, `AppHost/Program.cs` and `StandInOptions.cs` (seeder flag), `src/AriadnevFeed.Ingestion/appsettings.json` (defaults: collection disabled, archive disabled, criteria, cap, exclusion list empty), `deploy/host/compose.yaml` (`Repositories__Collection__Enabled: "true"`, and the archive switch per D1).
- Tests:
  - Unit: `DiscoveryCriteriaTests`, `SearchSliceTests` (star-range slicing below 1,000), `EvictionRuleTests`, `ThinningSelectionTests`, `ArchiveLineCounterTests` (a fixture of a few hundred NDJSON lines).
  - Integration (`tests/AriadnevFeed.Ingestion.IntegrationTests/Repositories/`): `SnapshotSweepIntegrationTests` (stand-in, a test `TimeProvider` subclass in `tests/Support` with no new package, a resume after a simulated crash mid-sweep, idempotent rerun, rename and alias, gone), `JobRunClaimTests` (two hosts, one claim), `PartitionMaintenanceTests` (month rollover), `HousekeepingIntegrationTests`, `ArchiveImportIntegrationTests` (a gzip fixture served by the stand-in on loopback in Development).

## Steps

1. Branch `feature/repository-discovery-and-snapshots`. Measure one GH Archive file size by a `HEAD` request (no download) and record it.
2. Build the job-run claim and partition maintenance first, then the sweep, discovery, GH Archive and housekeeping, each with its tests.
3. Add the seeder if D23 is accepted.
4. Run a local end-to-end with `--github-stand-in --seed-repositories` and check Grafana for the spans and metrics.
5. Run the checks. Open a PR, and merge once CI is green.

## Verification

- `dotnet test tests/AriadnevFeed.Domain.Tests tests/AriadnevFeed.Application.Tests tests/AriadnevFeed.ArchitectureTests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Ingestion.IntegrationTests`
- Local Aspire run: the `job_runs` rows end as `succeeded`, and `sweep_coverage` is 1.0 for the seeded set.

## Acceptance criteria

- [ ] A rerun on the same day writes no second snapshot, and a crash mid-sweep resumes and completes.
- [ ] Two Ingestion instances never run the same job for the same key.
- [ ] Partitions for the next two months always exist after the job runs. A missing partition raises the failure metric instead of failing silently.
- [ ] GH Archive import keeps the Ingestion process under its 384 MB limit while streaming a full-size fixture (assert `Process.WorkingSet64` stays below 300 MB in the test). It can be switched off alone.
- [ ] Discovery never exceeds the D3 cap and never admits forks, archived repositories or excluded ones.

## Docs impact

- Workspace `docs/rules/observability.md`: the new spans and metrics. Workspace `docs/architecture/overview.md`: a "Repository discovery and snapshots" sequence diagram next to the RSS path. English and Vietnamese, in one workspace PR made in this phase.
- Backend `README.md`: the `--seed-repositories` option and the collection switches.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| GH Archive bandwidth (117 MB measured for 2026-12-12) on the owner's connection | Low | Low | Measure it again in step 1. The separate switch lets the owner turn it off (D1) |
| The sweep runs past midnight into the next UTC day on a slow day | Low | Medium | `snapshot_date` comes from the run key, not the wall clock. The duration metric shows drift |
| The search cap hides candidates in dense star ranges | Medium | Low | Star-range slicing, with a unit test that every slice is under 1,000 |
| The 384 MB limit is hit during the GH Archive count | Medium | High | Counting only (a dictionary keyed by name) with a test that checks working set. If it is still too high, raise the limit with the owner's agreement |

## Rollback

Set `Repositories__Collection__Enabled=false` and restart Ingestion. No schema change happens in this phase. Revert the PR if the code itself is faulty.
