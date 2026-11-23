---
phase: 4
title: "Phase 4: Module databases and shared transactions"
status: complete
priority: P1
effort: 1.5d
dependencies: [1, 3]
group: B
repo: backend
branch: feature/module-databases-and-shared-transactions
pr_title: "feat(platform): share one transaction across module databases"
---

# Phase 4: Module databases and shared transactions

## Overview

Stage 1A adds three modules with their own PostgreSQL schemas: `ingestion`, `feed` and `identity` (DATA-01). Each module owns a `DbContext` that maps only its schema. Two invariants must still hold:

- A state change and its outbox row commit in one transaction (DATA-05), although the state lives in a module schema and the outbox in `platform`.
- An inbox record and the consumer's effect commit in one transaction, although the effect lives in a module schema.

This phase builds the mechanism once, proves it with tests, makes migrations run for every module context in a fixed order, and updates CI so the model-versus-migration check covers every context. It also adds the CI job timeouts from issue #12 in the same approved workflow edit.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{data-and-messaging,backend-architecture,testing,git-workflow}.md`, ADR 0006, ADR 0008.
- Issue: `gh issue view 12 -R bavanchun/ariadnev-feed-backend`.
- Current code: `Infrastructure/Platform/{CommandTransaction,PlatformServices,PlatformDbContextFactory,InboxConsumer,Outbox}.cs` (after phases 1 and 3), `src/AriadnevFeed.Ingestion/Program.cs` (`--migrate` migrates only `PlatformDbContext`), `tests/Support/PlatformContainers.cs` (migrates only `PlatformDbContext` after a `pg_dump` backup), `tests/AriadnevFeed.ArchitectureTests/LayerTests.cs`, `.github/workflows/ci.yml` (one `has-pending-model-changes` call without `--context`; no `timeout-minutes`).
- `has-pending-model-changes` without `--context` fails once a second `DbContext` exists, so this phase must land before phases 5–7.
- The agreement to edit `ci.yml` is recorded in the plan ("CI edit for issue #12" under Decisions from the project lead); the PR body quotes it. No further question is needed. The edit is limited to the two changes under "CI change" below.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (EF Core 10 `UseTransaction`/`UseTransactionAsync` with a shared `DbConnection`, `NpgsqlDataSource` and scoped connections, `dotnet ef dbcontext list --json`), `ak-databases`, `ak-debug`, `ak-test`, `ak-code-review`.

## Design

```text
scope ──> ModuleConnection (scoped, one NpgsqlConnection from the NpgsqlDataSource, opened lazily)
            │
            ├── PlatformDbContext   (schema platform: outbox, inbox)
            ├── IngestionDbContext  (schema ingestion)   added in phase 5
            ├── FeedDbContext       (schema feed)        added in phase 7
            └── IdentityDbContext   (schema identity)    added in phase 6
UnitOfWork (scoped): begins one NpgsqlTransaction on ModuleConnection, enlists every module
context resolved in the scope with Database.UseTransactionAsync, SaveChanges on each, commits.
```

1. **`ModuleConnection`**: a scoped wrapper owning one `NpgsqlConnection` from the singleton `NpgsqlDataSource`. Every module context registered through `AddModuleDbContext<TContext>()` is configured with `UseNpgsql(connection)` from it, and its migrations history table lives in its own schema (`__ef_migrations`), as `PlatformDbContext` does today.
2. **`IModuleDbContext`**: marker interface with `static abstract string Schema`. All module contexts implement it; `PlatformDbContext` too.
3. **`UnitOfWork`** replaces the body of `CommandTransaction`: begin a transaction on the shared connection, call `UseTransactionAsync` on each module context resolved in the scope (`IEnumerable<IModuleDbContext>` registered by `AddModuleDbContext`), run the action, `SaveChangesAsync` on each context with changes, commit; on failure clear every change tracker and roll back. `Outbox.Enqueue` checks that a unit of work is active instead of `PlatformDbContext.Database.CurrentTransaction`.
4. **Inbox**: `InboxConsumer` runs the inbox insert and the handler through the same `UnitOfWork`, so a module processor's writes and the inbox row commit together.
5. **Migrations**: `DatabaseMigrator` discovers every `IModuleDbContext` type in the Infrastructure assembly by reflection, migrates `platform` first and the others by schema name, inside one scope. It builds each context itself from the `NpgsqlDataSource` with the same options the design-time factory uses, and never resolves a module context from the service provider: the Ingestion host runs `--migrate` for every schema, including modules it does not load (BE-02), such as Identity. `Ingestion --migrate` and `tests/Support/PlatformContainers` call it, so later phases add a context without editing either. The existing backup before migration stays (DATA-04).
6. **Design-time factories**: one generic `ModuleDbContextFactory<TContext>` base so each new context adds a three-line factory; `PlatformDbContextFactory` moves onto it.
7. **CI script** `tools/check-migrations.sh`: lists contexts with `dotnet ef dbcontext list --json` and runs `has-pending-model-changes --context <name>` for each; fails if the list is empty or any context has pending changes.

## Requirements

- Module contexts never map a table outside their own schema (architecture test below).
- No module context maps `platform.outbox_messages` or `platform.inbox_messages`; only `PlatformDbContext` does, and only the Platform module writes them, through `IOutbox` and the inbox consumer.
- `PlatformServices.AddPlatform` registers `ModuleConnection`, `UnitOfWork`, `DatabaseMigrator`, and `PlatformDbContext` through `AddModuleDbContext`.
- No behaviour change for existing tests; they must pass unchanged except where they reference `CommandTransaction` internals.
- Module contexts are registered without a retrying execution strategy: the unit of work owns the transaction, and a retrying strategy rejects user-started transactions. Keep it that way in later phases.

## Files owned

- Modify: `src/AriadnevFeed.Infrastructure/Platform/{CommandTransaction,PlatformServices,PlatformDbContext,PlatformDbContextFactory,InboxConsumer,Outbox}.cs`
- Create: `src/AriadnevFeed.Infrastructure/Persistence/{ModuleConnection,IModuleDbContext,UnitOfWork,ModuleDbContextRegistration,ModuleDbContextFactory,DatabaseMigrator}.cs`
- Modify: `src/AriadnevFeed.Ingestion/Program.cs`, `tests/Support/PlatformContainers.cs`, `tests/AriadnevFeed.ArchitectureTests/LayerTests.cs` (and a new `SchemaOwnershipTests.cs`)
- Create: `tools/check-migrations.sh`; new integration tests in `tests/AriadnevFeed.Ingestion.IntegrationTests/SharedTransactionTests.cs`
- Modify: `.github/workflows/ci.yml` (agreement recorded in `plan.md`), README "Verify" and its Vietnamese copy

## CI change (agreement recorded in the plan, CORE-16)

1. Replace the inline `has-pending-model-changes` step with `bash tools/check-migrations.sh` after installing `dotnet-ef` 10.0.15 to `$RUNNER_TEMP/ef` (same install as today; the script takes the tool path from `DOTNET_EF`).
2. Add `timeout-minutes` to every job in line with the other repos (read workspace, frontend and infra workflows first and match their values; expected: `policy` inherits from the reusable workflow, `build` 20, `integration` 30, `contract` 20, `licences` 15, `required` 5). Fixes #12.
3. Keep job names, `needs`, the `policy` job SHA and the `required` gate unchanged. Run `actionlint` and `zizmor` locally on the edited file.

## Implementation steps

1. Copy the recorded agreement line for the `ci.yml` edit from `plan.md` into the PR body draft.
2. Worktree and branch from backend `develop` with phases 1 and 3 merged.
3. Write the tests below; see them fail.
4. Implement `ModuleConnection`, `IModuleDbContext`, `AddModuleDbContext`, `UnitOfWork`; port `CommandTransaction` and `InboxConsumer`.
5. Implement `DatabaseMigrator` and switch `Program.cs` and `PlatformContainers`.
6. Write `tools/check-migrations.sh` (shellcheck clean) and the CI change.
7. Update README "Verify" (new script, per-context migrations command `dotnet ef migrations add <Name> --context <Context>`). Mirror in Vietnamese.
8. Validation, `ak-code-review`, hand over.

## Tests

| Project | Test |
|---|---|
| `Ingestion.IntegrationTests/SharedTransactionTests` | A test-only module context (declared in the test project, schema `test_module`) and an outbox event commit together; a thrown exception after both writes leaves neither; an inbox delivery whose processor writes to the test module context commits both rows once and nothing when the processor throws |
| Same | `DatabaseMigrator` applies every discovered context; a second run is a no-op |
| `ArchitectureTests/SchemaOwnershipTests` | For every `IModuleDbContext` in Infrastructure, every entity type's schema equals the context's `Schema`; no context except `PlatformDbContext` maps an entity named like the outbox or inbox |
| `ArchitectureTests` | Existing layer, proto and module-internals tests stay green |

The test-only module context lives in the test project and creates its schema and table with SQL in the test setup, as `MessagingTests` does today with `platform.test_state`, so production code holds no test schema (CORE-10). The migrator test asserts discovery against the Infrastructure assembly only.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/module-databases-and-shared-transactions`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(platform): share one transaction across module databases` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
[ -x .local/ef/dotnet-ef ] || dotnet tool install dotnet-ef --version 10.0.15 --tool-path .local/ef
DOTNET_EF=.local/ef/dotnet-ef bash tools/check-migrations.sh
shellcheck tools/check-migrations.sh
actionlint .github/workflows/ci.yml
zizmor .github/workflows/ci.yml
dotnet test --solution AriadnevFeed.slnx
git diff --exit-code -- api/openapi/v1.json
bash tools/check-packages.sh && bash tools/check-licences.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): green locally; CI green including the new script step; README updated in both languages; PR body `Fixes #12` and the recorded agreement to the workflow change quoted.

## Risks

| Risk | Mitigation |
|---|---|
| EF Core rejects a transaction started on the connection outside the context | Use `UseTransactionAsync` with the `NpgsqlTransaction`; proven by the commit and rollback tests before merge |
| A scoped connection held open for long-running background loops | Background services create a scope per unit of work (as the outbox publisher does today) |
| Reflection discovery picks up the test-only context in production | Discovery scans the Infrastructure assembly only; tests pass their own assembly explicitly |

## Rollback

Revert the squash commit; no schema change in this phase. If the CI change misbehaves, revert it in its own PR with the project lead's agreement.
