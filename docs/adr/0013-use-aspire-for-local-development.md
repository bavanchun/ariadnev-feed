# 0013 Use Aspire for local development

## Status

Accepted on 2026-11-22.

## Context

Contributors need a repeatable environment for the API, Ingestion, PostgreSQL, Valkey, RabbitMQ and the local Grafana stack.

## Decision

Use Aspire locally. Backend research verified Aspire 17.0.0 on 2026-11-22, with a plain `Microsoft.NET.Sdk` AppHost, path-based `AddDotnetProject` registration and the Aspire CLI requirement for C# AppHosts. Keep the AppHost off the production runtime path and deploy standard containers there.

## Consequences

The local setup includes the Aspire CLI. Whether CI needs it remains open. Build the AppHost in a clean container without the CLI. If the build fails or emits a warning, install a pinned CLI in the build job using the recorded installer checksum. Record the clean build command, environment, exit result and any warning, plus the version and CI setup if required.

## Rejected alternatives

- Start with the deprecated `Aspire.AppHost.Sdk` and `AddProject<T>` shape. It would create migration work immediately.
- Use Aspire as the production runtime. Production deployment needs to remain portable across container hosts.

## Sources

- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
