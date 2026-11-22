# 0009 Use Valkey and RabbitMQ

## Status

Accepted on 2026-11-22.

## Context

The backend needs a low-latency cache for derived data and rate limits, plus a broker for durable ingestion events.

## Decision

Use Valkey for the cache and keep `StackExchange.Redis` as the application client. Use RabbitMQ as the cross-host event broker. The 2026-11-22 backend research verified the Valkey 9.2.0 and `StackExchange.Redis` 3.4.35 releases. Full command parity was outside that verification.

## Consequences

The protocol-compatible client lets the application use its existing client ecosystem while deploying a BSD-licensed cache server. Verify the commands the application actually needs. RabbitMQ delivery semantics require the deduplication described in [ADR 0007](0007-build-dispatcher-outbox-and-consumer.md).

## Rejected alternatives

- Redis 8, reviewed on 2026-11-22. Its licence options led to the Valkey choice in [ADR 0004](0004-apply-two-licence-tiers.md).
- Kafka. The two-host ingestion pipeline does not need a distributed log.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
