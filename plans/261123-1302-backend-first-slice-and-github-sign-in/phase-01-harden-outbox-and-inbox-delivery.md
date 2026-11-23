---
phase: 1
title: "Phase 1: Harden outbox and inbox delivery"
status: complete
priority: P1
effort: 1.5d
dependencies: []
group: A
repo: backend
branch: feature/harden-outbox-and-inbox-delivery
pr_title: "fix(messaging): retry transient failures, park unpublishable outbox rows and carry trace context"
---

# Phase 1: Harden outbox and inbox delivery

## Overview

Fix backend issues #8 and #9 before the first real event type ships, and carry the W3C trace context through the outbox so one trace can span "state change → publish → consume" (the Grafana exit evidence). Add the messaging metrics the issues ask for.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{backend-architecture,data-and-messaging,testing,observability}.md`, ADR 0007.
- Issues: `gh issue view 8 -R bavanchun/ariadnev-feed-backend`, `gh issue view 9 -R bavanchun/ariadnev-feed-backend`.
- Current code: `src/AriadnevFeed.Infrastructure/Platform/{OutboxPublisher,InboxConsumer,BrokerQueues,Outbox,OutboxMessage,PlatformDbContext}.cs`, `tests/AriadnevFeed.Ingestion.IntegrationTests/MessagingTests.cs`, `tests/Support/PlatformContainers.cs`.
- Facts found during planning:
  - `InboxConsumer.ReceiveAsync` nacks with `requeue: false` on every exception; the `platform.events` queue dead-letters to `platform.events.dead`. Transient faults become message loss (#8).
  - `OutboxPublisher.PublishNextAsync` always takes the oldest unpublished row (`LIMIT 1`) and retries it forever; one unpublishable row blocks every later row (#9).
  - The outbox row has no trace context, so the publisher's span starts a new trace.
  - `platform.events` is already declared with `x-dead-letter-exchange` and `x-dead-letter-routing-key`. Redeclaring it with different arguments fails with `PRECONDITION_FAILED` on any broker that already has it. Do not change its arguments.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (RabbitMQ.Client 7 tracing and `BasicPublishAsync` semantics), `ak-debug`, `ak-test`, `ak-code-review`.

## Requirements

### Outbox (issue #9)

1. Add columns to `platform.outbox_messages`: `attempts integer NOT NULL DEFAULT 0`, `last_error text NULL` (exception type name and a message truncated to 500 characters; never the payload), `next_attempt_at timestamptz NULL`, `parked_at timestamptz NULL`, `trace_parent text NULL`, `trace_state text NULL`. EF Core migration named for the behaviour, for example `TrackOutboxDeliveryAttempts` (no phase or issue IDs, CORE-08).
2. The selection query takes the oldest row where `published_at IS NULL AND parked_at IS NULL AND (next_attempt_at IS NULL OR next_attempt_at <= now)`, still `FOR UPDATE SKIP LOCKED`. Replace the partial index with one on `(created_at, id)` filtered by `published_at IS NULL AND parked_at IS NULL`.
3. A failed publish of one row (exception, broker nack, `mandatory` return) increments `attempts`, records `last_error`, and sets `next_attempt_at = now + min(2^attempts seconds, 5 minutes)` in its own short transaction. Later rows keep flowing.
4. After 10 failed attempts, set `parked_at` and log a warning with the outbox ID and event name only (OBS-02). Parked rows are never selected again; an operator replays them by clearing `parked_at` and `attempts` (document the SQL in README "Messaging").
5. Distinguish channel loss from a row failure: when the channel closes during a publish, count the attempt, then reconnect as today.

### Inbox (issue #8)

6. Poison messages go to `platform.events.dead` immediately: unrecognised envelope, unknown event name, `JsonException` or `InvalidDataException` during deserialisation.
7. Any other exception is retried with a bounded delay. Declare a new queue `platform.events.retry` with `x-message-ttl` 30000 ms, `x-dead-letter-exchange ""` and `x-dead-letter-routing-key platform.events`. On a retryable failure, republish the original body and properties to `platform.events.retry` with header `x-delivery-attempt` incremented (start at 1), wait for the publisher confirm on a confirm-enabled channel, then ack the original. Copy the application headers and the trace headers only; drop the broker's own `x-death` and `x-first-death-*` headers, so the broker's dead-letter cycle detection never sees a stale history. Duplicates from a crash between confirm and ack are absorbed by the inbox table.
8. When `x-delivery-attempt` reaches 5, nack with `requeue: false`, which routes to `platform.events.dead` through the existing queue arguments.
9. Keep `BasicQos` prefetch 1. Keep the inbox insert and the handler effect in one transaction (phase 4 later widens that transaction to module databases).

### Trace context

10. `Outbox.Enqueue` stores `Activity.Current`'s `traceparent` and `tracestate` (W3C format) when an activity exists.
11. The publisher starts a producer activity named `send platform.events` (OTel messaging semantic conventions, OBS-04) whose parent is the stored context, with attributes `messaging.system=rabbitmq`, `messaging.destination.name=platform.events`, `messaging.message.id`, `messaging.operation.type=send`. It injects the context into the message headers.
12. The consumer extracts the context from the headers and runs the handler inside a consumer activity named `process platform.events` with `messaging.operation.type=process`.
13. First check, with `ak-docs-seeker`, which activity sources RabbitMQ.Client 7.2.2 already emits and how it propagates context. Reuse its propagation if it covers points 11–12; add only the missing spans. Record the finding in the PR body.
14. ActivitySource and Meter named `AriadnevFeed.Platform.Messaging` in a new `MessagingTelemetry.cs`, as static instruments that need no service registration. Phase 3 registers the `AriadnevFeed.*` wildcard in ServiceDefaults; this phase must not edit ServiceDefaults.

### Metrics

15. Observable gauge `ariadnevfeed.outbox.oldest_unpublished_age` (seconds), gauge `ariadnevfeed.outbox.parked` (count), counters `ariadnevfeed.outbox.publish_failures`, `ariadnevfeed.inbox.retries`, `ariadnevfeed.inbox.dead_lettered`. The gauges query PostgreSQL at most once per collection through a scoped `PlatformDbContext`; keep the query on the filtered index. `OutboxPublisher` registers the gauge callbacks when it starts, using the scope factory it already has.

### Registration

16. This phase needs no change to `PlatformServices.cs`, which phase 3 edits in the same group. `MessagingOptions` resolves through `IOptions<MessagingOptions>` with its defaults in code (tests override them with `services.Configure<MessagingOptions>(...)` in the test host), and telemetry is static. If a registration proves unavoidable, change only the body of `AddPlatformMessaging` and say so in the hand-off, so the git agent rebases the second of the two PRs; never touch `AddPlatform`.

## Files owned

- Modify: `src/AriadnevFeed.Infrastructure/Platform/{Outbox,OutboxMessage,OutboxPublisher,InboxConsumer,BrokerQueues,PlatformDbContext}.cs`
- Create: `src/AriadnevFeed.Infrastructure/Platform/MessagingTelemetry.cs`, `src/AriadnevFeed.Infrastructure/Platform/TraceContext.cs`, migration files under `src/AriadnevFeed.Infrastructure/Platform/Migrations/`
- Modify or create: `tests/AriadnevFeed.Ingestion.IntegrationTests/MessagingTests.cs` and new test files beside it
- Modify: README section "Messaging" (create it if missing) and `docs/vi/_root/README.md`

Not owned: `PlatformServices.cs` (phase 3; see requirement 16 for the one allowed exception), `ServiceDefaults` (phase 3), `CommandTransaction.cs` (phase 4), `Directory.Packages.props` (no package is added).

## Implementation steps

1. `ak-worktree` from backend `develop`; branch `feature/harden-outbox-and-inbox-delivery`.
2. Read RabbitMQ.Client 7.2.2 docs on publisher confirms, `BasicReturn`, and its `ActivitySource` names. Write down the propagation behaviour.
3. Write the failing integration tests first (list below), run them, confirm they fail for the documented reason.
4. Add the outbox columns and migration (`dotnet ef migrations add TrackOutboxDeliveryAttempts --project src/AriadnevFeed.Infrastructure --context PlatformDbContext --output-dir Platform/Migrations`).
5. Rework `OutboxPublisher`: selection query, per-row failure bookkeeping, parking, producer activity, header injection.
6. Rework `InboxConsumer`: poison classification, retry queue republish with confirm, attempt header, dead-letter at the limit, consumer activity.
7. Add `MessagingTelemetry` and the metrics.
8. Update README "Messaging": delivery guarantees, retry and parking limits, replay SQL for parked outbox rows and dead-lettered messages (shovel from `platform.events.dead` back to `platform.events` with the management UI), metric names. Mirror in Vietnamese.
9. Run validation; `ak-code-review`; hand over uncommitted changes.

## Tests (Ingestion.IntegrationTests, real Postgres and RabbitMQ through `PlatformContainers`)

| Test | Proves |
|---|---|
| Processor throws a transient exception once, then succeeds | The message is retried through `platform.events.retry` and the effect is committed exactly once (issue #8 acceptance) |
| Processor always throws a transient exception | After 5 deliveries the message is in `platform.events.dead`; the effect is absent; `inbox.dead_lettered` incremented |
| Envelope with an unknown event name | Dead-lettered on the first delivery, no retry |
| One poison outbox row (payload larger than the broker's `max_message_size`, set low on the test container) followed by a normal row | The normal row is published; the poison row reaches `parked_at` after 10 attempts, with the backoff base shortened through `MessagingOptions` in the test host (issue #9 acceptance). Check first that the broker closes the channel rather than the connection for an oversized message; either way the row must count the attempt |
| Enqueue inside an activity | Consumer activity has the same trace ID as the enqueuing activity; span names and messaging attributes match the conventions |
| Existing tests | Commit-and-publish-once, rollback leaves no outbox row, redelivery processed once, still green |

The backoff base and the attempt limits are options (`MessagingOptions`) with the production defaults above, so tests can shorten time without a fake clock and without a new package. Do not lower an attempt limit to make a test pass (TEST-02).

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/harden-outbox-and-inbox-delivery`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `fix(messaging): retry transient failures, park unpublishable outbox rows and carry trace context` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
[ -x .local/ef/dotnet-ef ] || dotnet tool install dotnet-ef --version 10.0.15 --tool-path .local/ef
.local/ef/dotnet-ef migrations has-pending-model-changes --project src/AriadnevFeed.Infrastructure --context PlatformDbContext --no-build
dotnet test --project tests/AriadnevFeed.Ingestion.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
dotnet test --solution AriadnevFeed.slnx
git diff --exit-code -- api/openapi/v1.json
bash tools/check-packages.sh && bash tools/check-licences.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): all of the above green locally, backend CI green on the PR, README "Messaging" updated in both languages, PR body says `Fixes #8` and `Fixes #9`.

## Risks

| Risk | Mitigation |
|---|---|
| Republish-then-ack can duplicate a message | Inbox idempotency absorbs it; covered by the redelivery test |
| Changing `platform.events` arguments breaks existing brokers | Forbidden by requirement 7; the retry queue is new |
| Metrics query load | Gauges read one indexed row and a count of parked rows; collection interval is the exporter's (default 60 s) |
| RabbitMQ.Client tracing overlaps ours | Step 2 decides; never two spans for the same operation |

## Rollback

Revert the squash commit. The migration has a `Down` that drops the new columns and restores the old partial index; take a backup first (DATA-04; the AppHost backup container does it locally). The retry queue is harmless if left behind.
