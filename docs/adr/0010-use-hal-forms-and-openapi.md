# 0010 Use HAL-FORMS and OpenAPI for public REST

## Status

Accepted on 2026-11-22.

## Context

The public API should let clients and agents discover actions in responses. The frontend also needs a machine-readable contract for its generated client.

## Decision

Implement Richardson Level 3 REST with a thin in-house HAL-FORMS layer and path versioning starting at `/v1`. Use `_links`, `_embedded` and `_templates` to express resources and actions. Generate and commit OpenAPI 3.1 at build time. The 2026-11-22 backend research verified OpenAPI 3.1 support on the chosen .NET target.

## Consequences

OpenAPI describes the envelope and media types. The links and forms available in a given state are decided at runtime, so exercise those affordances in API tests. The frontend follows the generated contract through [the API change flow](../architecture/overview.md#api-contract-changes).

## Rejected alternatives

- Use a third-party HAL-FORMS layer. The reviewed options lacked maturity, coverage or a declared licence.
- Adopt OpenAPI 3.2 in the foundation. The 2026-11-22 review found that this would require a newer .NET target and frontend generator support was unverified.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Workspace rulebook phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Backend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
