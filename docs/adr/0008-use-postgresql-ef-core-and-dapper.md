# 0008 Use managed PostgreSQL, EF Core and Dapper

## Status

Accepted on 2026-11-22.
Amended on 2026-11-24: production runs self-hosted PostgreSQL 18 on the owner's machine ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)); managed PostgreSQL remains the option for a VPS move.

## Context

The backend needs transactional storage for ingestion and fast read paths for ranking. Star history will grow into a large time-series table.

## Decision

Use managed PostgreSQL in production with application-generated UUID v7 keys. Use EF Core for writes and migrations, Dapper for heavy ranking queries, and SQL inside migrations for table partitioning.

## Consequences

Keep the database vendor and region open until deployment planning. Application-generated IDs work without relying on a server default. A database path that uses the native `uuidv7()` function requires PostgreSQL 18 or later, verified on 2026-11-22. Partition layout becomes an explicit schema and migration decision.

## Rejected alternatives

- Use a database UUID default everywhere. It ties every writer to server-side support.
- Use just EF Core or just Dapper. One would remove direct control over hot ranking SQL, and the other would give up EF Core's unit of work and migration workflow.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Snapshot sizing and costs](../roadmap/cost-and-limits.md)
