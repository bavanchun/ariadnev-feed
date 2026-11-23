---
phase: 5
title: "Phase 5: RSS ingestion into the outbox"
status: complete
priority: P1
effort: 2d
dependencies: [4]
group: C
repo: backend
branch: feature/rss-ingestion
pr_title: "feat(ingestion): poll approved RSS sources into the outbox"
---

# Phase 5: RSS ingestion into the outbox

## Overview

Add the `Ingestion` module: a list of approved RSS or Atom sources, each with its recorded permission, a polite poller in the Ingestion host, a parser, and a transactional command that records which entries were seen and enqueues one `FeedEntryDiscovered` integration event per new or changed entry. This is the producer half of the exit path "RSS item → outbox → RabbitMQ → Ingestion → PostgreSQL". Phase 7 builds the consumer half.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{backend-architecture,data-and-messaging,security,observability,testing,dependencies-and-licences}.md`, ADR 0007, ADR 0019 (source eligibility: keep metadata, a permitted excerpt and the original link; original language preserved).
- After phase 4: `AddModuleDbContext<T>()`, `IModuleDbContext`, `UnitOfWork`, `DatabaseMigrator`, `ModuleDbContextFactory<T>`.
- The approved source (web.dev Blog, decided in `plan.md`) is not committed in this phase. The committed source entry lands in phase 7 together with the consumer: until a processor for `ingestion.feed-entry-discovered.v1` exists, the inbox would dead-letter that event type as unknown, so this phase ships with an empty `Ingestion:Sources` list and tests use their own configuration.
- Module naming: the module is `Ingestion` (namespace `AriadnevFeed.*.Ingestion`), the host is also called Ingestion. Keep them apart: module code lives in the three layers; the host only registers it.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (System.ServiceModel.Syndication 10.x for RSS 2.0 and Atom 1.0, AngleSharp text extraction, `IHttpClientFactory` limits, `XmlReaderSettings` hardening), `ak-security`, `ak-databases`, `ak-debug`, `ak-test`, `ak-code-review`.

## Packages

Verify current version and licence with `ak-docs-seeker` before pinning; both tiers must pass CORE-01 and `tools/check-licences.sh`.

| Package | Purpose | Expected licence |
|---|---|---|
| `System.ServiceModel.Syndication` (10.0.x band; 10.0.15 on NuGet on 2026-11-23, never 11.x, ADR 0005) | Parse RSS 2.0 and Atom 1.0 | MIT |
| `AngleSharp` (1.10.5 on NuGet on 2026-11-23) | Reduce HTML descriptions to plain text without regex parsing | MIT |
| `Microsoft.Extensions.Http` (10.0.x, only if not already transitive) | Typed `HttpClient` | MIT |

## Domain (`AriadnevFeed.Domain/Ingestion`)

- `FeedSource`: `Id` (UUID v7), `Key` (kebab-case, unique, from configuration), `Name`, `FeedUrl` (absolute http or https), `SiteUrl`, `Language` (`vi` or `en`), `PollInterval` (15 min to 24 h), `Enabled`, `ETag`, `LastModified`, `NextFetchAt`, `ConsecutiveFailures`. Methods: `ScheduleAfterSuccess(now)`, `ScheduleAfterFailure(now)` with backoff `min(interval × 2^failures, 6 h)`, `UpdateValidators(etag, lastModified)`.
- `SourceEntry` value: `ExternalId` (RSS `guid`, Atom `id`, else the link, else SHA-256 of title + published), `Title` (trimmed, 1–500 chars), `OriginalUrl` (absolute http or https), `Excerpt` (plain text, ≤ 500 chars, cut at a word boundary with an ellipsis), `Language`, `PublishedAt` (nullable; a date more than 1 hour in the future is treated as unknown), `ContentHash` (SHA-256 of the normalised title, URL, excerpt and published time).
- Invalid entries (no title, no usable link) are skipped and counted; one bad entry never fails the batch.

## Application (`AriadnevFeed.Application/Ingestion`)

- Ports: `IFeedFetcher` (conditional GET returning `NotModified` or a body stream plus validators), `IFeedParser` (stream → `SourceEntry` list), `IFeedSourceStore` (claim due sources, load, save), `ISeenEntryStore`.
- Command `SyncConfiguredSources(IReadOnlyList<ConfiguredSource>)`: upserts sources by `Key`, disables sources missing from configuration (never deletes them).
- Command `RecordFetchedEntries(SourceId, entries, etag, lastModified, fetchedAt)`: inside the unit of work, for each entry whose `(source_id, external_id)` is unseen or whose `ContentHash` changed, upsert `ingestion.seen_entries` and `IOutbox.Enqueue(new FeedEntryDiscovered(...))`; then schedule the source after success.
- Command `RecordFetchFailure(SourceId, failureKind, fetchedAt)`: schedules the backoff; failure kind is an enum (timeout, HTTP status, too large, parse error), never a raw message with URLs or bodies.
- Integration event `FeedEntryDiscovered` (`Name => "ingestion.feed-entry-discovered.v1"`), public in `Application/Ingestion/Events`: `SourceId`, `SourceKey`, `SourceName`, `SourceSiteUrl`, `ExternalId`, `Title`, `OriginalUrl`, `Excerpt`, `Language`, `PublishedAt`, `ContentHash`, `ObservedAt`. It is the module's public contract; phase 7 consumes it. Version suffix in the name; a breaking change means a `v2` event, never field reuse (DATA-06 spirit).
- Register with `AddCommand<...>` so validation and transaction decorators apply.

## Infrastructure (`AriadnevFeed.Infrastructure/Ingestion`)

- `IngestionDbContext : IModuleDbContext` (schema `ingestion`), tables `sources` (unique `key`, index on `next_fetch_at` where `enabled`) and `seen_entries` (primary key `(source_id, external_id)`, `content_hash`, `first_seen_at`, `last_seen_at`). Snake_case columns. UUID v7 keys generated in the application (DATA-02). Migration `CreateIngestionSchema` with design-time factory.
- `FeedSourceStore.ClaimDueAsync(now, batch)`: `SELECT ... WHERE enabled AND next_fetch_at <= now ORDER BY next_fetch_at LIMIT n FOR UPDATE SKIP LOCKED` inside a short transaction that also pushes `next_fetch_at` forward by the fetch timeout, so two Ingestion instances never fetch the same source at once.
- `HttpFeedFetcher` (typed `HttpClient`): `User-Agent: AriadnevFeed/<assembly version> (+https://feed.ariadnev.com)`; `If-None-Match` and `If-Modified-Since` from stored validators; connect timeout 5 s, total timeout 20 s; at most 3 redirects, http or https only; response limit 2 MiB enforced while reading, counted on the decompressed bytes (`Content-Length` checked first, stream counted after), so a compressed response cannot expand past the limit; accepts `application/rss+xml`, `application/atom+xml`, `application/xml`, `text/xml`.
- **Address guard.** Source URLs come from committed configuration, not from users, but a source's server chooses where a redirect goes. The handler's connect callback therefore resolves the host and refuses loopback, private, link-local and unique-local addresses (IPv4 and IPv6) for the first request and for every redirect hop. Option `IngestionOptions.AllowPrivateAddresses` turns the guard off; it defaults to `false`, tests that serve fixtures on loopback set it, and start-up fails when it is `true` outside the Development environment. This applies the SEC-03 limits to the one outbound fetch the backend makes.
- `SyndicationFeedParser`: `XmlReader` with `DtdProcessing.Prohibit`, `XmlResolver = null`, `MaxCharactersInDocument` 4 Mi; `SyndicationFeed.Load`; HTML descriptions reduced to text with AngleSharp, whitespace collapsed; item `language` overrides the source language only when it is `vi` or `en`.
- `AddIngestionModule(IServiceCollection, IConfiguration)`: context, stores, fetcher, parser, commands, options `IngestionOptions` (`Sources`, `PollTick` default 30 s, `BatchSize` default 4).

## Host (`AriadnevFeed.Ingestion`)

- `SourcePollingService : BackgroundService` registered in `IngestionHost.Build`: on start dispatch `SyncConfiguredSources` from configuration; then every `PollTick` claim due sources and, per source, fetch outside any database transaction, parse, and dispatch `RecordFetchedEntries` or `RecordFetchFailure`. Each source poll runs in an activity `poll feed source` (internal span, attributes `ariadnevfeed.source.key`, entry counts) from ActivitySource `AriadnevFeed.Ingestion`, so the outbox stores this trace context (phase 1) and the whole path shares one trace.
- Metrics (Meter `AriadnevFeed.Ingestion`): `ariadnevfeed.ingestion.fetches` (tag `outcome`: updated, not_modified, failed), `ariadnevfeed.ingestion.entries_discovered`, `ariadnevfeed.ingestion.entries_skipped`.
- `appsettings.json`: an empty `Ingestion:Sources` array and the option defaults. The entry shape is `key`, `name`, `feedUrl`, `siteUrl`, `language`, `pollIntervalMinutes`, `approvedOn`, `licence` (an SPDX identifier, or `terms` when the permission comes from written terms), `termsUrl`, `excerptPermitted`, `excerptMaxLength` (default 500). A source with `excerptPermitted: false` stores no excerpt. An entry without `approvedOn`, `licence` or `termsUrl` fails configuration validation at start-up, so no source runs without its recorded permission (ADR 0019). Phase 7 adds the approved entry.

## Files owned

- Create: `src/AriadnevFeed.Domain/Ingestion/**`, `src/AriadnevFeed.Application/Ingestion/**`, `src/AriadnevFeed.Infrastructure/Ingestion/**` (including `Migrations/`)
- Modify: `src/AriadnevFeed.Ingestion/IngestionHost.cs` (register module and polling service), `src/AriadnevFeed.Ingestion/appsettings.json`, new `src/AriadnevFeed.Ingestion/SourcePollingService.cs`
- Modify: `Directory.Packages.props`, affected `packages.lock.json`, project files of Application or Infrastructure for new packages
- Create: `tests/AriadnevFeed.Domain.Tests/Ingestion/**`, `tests/AriadnevFeed.Application.Tests/Ingestion/**`, `tests/AriadnevFeed.Ingestion.IntegrationTests/Ingestion/**`, `tests/AriadnevFeed.Ingestion.IntegrationTests/Fixtures/rss/**`
- README section "Feed sources" (how to add a source: recorded approval, configuration fields, licence and terms link, the address guard) and its Vietnamese copy

Phase 6 runs in parallel: do not touch `src/AriadnevFeed.Api/**`, `AppHost`, or any `Identity` folder. If `Directory.Packages.props` conflicts at merge time, the git agent rebases and re-runs `dotnet restore --force-evaluate`.

## Implementation steps

1. Worktree from backend `develop` with phase 4 merged; branch `feature/rss-ingestion`.
2. `ak-docs-seeker` for the packages; pin; restore; licence and package checks.
3. Domain tests and code; application tests and handlers; infrastructure and migration (`.local/ef/dotnet-ef migrations add CreateIngestionSchema --project src/AriadnevFeed.Infrastructure --context IngestionDbContext --output-dir Ingestion/Migrations`).
4. Fetcher and parser with integration tests against a real local HTTP server.
5. Polling service and host registration; end-to-end integration test.
6. Run `aspire run` with a local source supplied through an environment override (`Ingestion__Sources__0__...`, plus `Ingestion__AllowPrivateAddresses=true`, which is accepted only in Development) pointing at a fixture served locally, and watch one poll in the dashboard traces. Do not commit that override.
7. README "Feed sources" in both languages. Validation, `ak-security` (XML and HTTP hardening), `ak-code-review`, hand over.

## Tests

| Layer | Test |
|---|---|
| Unit (`Domain.Tests`) | External ID fallback order; title and excerpt limits; word-boundary cut; future date treated as unknown; content hash changes only when normalised content changes; backoff schedule and cap |
| Unit (`Application.Tests`) | `RecordFetchedEntries` enqueues only unseen or changed entries (in-memory port implementations written as real classes in the test project, not mocking frameworks, are acceptable here because the unit layer has no database by design); `SyncConfiguredSources` disables removed sources |
| Integration (`Ingestion.IntegrationTests/Ingestion`) | A Kestrel server started by the test serves fixture RSS 2.0 and Atom documents. Fixtures are sample documents written for the tests (not production data) and stored under `Fixtures/rss/`. Tests: first poll stores seen entries and one outbox row per entry in one transaction; second poll with `304` enqueues nothing; changed entry enqueues one event; `ETag` and `Last-Modified` sent back; a 3 MiB body fails as too large; a small compressed body that expands past 2 MiB fails as too large; with the address guard on, a source on loopback and a redirect to a loopback address are both refused and counted as failures; a DTD in the document is rejected; a 500 response schedules backoff; two concurrent claimers never claim the same source; the outbox row is published and delivered with type `ingestion.feed-entry-discovered.v1` to a processor registered by the test (a real `IIntegrationEventProcessor<FeedEntryDiscovered>` in the test project that records deliveries in a test table, as `MessagingTests` does), and the delivery carries the poll span's trace ID |
| Architecture | Existing rules plus schema ownership from phase 4 cover the new context automatically |

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/rss-ingestion`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(ingestion): poll approved RSS sources into the outbox` into `develop`, waits for CI and squash-merges.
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

Done (CORE-12): green locally and in CI; README updated in both languages; `Ingestion:Sources` committed empty.

## Risks

| Risk | Mitigation |
|---|---|
| A feed publishes hundreds of items on the first poll | Each entry is one small event; the publisher drains at its own pace; batch size per poll is bounded by the feed itself; document in README |
| Feeds with broken encodings or HTML in titles | Parser normalises; invalid entries are skipped and counted, never fail the batch |
| The approved source changes its terms | `Enabled: false` in configuration stops polling without deleting data |
| Excerpt length exceeds what the source permits | The limit is per source in configuration with a default of 500 and `excerptPermitted` switch |

## Rollback

Revert the squash commit. Back up first (DATA-04), then the migration `Down` drops the `ingestion` schema tables. Outbox rows already published stay as history; unpublished ones for this event type would dead-letter in the consumer after rollback, so drain the outbox before reverting.
