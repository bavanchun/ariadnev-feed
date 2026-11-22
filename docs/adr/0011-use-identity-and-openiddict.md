# 0011 Use ASP.NET Core Identity and OpenIddict

## Status

Accepted on 2026-11-22.

## Context

The web application, third-party API clients and remote MCP need a common identity and authorization boundary. The public product plans GitHub, Google and email sign-in.

## Decision

Use ASP.NET Core Identity for users and sign-in and OpenIddict for the OAuth and OpenID Connect server. Start with GitHub sign-in in Stage 1A. The backend research verified on 2026-11-22 that OpenIddict 7.9.0 supports PKCE and discovery and lacks both Dynamic Client Registration (DCR) and Client ID Metadata Documents (CIMD).

## Consequences

Remote MCP clients need a project-owned registration endpoint or preregistered clients. Confirm which clients must connect when planning the MCP stage. The research preferred CIMD where available and recorded DCR as deprecated in the MCP specification it reviewed.

## Rejected alternatives

- Keycloak or another separate identity service. The project would operate an additional service for a function the .NET API can host.
- Assume OpenIddict offers out-of-the-box registration for arbitrary MCP clients. The verified gaps make registration a separate design choice.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Backend stack research](../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Decision records phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
