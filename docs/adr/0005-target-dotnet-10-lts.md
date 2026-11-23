# 0005 Target .NET 10 LTS

## Status

Accepted on 2026-11-22.

## Context

The public API and ingestion worker need a stable target framework and a compatible package band. At the review on 2026-11-22, .NET 10 was LTS and .NET 11 was STS. Both had the same published support end date, 2028-11-14.

## Decision

Target `net10.0` for the backend. Keep ASP.NET Core, OpenAPI generation and EF Core on the compatible .NET 10 band. Plan the upgrade to .NET 12 LTS during the support overlap once its stable tooling and dependencies are ready.

## Consequences

The backend emits OpenAPI 3.1 and can use the stable package versions evaluated for the target. The upgrade needs its own compatibility checks for contracts, packages and deployment.

## Rejected alternatives

- .NET 11 STS, reviewed on 2026-11-22. It adds newer EF Core and OpenAPI capabilities, with a thinner validated dependency set and no additional support runway.
- Follow each STS release. The extra upgrade cycle has little benefit for the foundation.

## Sources

- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
