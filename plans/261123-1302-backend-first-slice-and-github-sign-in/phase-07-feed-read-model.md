---
phase: 7
title: "Phase 7: Feed read model"
status: complete
priority: P1
effort: 1.25d
dependencies: [5]
group: D
repo: backend
branch: feature/feed-read-model
pr_title: "feat(feed): store discovered entries as feed items"
---

# Phase 7: Feed read model

## Overview

Add the `Feed` module: it consumes `ingestion.feed-entry-discovered.v1` from RabbitMQ in the Ingestion host, stores feed items idempotently in the `feed` schema, and exposes application queries for the list and the detail that phase 8 serves over HTTP. This phase also commits the approved RSS source (web.dev Blog), because from here on the event has a consumer. After this phase the write half of the exit path runs end to end.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{backend-architecture,data-and-messaging,api-contract,testing}.md`, ADR 0008, ADR 0019.
- After phase 5: `FeedEntryDiscovered` in `Application/Ingestion/Events` (public contract), `IngestionHost` registers the Ingestion module and polling service, `appsettings.json` has an empty `Ingestion:Sources`.
- After phase 4: `UnitOfWork` covers the inbox insert and the processor's writes in one transaction.
- The Feed module must not read the `ingestion` schema (DATA-01, BE-02). Everything it shows comes from the event payload.
- The approved source is decided in `plan.md` (Decisions from the project lead): web.dev Blog. Nothing in this phase waits for the owner.

## Skills

`ak-cook`, `ak-worktree`, `ak-databases`, `ak-debug`, `ak-test`, `ak-code-review`.

## Domain (`AriadnevFeed.Domain/Feed`)

- `FeedItem`: `Id` (UUID v7 from the application), `SourceId`, `ExternalId`, `Title`, `OriginalUrl`, `Excerpt?`, `Language`, `PublishedAt?`, `ListedAt` (= `PublishedAt` when known and not in the future, else the first `ObservedAt`), `ContentHash`, `ObservedAt` (of the applied version), `CreatedAt`, `UpdatedAt`. Method `ApplyRevision(entry)` updates content only when `ObservedAt` is newer than the stored one and the hash differs, so out-of-order or duplicate events never roll an item back. `ListedAt` never changes after creation, so cursors stay stable.
- `FeedSourceSummary`: `Id` (same ID as the Ingestion source, carried in the event), `Key`, `Name`, `SiteUrl`, `UpdatedAt`; updated from each event.

## Application (`AriadnevFeed.Application/Feed`)

- `FeedEntryDiscoveredProcessor : IIntegrationEventProcessor<FeedEntryDiscovered>`: upsert the source summary, then create or revise the item keyed by `(SourceId, ExternalId)`. Runs inside the inbox unit of work.
- Query `ListFeedItems(FeedItemPosition? After, int Limit)` → `FeedItemPage` (`Items`, `Next` position or null). Keyset order `ListedAt DESC, Id DESC`; reads `Limit + 1` rows to decide whether a next page exists. `Limit` validated 1–50.
- Query `GetFeedItem(Guid Id)` → `FeedItemView?` including the source summary.
- Views are plain records; no HTTP or HAL types here (BE-01).
- Port `IFeedItemReader` implemented in Infrastructure.

## Infrastructure (`AriadnevFeed.Infrastructure/Feed`)

- `FeedDbContext : IModuleDbContext` (schema `feed`), tables `sources` and `items`; unique index `(source_id, external_id)`; index `(listed_at DESC, id DESC)` for the list; foreign key `items.source_id → sources.id`. Migration `CreateFeedSchema` with design-time factory.
- `FeedItemReader`: no-tracking EF Core queries with explicit projection; the keyset predicate written as `(listed_at, id) < (@listedAt, @id)` (raw SQL or Dapper only if EF cannot translate row comparison efficiently; check the generated SQL and the plan with `EXPLAIN` on a seeded test database, and record it in the PR).
- `AddFeedModule(IServiceCollection)` registers the context, reader, queries; `AddFeedConsumer(IServiceCollection)` registers the processor through `AddIntegrationEvent<FeedEntryDiscovered, FeedEntryDiscoveredProcessor>()`. The Ingestion host calls both; the API host (phase 8) calls only `AddFeedModule`.

## Host and configuration

- `src/AriadnevFeed.Ingestion/IngestionHost.cs`: add `AddFeedModule()` and `AddFeedConsumer()`.
- `src/AriadnevFeed.Ingestion/appsettings.json`: add the approved source exactly as decided: `key` `web-dev-blog`, `name` `web.dev Blog`, `feedUrl` `https://web.dev/static/blog/feed.xml`, `siteUrl` `https://web.dev/blog/`, `language` `en`, `pollIntervalMinutes` 60, `approvedOn` `2026-11-23`, `licence` `CC-BY-4.0`, `termsUrl` `https://developers.google.com/site-policies`, `excerptPermitted` true, `excerptMaxLength` 500. Before committing, fetch the feed once and confirm it still answers `200` with RSS items; if the URL or the licence notice on an article page changed, stop and report instead of substituting another source.
- Facts about this feed, checked on 2026-11-23: RSS 2.0, 10 items, about 5 KB, `guid` equals the link (links carry `?hl=en`; keep them as given), `description` is a one-sentence plain-text summary, the server sends `Last-Modified` and no `ETag`, so conditional requests rely on `If-Modified-Since`.
- Metrics (Meter `AriadnevFeed.Feed`): `ariadnevfeed.feed.items_created`, `ariadnevfeed.feed.items_revised`, `ariadnevfeed.feed.revisions_ignored`.

## Files owned

- Create: `src/AriadnevFeed.Domain/Feed/**`, `src/AriadnevFeed.Application/Feed/**`, `src/AriadnevFeed.Infrastructure/Feed/**` (including `Migrations/`)
- Modify: `src/AriadnevFeed.Ingestion/IngestionHost.cs` (two registration lines), `src/AriadnevFeed.Ingestion/appsettings.json` (source entry)
- Create: `tests/AriadnevFeed.Domain.Tests/Feed/**`, `tests/AriadnevFeed.Application.Tests/Feed/**`, `tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/**`
- README section "Feed sources": add the approved source to the table of active sources with its licence, terms link, approval date and who approved it (the project lead under the owner's delegated authority); state that attribution is the source name plus the link to the original page; Vietnamese copy

Phase 6 may still be running: do not touch `src/AriadnevFeed.Api/**`, AppHost, `Identity` folders or `Directory.Packages.props` (this phase needs no new package).

## Implementation steps

1. Worktree from backend `develop` with phase 5 merged; branch `feature/feed-read-model`.
2. Domain tests and code; application tests; infrastructure and migration (`--context FeedDbContext --output-dir Feed/Migrations`).
3. Processor registration in the Ingestion host.
4. End-to-end integration test (below).
5. Add the approved source (after the one-time check above); `aspire run`; confirm rows in `feed.items` with `psql` through the Aspire-provided connection, and one trace from `poll feed source` to `process platform.events` in Grafana Tempo (Aspire dashboard links to Grafana on the `otel-lgtm` resource). Save the trace ID for phase 10.
6. README update in both languages; validation; `ak-code-review`; hand over.

## Tests

| Layer | Test |
|---|---|
| Unit (`Domain.Tests/Feed`) | `ListedAt` rules (future dates, missing dates); `ApplyRevision` ignores older or identical revisions and applies newer changed ones |
| Unit (`Application.Tests/Feed`) | Limit validation; next-position calculation from `Limit + 1` rows |
| Integration (`Ingestion.IntegrationTests/Feed`) | **Exit path test:** a fixture RSS server (reuse phase 5's fixture server helper) → `SourcePollingService` → outbox → RabbitMQ → `FeedEntryDiscoveredProcessor` → `feed.items`, all in the real Ingestion host with real Postgres and RabbitMQ; asserts one item per entry, exactly once, and that the processing span shares the poll span's trace ID |
| Same | Redelivering the same message (publish a copy with the same message ID) leaves one item and one inbox row |
| Same | A revised entry updates title and excerpt and keeps `Id` and `ListedAt`; an older revision arriving later is ignored |
| Same | `ListFeedItems` pages through 45 items with limit 20 in exact order with no duplicates or gaps while new items are inserted at the head between page reads |
| Architecture | Feed context maps only schema `feed`; Feed module code does not reference Ingestion module internals (only the public event type) |

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/feed-read-model`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(feed): store discovered entries as feed items` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
DOTNET_EF=.local/ef/dotnet-ef bash tools/check-migrations.sh
dotnet test --project tests/AriadnevFeed.Domain.Tests
dotnet test --project tests/AriadnevFeed.Application.Tests
dotnet test --project tests/AriadnevFeed.Ingestion.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
dotnet test --solution AriadnevFeed.slnx
git diff --exit-code -- api/openapi/v1.json
bash tools/check-packages.sh && bash tools/check-licences.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): green locally and in CI; README in both languages; PR body records the approved source, the `EXPLAIN` result for the list query, and the local trace ID.

## Risks

| Risk | Mitigation |
|---|---|
| A source deletes and re-adds an entry with a new GUID | Shows as a new item; acceptable for RSS; documented |
| Keyset SQL not translated efficiently | `EXPLAIN` check; raw SQL fallback |
| Phase 6 merges first and conflicts on nothing in this phase's files | File ownership is disjoint by design |

## Rollback

Revert the squash commit. Back up first (DATA-04); the `CreateFeedSchema` migration `Down` drops the `feed` tables. After a revert, events of type `ingestion.feed-entry-discovered.v1` would be dead-lettered as unknown, so also empty `Ingestion:Sources` in the same revert.
