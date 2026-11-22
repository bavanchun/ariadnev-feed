# 0014 Use TanStack Start on Workers as a BFF

## Status

Accepted on 2026-11-22.

## Context

The web application needs server-side rendering on Cloudflare Workers and an authenticated session boundary for the .NET API. Browser sessions must keep OAuth tokens on the server.

## Decision

Use TanStack Start on Workers as a backend for frontend (BFF). Keep backend calls and access and refresh tokens in server code. Give the browser a session cookie with a `__Host-` prefix, `HttpOnly`, `Secure`, `SameSite=Lax` and `Path=/`. Protect cookie-authenticated state-changing requests against CSRF.

## Consequences

The browser and API coordinate through the BFF. Edge caching can serve public content, while authenticated responses require isolation. Decide the session store when implementing the BFF. The foundation exercises SSR and client generation, with BFF work scheduled for Stage 3.

## Rejected alternatives

- Have browser code call the API with OAuth tokens. This widens token exposure and pushes session handling into the browser.
- Build the front end as a client-only SPA. It drops the accepted SSR and edge-rendering model.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Frontend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
- [Delivery roadmap](../roadmap/roadmap.md)
