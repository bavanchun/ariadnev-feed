---
phase: 2
title: "Phase 2: Repositories module and snapshot storage"
status: pending
priority: P1
effort: 2d
dependencies: [1]
---

# Phase 2: Repositories module and snapshot storage

## Goal

A `Repositories` module owns the `repositories` schema, with tables for tracked repositories, name aliases, partitioned daily star snapshots, job runs, ranking runs, ranking entries and ranking publications. Both hosts can load it, migrations apply cleanly, and the architecture tests prove the boundary. No GitHub call and no endpoint exist yet.

## Decisions used

D3 (tracking states), D8 (stored depth 1,000), D13 (retention), D14 (aliases and gone state), D19 (GitHub only), D22 (UUID v7 keys).

## Context

- Module pattern (ADR 0026): `IModuleDbContext` with a static `Schema`, `AddModuleDbContext<TContext>()`, and a `<schema>.__ef_migrations` table. `DatabaseMigrator` finds every context in `AriadnevFeed.Infrastructure` by reflection. `tools/check-migrations.sh` checks every discovered context. See `backend/src/AriadnevFeed.Infrastructure/Persistence/` and `Feed/FeedDbContext.cs`.
- `SchemaOwnershipTests` (`backend/tests/AriadnevFeed.ArchitectureTests/SchemaOwnershipTests.cs:39`) already checks every discovered context, so the new schema is covered automatically. `FeedModuleTests.cs` is the pattern for a module-boundary test.
- Keys are UUID v7, made in the application, with `ValueGeneratedNever()` (DATA-02).
- Writes may use Dapper or Npgsql (ADR 0008). Partitioning is SQL inside the migration (DATA-03).

## Schema (`repositories`)

| Table | Columns (key ones) | Keys and indexes |
|---|---|---|
| `repositories` | `id uuid`, `github_node_id text`, `owner text`, `name text`, `full_name_key text` (lower-case `owner/name`), `description text null`, `primary_language text null`, `topics text[]`, `licence_spdx text null`, `homepage text null`, `is_fork`, `is_archived`, `stars int`, `forks int`, `github_created_at`, `first_tracked_on date`, `last_snapshot_on date null`, `state text` (`active`, `paused`, `excluded`, `gone`), `state_changed_at`, `discovered_via text` (`search`, `archive`, `seed`) | PK `id`; unique `github_node_id`; unique `full_name_key`; index `(state, last_snapshot_on)` |
| `repository_aliases` | `id uuid`, `full_name_key text`, `repository_id uuid`, `retired_at` | PK `id`; unique `full_name_key` |
| `star_snapshots` | `id uuid`, `repository_id uuid`, `snapshot_date date`, `captured_at timestamptz`, `stars int`, `forks int` | Partitioned by `RANGE (snapshot_date)`, monthly; PK `(id, snapshot_date)`; unique `(repository_id, snapshot_date)` |
| `job_runs` | `id uuid`, `job text`, `run_key text`, `started_at`, `heartbeat_at`, `finished_at null`, `outcome text null`, `detail text null` | PK `id`; unique `(job, run_key)` |
| `ranking_runs` | `id uuid`, `period text` (`day`, `week`, `month`), `as_of date`, `baseline_date date`, `eligible_count int`, `computed_at` | PK `id`; unique `(period, as_of)` |
| `ranking_entries` | `id uuid`, `run_id uuid`, `rank int`, `repository_id uuid`, `stars_start int`, `stars_end int`, `gain int`, `growth_ratio numeric null`, `previous_rank int null` | PK `id`; unique `(run_id, rank)`; index `(repository_id, run_id)` |
| `ranking_publications` | `id uuid`, `as_of date`, `periods text[]`, `published_at` | PK `id`; unique `as_of` |

Notes:

- Partition names are `star_snapshots_yYYYYmMM`. The migration creates the parent table and the partitions for the current and next two months. Phase 4 adds a daily "ensure partitions ahead" step, and there is no default partition (ADR 0037). Map the entity in the EF model so the model snapshot knows it. In the migration, replace the generated `CreateTable` with SQL, and note why in a comment.
- A unique index on a partitioned table must include the partition key. `(repository_id, snapshot_date)` does.
- `full_name_key` is the lookup key for `/v1/repositories/{owner}/{name}` (phase 6). GitHub names are case-insensitive.
- `growth_ratio` is null when the stars at window start are below the D7 minimum.

## Cost estimate (to be measured in this phase)

- At D3's cap: 50,000 rows a day, about 18.25 million rows a year (`docs/roadmap/cost-and-limits.md`).
- At about 80 bytes per heap row plus two indexes, expect roughly 2.5-3.5 GB a year. That is inside the research range of 2-5 GB a year. Thinning after 13 months (D13) keeps older years at one row in seven.
- Measure it: in a Testcontainers run, insert 1,000,000 rows over 20 partitions and record `pg_total_relation_size` per partition and for the indexes. Put the figures in the phase report under `plans/261214-2002-repository-growth-rankings/reports/`. Do not commit the measurement as a test.

## Files (backend repo, owned by this phase)

- Create `src/AriadnevFeed.Domain/Repositories/`: `TrackedRepository.cs`, `RepositoryState.cs`, `RankingPeriod.cs` (day 1, week 7, month 30 days), `RepositoryFullName.cs` (validation: owner `^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$`, name `^[A-Za-z0-9._-]{1,100}$`, key normalisation).
- Create `src/AriadnevFeed.Infrastructure/Repositories/`: `RepositoriesDbContext.cs`, `RepositoriesDbContextFactory.cs`, the record classes, `RepositoriesServices.cs` (`AddRepositoriesModule()`), and `Migrations/` with migration `AddRepositoriesSchema`.
- Create `src/AriadnevFeed.Application/Repositories/RepositoriesTelemetry.cs`: ActivitySource and Meter `AriadnevFeed.Repositories`. Instruments are added by later phases. ServiceDefaults already subscribes to `AriadnevFeed.*` (`ServiceDefaultsExtensions.cs:37,42`).
- Create `tests/AriadnevFeed.ArchitectureTests/RepositoriesModuleTests.cs`: Repositories types do not reference `Feed`, `Ingestion` or `Identity` module types, and the reverse holds too.
- Create `tests/AriadnevFeed.Domain.Tests/Repositories/RepositoryFullNameTests.cs`.
- Create `tests/AriadnevFeed.Ingestion.IntegrationTests/Repositories/RepositoriesSchemaTests.cs`: the migration applies, the partitions exist, an insert outside every partition fails loudly, and the unique `(repository_id, snapshot_date)` key holds.
- Modify `src/AriadnevFeed.Ingestion/IngestionHost.cs` (add `AddRepositoriesModule()` next to `AddFeedModule()`, line 23) and `src/AriadnevFeed.Api/Program.cs` (after line 19).

## Steps

1. Branch `feature/repositories-schema` in backend.
2. Write the Domain types and their unit tests.
3. Write the context, the records and the registration. Generate the migration with the pinned `dotnet-ef` from CI, then hand-edit only the `star_snapshots` creation into partition SQL.
4. Write the architecture and schema integration tests.
5. Run the measurement and write the report.
6. Run the checks. Open a PR, and merge into `develop` once CI is green.

## Verification

- `dotnet build` (warnings are errors, BE-05)
- `dotnet test tests/AriadnevFeed.Domain.Tests tests/AriadnevFeed.ArchitectureTests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Ingestion.IntegrationTests --filter FullyQualifiedName~Repositories`
- `bash tools/check-migrations.sh`

## Acceptance criteria

- [ ] `SchemaOwnershipTests` passes with the fifth schema, and `RepositoriesModuleTests` passes.
- [ ] The migration creates a partitioned `star_snapshots` table (checked through `pg_partitioned_table` in the integration test) and the three monthly partitions.
- [ ] `check-migrations.sh` reports no pending model changes.
- [ ] The storage measurement is recorded in the phase report.

## Docs impact

- Workspace `docs/architecture/overview.md` "Modules and schemas": five schemas, and the Repositories module in the diagram. English and Vietnamese, in a workspace PR made in this phase.
- Backend `README.md`: list the module if the README lists modules.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| EF later generates an `AlterTable` that breaks the partitioned table | Medium | High | A comment in the model configuration, and an integration test that the table is still partitioned after all migrations |
| A missing partition makes the sweep fail on the first day of a month | Medium | High | Partitions created two months ahead now, and the phase 4 ensure step plus a failure metric |

## Rollback

The migration's `Down` drops the `repositories` schema. Nothing else reads it yet. Take a backup before applying it anywhere other than locally (DATA-04).
