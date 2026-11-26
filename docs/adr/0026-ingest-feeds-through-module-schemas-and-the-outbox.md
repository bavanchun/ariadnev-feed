# 0026 Ingest feeds through module schemas and the outbox

## Status

Accepted on 2026-11-23 (approved by the project lead under the owner's delegated authority).

## Context

Stage 0 established the shared Clean Architecture layers (ADR 0006), the in-house dispatcher, transactional outbox and inbox consumer (ADR 0007), PostgreSQL with EF Core (ADR 0008), RabbitMQ and Grafana OTEL LGTM (ADR 0009, ADR 0012), and the source-eligibility policy (ADR 0019).

Stage 1A introduces the first product vertical slice: polling approved RSS/Atom sources, publishing discovered entries reliably through PostgreSQL and RabbitMQ, projecting them into a read model, and serving that read model over the HAL-FORMS API. To keep module boundaries enforceable while sharing one PostgreSQL database (DATA-01), state changes and outbox/inbox writes must commit atomically across module `DbContext`s, outbound HTTP fetching must defend against SSRF and oversized responses (SEC-03), messaging must survive poison payloads and broker failures with distributed trace continuity (DATA-05, OBS-04), and every feed source must carry recorded permission before polling starts (ADR 0019).

## Decision

### 1. Per-module PostgreSQL schemas and shared unit of work

- Keep one PostgreSQL database (`platform`) with four module-owned schemas: `platform` (`PlatformDbContext`), `ingestion` (`IngestionDbContext`), `feed` (`FeedDbContext`), and `identity` (`IdentityDbContext`). Each context implements `IModuleDbContext`, maps tables exclusively within its own schema, uses its own migration history table (`<schema>.__ef_migrations`), and uses application-generated UUID v7 primary keys (`ValueGeneratedNever()`).
- Share one scoped `NpgsqlConnection` (`ModuleConnection`) across all registered `IModuleDbContext` instances (`AddModuleDbContext<TContext>()`). `UnitOfWork` opens one `NpgsqlTransaction`, enlists every resolved module context via `Database.UseTransactionAsync`, saves changed contexts, and commits or rolls back atomically.
- `DatabaseMigrator` discovers every `IModuleDbContext` in `AriadnevFeed.Infrastructure` by reflection and migrates `platform` first, then remaining schemas alphabetically. `tools/check-migrations.sh` checks every discovered context in CI.
- `SchemaOwnershipTests` and `FeedModuleTests` enforce schema isolation, restrict outbox/inbox tables to `PlatformDbContext`, and ensure the `Feed` module depends on `Ingestion` solely through the `FeedEntryDiscovered` integration event.

### 2. Event-driven Feed read model

- `Feed` owns `feed.sources` and `feed.items` with a unique index on `(source_id, external_id)` and a descending keyset index on `(listed_at DESC, id DESC)` (`IX_items_listed_at_id`). PostgreSQL 18 `EXPLAIN` against 600 seeded rows confirmed `Index Scan using "IX_items_listed_at_id"` for keyset pagination.
- `FeedEntryDiscoveredProcessor` consumes `ingestion.feed-entry-discovered.v1` inside the inbox unit of work, writing directly through `FeedDbContext`/`IFeedStore`. New items receive a UUID v7 ID and immutable `listed_at`; changed content revisions update fields only when newer (`observed_at`), and older or unchanged revisions are ignored.

### 3. Poll-and-record ingestion design

- `SourcePollingService` claims due sources atomically with `FOR UPDATE SKIP LOCKED` (`FeedSourceStore`) using a batch claim lease of `FetchTimeout * BatchSize` so concurrent pollers never double-claim a source and later items in a claimed batch cannot expire while earlier items are still polling.
- HTTP fetching runs strictly outside any database transaction. `HttpFeedFetcher` sends `User-Agent: AriadnevFeed/<version> (+https://feed.ariadnev.com)` plus conditional GET headers (`If-None-Match`, `If-Modified-Since`) from stored validators.
- Outbound fetch limits: 5-second connect timeout, 20-second total fetch timeout, at most 3 `http`/`https` redirects (`AllowAutoRedirect = false` with manual validation per hop), 2 MiB maximum decompressed response size, XML DTD processing prohibited (`DtdProcessing.Prohibit`, `XmlResolver = null`), AngleSharp plain-text HTML stripping for excerpts, and shared `FeedEntryLimits` across Ingestion and Feed (entries whose resolved `OriginalUrl` exceeds 2048 characters are skipped and counted; `ExternalId` values exceeding 1024 characters are hashed to `sha256:<64-lowercase-hex>`).
- `RecordFetchedEntriesHandler` writes `ingestion.seen_entries`, updates source validators/schedule, and enqueues `ingestion.feed-entry-discovered.v1` rows into `platform.outbox_messages` in a single `UnitOfWork` transaction. Invalid entries are skipped and counted (`ariadnevfeed.ingestion.entries_skipped`).
- Failed fetches—including HTTP body-read resets and decompression errors (`IOException` and `InvalidDataException`, classified as `FetchFailureKind.Transport`)—record exponential backoff `min(pollInterval * 2^consecutiveFailures, 6 hours)` (`RecordFetchFailureHandler`). Unexpected polling exceptions in `SourcePollingService.PollSourceAsync` also dispatch a guarded `RecordFetchFailure` (`FetchFailureKind.Transport`) so a database outage while recording backoff cannot crash the polling loop.

### 4. SSRF address guard

- `HttpFeedFetcher`'s `SocketsHttpHandler` sets `UseProxy = false` so outbound feed fetches connect directly and ignore environment proxy variables (`HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`) rather than bypassing `AddressGuard`. Routing feed traffic through an egress proxy later requires an ADR because address validation would move to the proxy.
- `AddressGuard` attaches to `SocketsHttpHandler.ConnectCallback` and resolves target addresses on the initial request and every redirect hop. When `Ingestion:AllowPrivateAddresses` is `false` (default), it validates that every resolved IPv4/IPv6 address is public (rejecting loopback, RFC 1918 private, CGNAT, link-local, unique-local, multicast, documentation/reserved ranges, the deprecated 6to4 relay range `192.88.99.0/24`, and IPv4-mapped/6to4/NAT64 non-public addresses) before attempting any socket connection.
- After confirming every resolved address is public, `AddressGuard` connects using RFC 8305 Happy Eyeballs (interleaving address families with a 250 ms stagger) so dual-stack feeds succeed on hosts with unreachable IPv6 routes without weakening the SSRF guard.
- `IngestionOptionsValidator` fails startup if `Ingestion:AllowPrivateAddresses` is set to `true` outside the `Development` environment.

### 5. Outbox parking, inbox retries, dead-lettering, and trace propagation

- **Outbox retry and parking**: `OutboxPublisher` polls pending unparked rows (`WHERE published_at IS NULL AND parked_at IS NULL` and `next_attempt_at IS NULL OR next_attempt_at <= now`) with `FOR UPDATE SKIP LOCKED` and publishes with RabbitMQ publisher confirms (`mandatory: true`). Failures increment `attempts`, record the exception type and message (truncated to 500 characters; never the payload) in `last_error`, and schedule exponential backoff `min(2^attempts seconds, 5 minutes)`. After `10` failed attempts, `parked_at` is set (indexed by `IX_outbox_messages_parked_at`) so later rows continue publishing.
- **Inbox retry and dead-lettering**: `InboxConsumer` declares `platform.events.retry` (`x-message-ttl` 30000 ms, dead-lettering back to `platform.events`) without altering existing `platform.events` queue arguments. Poison messages (unrecognised envelope, unknown event name, `JsonException`, or `InvalidDataException`) are nacked (`requeue: false`) directly to `platform.events.dead` on first delivery. Transient failures are republished with publisher confirms to `platform.events.retry` with `x-delivery-attempt` incremented from `1` (stripping broker `x-death` headers) before acknowledging the original; on attempt `5`, the message is dead-lettered to `platform.events.dead`. When `x-death` history shows a message was dead-lettered or replayed from `platform.events.dead`, the attempt counter resets so replayed messages receive the full retry budget. `BasicAckAsync` runs outside the handler `try/catch` so acknowledgement failures never trigger duplicate retry republishes.
- **W3C trace propagation**: `Outbox.Enqueue` captures `Activity.Current` into `trace_parent` and `trace_state` on `platform.outbox_messages`. Inspection of `RabbitMQ.Client` 7.2.2 showed its built-in `RabbitMQ.Client.Publisher` / `Subscriber` sources cannot restore a persisted outbox `ActivityContext` and emit `publish`/`deliver` with `messaging.destination.name = "amq.default"`. Therefore, `ServiceDefaultsExtensions` subscribes to `AriadnevFeed.*` (without `RabbitMQ.Client.*`), and `AriadnevFeed.Platform.Messaging` emits `send platform.events` (Producer) and `process platform.events` (Consumer) with W3C `traceparent`/`tracestate` propagation in message headers, linking `poll feed source` -> `send platform.events` -> `process platform.events` -> Npgsql `feed.items` writes in one distributed trace.

### 6. Mandatory source approval and first approved source

- Every configured source under `Ingestion:Sources` must supply `approvedOn` (`YYYY-MM-DD`), `licence` (SPDX identifier or `terms`), and `termsUrl`. `IngestionOptionsValidator` rejects startup if any approval field is missing.
- **web.dev Blog** (`key: web-dev-blog`, feed `https://web.dev/static/blog/feed.xml`, site `https://web.dev/blog/`, language `en`, poll interval 60 minutes, excerpt up to 500 characters, `CC-BY-4.0`, terms `https://developers.google.com/site-policies`) is approved as the first source on 2026-11-23 by the project lead under the owner's delegated authority because it publishes an explicit developer-relevant RSS 2.0 feed with plain-text summaries and Creative Commons Attribution 4.0 licensing permitting storage and display of title, link, date, and excerpt with attribution (source name and link to the original article).

## Consequences

- Adding a new module requires implementing `IModuleDbContext`, registering it with `AddModuleDbContext<TContext>()`, and generating migrations under its own schema; `DatabaseMigrator`, `tools/check-migrations.sh`, and `SchemaOwnershipTests` pick it up automatically.
- Changing `Messaging:InboxRetryDelay` after `platform.events.retry` exists requires draining and deleting the retry queue before restarting hosts because RabbitMQ treats `x-message-ttl` as immutable.
- Operational replay of parked outbox rows (SQL reset of `parked_at`/`attempts`) and dead-lettered messages (RabbitMQ management shovel) is documented in backend `README.md`.
- Outbound feed polling is protected against SSRF and memory exhaustion by default, while local integration tests can opt into loopback fixtures only in `Development`/test hosts.

## Rejected alternatives

- **One `DbContext` for all modules**: Couples entity models, migrations, and change tracking across unrelated domains and weakens schema-ownership enforcement (DATA-01).
- **Feed module reading the `ingestion` schema directly**: Breaks module isolation, couples API query performance and schema evolution to ingestion internals, and prevents independent read-model indexing.
- **Fetching HTTP feeds inside the database transaction**: Holds PostgreSQL connections and row locks open across network latency and timeouts, risking connection pool exhaustion and lock contention.
- **Changing `platform.events` queue arguments in place**: RabbitMQ rejects re-declaring an existing queue with modified arguments (`PRECONDITION_FAILED`); adding a dedicated `platform.events.retry` queue avoids destructive queue replacement.

## Sources

- [ADR 0006 Share clean architecture layers](0006-share-clean-architecture-layers.md)
- [ADR 0007 Build the dispatcher, outbox and consumer in-house](0007-build-dispatcher-outbox-and-consumer.md)
- [ADR 0008 Use PostgreSQL, EF Core and Dapper](0008-use-postgresql-ef-core-and-dapper.md)
- [ADR 0009 Use Valkey and RabbitMQ](0009-use-valkey-and-rabbitmq.md)
- [ADR 0012 Use OpenTelemetry and the Grafana stack](0012-use-opentelemetry-and-grafana.md)
- [ADR 0019 Define the product scope and source eligibility](0019-define-product-scope-and-sources.md)
- [Data and messaging rules](../rules/data-and-messaging.md)
- [Security rules](../rules/security.md)
- [Observability rules](../rules/observability.md)
- [Backend first slice plan](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md)
