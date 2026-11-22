# 0006 Share Clean Architecture layers across two hosts

## Status

Accepted on 2026-11-22.

## Context

The REST API and ingestion worker have distinct runtime roles. Their application rules and infrastructure are closely related at the project's scale.

## Decision

Use two hosts, `Api` and `Ingestion`, over shared `Domain`, `Application` and `Infrastructure` projects. Organize each layer by module and compose only the modules a host needs. Both hosts use one PostgreSQL database with one schema per module. Only the owning module writes to its schema.

## Consequences

The shared layers avoid duplicating application rules, and schema ownership preserves module boundaries. Both hosts can deploy independently. The database and its migration history are shared operational concerns. The hosts communicate through gRPC and RabbitMQ. See [the architecture overview](../architecture/overview.md#backend-project-dependencies).

## Rejected alternatives

- Give each host its own set of layers. It would duplicate shared behavior and make changes harder to coordinate.
- Give each service a database. It would increase operating and consistency costs before independent storage is needed.

## Sources

- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Workspace rulebook phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
