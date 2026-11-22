# 0004 Apply two licence tiers

## Status

Accepted on 2026-11-22.

## Context

Application dependencies have to stay usable when AriadnevFeed becomes public. Standalone services and developer tools have a different distribution relationship with the product.

## Decision

Allow MIT, Apache-2.0, BSD, ISC, PostgreSQL and MPL-2.0 for libraries linked into application code. Allow OSI-approved licences for unmodified standalone services and tools, subject to the project-wide exclusions for commercial, BSL, SSPL, RSAL, SSAL and non-commercial-only licensing. Apply the package-name exclusions across all versions of the listed package families.

## Consequences

The standalone tier makes room for tools such as k6 and the Grafana stack under AGPL and the RabbitMQ server under MPL. The policy bundle supplies the allowlist and denylist for enforcement. Picking an older release of a named excluded dependency would keep the same package family in the stack.

## Rejected alternatives

| Rejected dependency | Reason |
|---|---|
| MediatR and AutoMapper | Recent releases use RPL or commercial terms outside the linked-library tier. |
| MassTransit | The current major at review had moved to commercial licensing. |
| FluentAssertions | Recent releases use the Xceed Community Licence, which restricts commercial use. |
| SonarAnalyzer.CSharp | The SSAL makes source available under terms outside the policy. |
| Terraform | The BSL falls outside the policy. |
| Redis 8 | Its RSAL, SSPL and AGPL options were reviewed on 2026-11-22. Valkey provides a permissively licensed replacement. |

A permissive-only policy for all tiers would also exclude standalone tools the project needs, including the AGPL observability stack.

## Sources

- [Workspace rulebook phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
