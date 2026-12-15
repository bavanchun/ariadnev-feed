---
phase: 7
title: "Phase 7: Ranking changes over SSE and backend release 0.6.0"
status: released-not-deployed
priority: P1
effort: 2d
dependencies: [6]
---

# Phase 7: Ranking changes over SSE and backend release 0.6.0

## Goal

`GET /v1/rankings/events` streams a `rankings-published` event to every connected client within 30 seconds of a publication commit. It replays missed events on reconnect, keeps the connection alive through Cloudflare, bounds its connections and its memory, and shuts down cleanly. The root advertises `liveUpdates`. Then backend `v0.6.0` is released.

## Decisions used

D16 (audience, payload, caps), D17 (API-02 exception), D24 (release). The architecture is in ADR 0038.

## Context

- The API host has no egress and no RabbitMQ consumer (`Program.cs` registers `AddPlatform()` but not `AddPlatformMessaging()`; see `Infrastructure/Platform/PlatformServices.cs:19,51`). Publications are written by the Ingestion host in phase 5.
- ASP.NET Core in .NET 10 is believed to offer a built-in server-sent events result (`TypedResults.ServerSentEvents` over `System.Net.ServerSentEvents.SseItem<T>`) `[UNVERIFIED]`. Confirm it with `ak-docs-seeker` and check how it appears in the generated OpenAPI. If it is missing, write the `text/event-stream` framing by hand. It is a few lines, and no package is needed.
- Cloudflare's proxy read timeout is 125 seconds ([connection limits](https://developers.cloudflare.com/fundamentals/reference/connection-limits/)). Heartbeats every 20 seconds stay well inside that figure.

## Design

- `RankingPublicationWatcher` (singleton `BackgroundService` in the API host) queries `SELECT as_of, periods, published_at FROM repositories.ranking_publications ORDER BY as_of DESC LIMIT 1` every 15 seconds (`Repositories:Live:PollInterval`). When the date is newer, it broadcasts to subscribers. That is one query per instance, whatever the connection count. On a database error it logs, counts and keeps going.
- `RankingEventHub`: a registry of subscribers. Each has a bounded `Channel<RankingPublished>` (capacity 8, `DropOldest`, because the events are idempotent notices). A global `SemaphoreSlim` limits connections to `Repositories:Live:MaxConnections` (default 1,000). Over the limit, the endpoint answers 503 Problem Details with `Retry-After: 30`. There is no per-IP limit (ADR 0038).
- Endpoint `GET /v1/rankings/events`:
  - Anonymous. `Accept` must allow `text/event-stream`, otherwise 406 Problem Details.
  - Headers: `Content-Type: text/event-stream`, `Cache-Control: no-store`, and no ETag.
  - On open it writes `retry: 10000`. If `Last-Event-ID` is a valid date, it replays the publications after it, at most the last 7. A malformed ID is ignored, not an error.
  - Then it sends the live events. A comment `: keep-alive` goes out every 20 seconds. The stream completes after 15 minutes (`MaxLifetime`), and the client reconnects with `Last-Event-ID`.
  - Event format: `id: <asOf>`, `event: rankings-published`, `data: {"asOf":"YYYY-MM-DD","periods":["day","week","month"],"publishedAt":"…"}`.
  - On host stopping, every stream completes.
- Rate limiting: the existing `/v1` policy counts the opening request only. That matches the design (reconnects every 15 minutes or more).
- Telemetry (`AriadnevFeed.Repositories`): `ariadnevfeed.repositories.live.connections` (up-down counter), `live.connections_rejected` (counter), `live.events_sent` (counter), `live.watch_failures` (counter). The request span is the standard ASP.NET Core one (`GET /v1/rankings/events`). No custom span per event.
- OpenAPI: the operation is documented with a 200 `text/event-stream` response, a string schema, and a description of the event format, plus 406 and 503 problems. The contract test checks it.

## As built (2026-12-15)

The design above changed in review; the code in backend #87 is the authority.

- A stream never reads the database. A stream that took the request-scoped `Dispatcher` held a PostgreSQL connection for its whole life, and production allows 50. `RankingEventHub` keeps the 7 newest publications in memory; the watcher reads them at start and on every poll, and broadcasts every publication newer than the last read. Until the first read succeeds, a new stream waits at most one poll interval, never more than 10 seconds, then answers 503 with `Retry-After: 30`.
- When nothing is replayed, the opening frame carries `id:` with the newest date, so a client that saw no event still reconnects with `Last-Event-ID`.
- The lifetime ends up to 10% early, at random, so reconnects do not arrive together, and never before one heartbeat interval.
- The `Accept` check uses `HalNegotiation`; a malformed header answers 400.
- The SSE framing is written by hand: `TypedResults.ServerSentEvents` cannot write comment lines, so it cannot send the heartbeat.
- `Repositories:Live` has its own `RepositoryLiveOptions`, because the API host does not load `RepositoriesOptions`. The connection cap is an exact atomic counter. The format tests live in `Api.ContractTests`, which references the API project.

## Files (backend repo, owned by this phase)

- Create in `src/AriadnevFeed.Api/Repositories/Live/`: `RankingEventEndpoints.cs`, `RankingEventHub.cs`, `RankingPublicationWatcher.cs`, `RankingEventFormat.cs`.
- Create in `src/AriadnevFeed.Application/Repositories/Queries/`: `GetLatestPublications*.cs`.
- Modify: `RepositoryReader.cs` (publication query), `Api/Program.cs` (register the watcher and hub, and map the endpoint), `Hypermedia/RootLinks.cs` and `RootEndpoint.cs` (the `liveUpdates` link with `type: text/event-stream`), `RepositoriesOptions.cs` (the `Live` section and its validation), `RepositoriesTelemetry.cs`, `api/openapi/v1.json` (generated).
- Tests:
  - Unit `tests/AriadnevFeed.Application.Tests/Repositories/RankingEventFormatTests.cs`: framing, `Last-Event-ID` parsing, and the replay bound.
  - Integration `tests/AriadnevFeed.Api.IntegrationTests/Repositories/RankingEventsTests.cs` (real PostgreSQL, short intervals through options):
    - Headers and the first `retry` line.
    - A publication inserted, then the event received within the poll interval plus margin.
    - Replay after `Last-Event-ID`, and a malformed ID ignored.
    - Heartbeat seen.
    - Lifetime close.
    - Cap: N+1 gives 503 with `Retry-After`.
    - A slow reader cannot grow memory (the channel stays bounded).
    - Shutdown completes open streams within the host stop timeout.
    - 406 for `Accept: application/json`.
  - Contract: extend `RepositoriesContractTests.cs` for the `liveUpdates` root link and the operation's media type.

## Release R2: backend `v0.6.0`

1. Run the k6 smoke with the phase 6 additions (TEST-04). k6 has no built-in SSE client, so stream load is covered by the cap and memory tests above. Record that limit in the release evidence.
2. `release/0.6.0`, changelog, owner agreement quoted (CORE-05), and the git agent merges, tags and merges back.
3. Deploy with a backup first (DATA-04; no migration expected unless phase 6 added indexes). Then check `GET /v1` through the public hostname and one `curl -N` to the event stream through Cloudflare for at least 60 seconds, seeing heartbeats.

## Verification

- `dotnet test tests/AriadnevFeed.Application.Tests tests/AriadnevFeed.Api.ContractTests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Api.IntegrationTests --filter FullyQualifiedName~RankingEvents`
- The `contract` job is green with an additive diff.
- After deploy: `curl -N -H 'Accept: text/event-stream' https://feed-api.ariadnev.com/v1/rankings/events` shows `retry:` and keep-alive comments for 60 seconds or more.

## Acceptance criteria

- [x] A new publication reaches a connected test client within poll interval plus 2 seconds.
- [x] Reconnect with `Last-Event-ID` replays exactly the missed publications.
- [x] The connection cap, the bounded channels and shutdown are proven by tests.
- [ ] Through Cloudflare, a stream stays open past 150 seconds with heartbeats, longer than the 125-second proxy read timeout.
- [x] `v0.6.0` is released with the owner's quoted agreement.

## Docs impact

- Workspace `docs/architecture/overview.md`: the SSE path from Ingestion through PostgreSQL to the API, then the BFF and the browser. `docs/rules/observability.md`: the live metrics. English and Vietnamese, in one workspace PR made in this phase.
- Workspace `docs/roadmap/evidence/backend-release-0-6-0.md` and its translation.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Cloudflare buffers or cuts the stream | Medium | High | The post-deploy `curl -N` check. If it fails, stop and report; do not work around it (AGENT-03) |
| Long requests pile up in API memory (the container has 512 MB, `compose.yaml:253`) | Low | High | Global cap, 8-slot channels, 15-minute lifetime, and the connections metric |
| Watcher polling adds database load | Low | Low | One tiny indexed query every 15 seconds per instance |

## Rollback

Revert the PR, or roll back to `v0.5.0` images. The frontend treats a missing `liveUpdates` relation as unavailable and keeps working without live updates.
