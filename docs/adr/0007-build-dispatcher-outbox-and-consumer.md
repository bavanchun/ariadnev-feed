# 0007 Build the dispatcher, outbox and consumer in-house

## Status

Accepted on 2026-11-22.

## Context

The foundation needs in-process command and query routing and reliable delivery between two hosts. The approved licence policy excludes several common frameworks. The initial set of messages is small.

## Decision

Build a thin dispatcher, transactional outbox, and RabbitMQ publisher and consumer in Stage 0. Keep command and query handlers in the application layer. Persist the event and state change in one transaction. Use publisher confirms and an inbox to make consumer effects idempotent under redelivery.

## Consequences

The team owns retry and delivery behaviour. The broker can redeliver, so verify that replay produces one committed consumer effect and that a rolled-back transaction leaves no outbox record. Stage 1A can build its first RSS ingestion on this foundation.

## Rejected alternatives

- MediatR and MassTransit. Their package families are excluded by the licence policy.
- Adopt Wolverine now. Keep it as the permissive fallback if sagas, scheduling or multiple transports make maintaining the thin layers disproportionate.

## Sources

- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [ADR 0004](0004-apply-two-licence-tiers.md)
