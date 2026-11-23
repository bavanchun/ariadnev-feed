# 0012 Use OpenTelemetry and the Grafana stack

## Status

Accepted on 2026-11-22.

## Context

The API and worker need correlated telemetry for HTTP, gRPC, messaging and data access. The foundation also needs a small local setup.

## Decision

Export traces, metrics and logs via OTLP using OpenTelemetry and `ILogger`. Run one `grafana/otel-lgtm` container locally for Grafana, Loki, Tempo and Prometheus. The 2026-11-22 backend research verified OpenTelemetry 1.21.0 core components and `grafana/otel-lgtm` 0.41.1.

## Consequences

The same telemetry protocol can serve different local and production collectors. As of 2026-11-22, dedicated instrumentation for EF Core, the gRPC client and `StackExchange.Redis` was prerelease. Combined with stable HTTP and runtime instrumentation, native signals such as Npgsql tracing let the project add coverage without committing to each prerelease integration.

## Rejected alternatives

- Assemble a separate local container for every telemetry component. A single local container lowers setup cost.
- Introduce another logging abstraction at the foundation stage. `ILogger` and OTLP already support the required pipeline.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
