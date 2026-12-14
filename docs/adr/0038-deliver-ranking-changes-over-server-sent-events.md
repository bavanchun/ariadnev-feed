# 0038 Deliver ranking changes over server-sent events

## Status

Proposed on 2026-12-14 (Asia/Saigon). It is accepted when the owner approves the pull request that adds it. That approval also covers the exception to rule API-02 in [the API contract rules](../rules/api-contract.md).

## Context

The Stage 2 exit in [the roadmap](../roadmap/roadmap.md) requires that server-sent events (SSE) deliver ranking changes. Rankings are published once a day by the Ingestion host ([ADR 0037](0037-collect-star-snapshots-and-rank-repositories.md)). The API host has no public egress and no broker consumer. The browser calls only the BFF on Cloudflare Workers ([ADR 0014](0014-use-tanstack-start-workers-bff.md)). An SSE stream is `text/event-stream`, which API-02 did not allow.

## Decision

### API stream

- `GET /v1/rankings/events` is anonymous and answers `text/event-stream`. The root resource advertises it as the `liveUpdates` relation.
- An event is a notice only: the event ID is the as-of date, the name is `rankings-published`, and the data carries the date, the periods and the publication time. The client refetches the resources it shows.
- The stream sends a `retry` hint of 10 seconds and a heartbeat comment every 20 seconds, and closes after 15 minutes. On reconnect, `Last-Event-ID` replays at most the last 7 publications; a malformed ID is ignored.
- Each API instance accepts at most 1,000 connections and answers 503 with `Retry-After` beyond that. The cap is per instance, never per client IP: every browser arrives from Cloudflare Worker addresses, so a per-IP cap would throttle everyone together.
- Each subscriber has a small bounded queue, and every stream completes when the host stops.

### Finding new publications

Each API instance polls `repositories.ranking_publications` in the database once every 15 seconds, whatever the number of connections, and broadcasts a newer publication to its own subscribers. No broker exchange and no Valkey pub/sub is added. Publications happen once a day, the database is already the source of truth for replay, and the existing `platform.events` queue is a competing-consumer work queue that cannot fan out to several API instances without a topology change ([ADR 0009](0009-use-valkey-and-rabbitmq.md)).

### BFF route

`GET /api/live/rankings` streams the upstream response through, so the browser never calls the backend. It forwards only `Last-Event-ID`, sends no cookie or token upstream and aborts the upstream request when the browser disconnects. `/api/*` is already outside service-worker caching.

### Exception to API-02

Only the `liveUpdates` relation may answer `text/event-stream`. Every other resource keeps the HAL media types. Errors on the stream endpoint, including 406 and 503, stay Problem Details (API-04). No existing test is relaxed; the new operation gets its own assertions.

## Platform facts

Checked against official documentation on 2026-12-14.

| Fact | State |
|---|---|
| ASP.NET Core 10 has `TypedResults.ServerSentEvents` over `IAsyncEnumerable<SseItem<T>>`. | Verified: [API reference](https://learn.microsoft.com/en-us/dotnet/api/microsoft.aspnetcore.http.typedresults.serversentevents?view=aspnetcore-10.0) |
| How .NET 10 describes that result in the generated OpenAPI document. | `[UNVERIFIED]`: the .NET 10 documentation pages checked say nothing about it. |
| An HTTP-triggered Worker has no hard duration limit while the client stays connected, and waiting on the network does not count as CPU time. | Verified: [Workers limits](https://developers.cloudflare.com/workers/platform/limits/) |
| Cloudflare's proxy read timeout is 125 seconds, so 20-second heartbeats stay well inside it. | Verified: [connection limits](https://developers.cloudflare.com/fundamentals/reference/connection-limits/) |
| The stream passes through the Worker and the Cloudflare Tunnel without buffering. | `[UNVERIFIED]`: to be checked against the deployed stream. |

## Consequences

- A publication is expected to reach a connected browser within 30 seconds of commit.
- Every open tab holds a Worker request and an API connection, and each stream shows up in traces as a span of up to 15 minutes.
- Each API instance adds one small database query every 15 seconds.
- With several instances the total connection ceiling grows with the instance count.
- The stream endpoint is anonymous, so one client can take many of the 1,000 slots. The global cap bounds memory, not fairness.
- If Cloudflare buffers or cuts the stream, the release check stops the release and the design is revisited. The pages keep working without live updates.

## Rejected alternatives

- **WebSockets:** two-way communication is not needed.
- **A Durable Object fan-out:** more moving parts for about one event a day.
- **A RabbitMQ fan-out exchange or Valkey pub/sub:** a new topology or channel for an event the database already records.
- **Database polling per connection:** load grows with the number of clients.
- **A HAL "latest publication" resource polled by the BFF:** the roadmap asks for SSE. It remains the fallback if the owner declines the exception.

## Sources

- [Repository growth rankings plan](../../plans/261214-2002-repository-growth-rankings/plan.md), Validation Log
- [ADR 0009 Use Valkey and RabbitMQ](0009-use-valkey-and-rabbitmq.md)
- [ADR 0014 Use TanStack Start on Workers as the BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0037 Collect star snapshots and rank repositories](0037-collect-star-snapshots-and-rank-repositories.md)
