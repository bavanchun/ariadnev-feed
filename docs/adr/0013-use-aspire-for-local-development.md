# 0013 Use Aspire for local development

## Status

Accepted on 2026-11-22.
Amended on 2026-11-24: the production container runtime is Docker Compose on the owner's machine ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)).

## Context

Contributors need a repeatable environment for the API, Ingestion, PostgreSQL, Valkey, RabbitMQ and the local Grafana stack.

## Decision

Use Aspire locally. Backend research verified Aspire 17.0.0 on 2026-11-22 with a plain `Microsoft.NET.Sdk` AppHost and path-based `AddDotnetProject` registration. Run the AppHost locally with the Aspire CLI. Keep the AppHost off the production runtime path and deploy standard containers there.

## Consequences

The backend scaffold verified on 2026-11-22 that the AppHost builds in a clean `mcr.microsoft.com/dotnet/sdk:10.0.404` container. `command -v aspire` found no CLI, and the build exited successfully with zero warnings and errors. CI can build the AppHost with the .NET SDK alone.

The backend worker read and checksummed the local Aspire CLI 17.0.0 installer script before running it. Its SHA-256 was `df1247d87f6e5ca83e71abf55f78bca1bd9a421a3f2f0fd5481f153fc958632a`.

## Rejected alternatives

- Start with the deprecated `Aspire.AppHost.Sdk` and `AddProject<T>` shape. It would create migration work immediately.
- Use Aspire as the production runtime. Production deployment needs to remain portable across container hosts.

## Sources

- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Backend scaffold PR and verification](https://github.com/bavanchun/ariadnev-feed-backend/pull/1)
- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
