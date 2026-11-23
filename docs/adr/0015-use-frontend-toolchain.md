# 0015 Use the frontend toolchain

## Status

Accepted on 2026-11-22.

## Context

The web stack needs compatible tools for formatting, type checking, tests, client generation and bilingual SSR. TypeScript 7 lacks the compiler API some tools depend on.

## Decision

Use Biome for lint and format, TypeScript for type checking, Vitest and Playwright for tests, Orval for generated fetch clients and Zod schemas, and Paraglide for typed translations. The frontend scaffold verified these pins on 2026-11-22.

| Tool | Version |
|---|---|
| Biome | 2.6.8 |
| TypeScript | 7.0.2 |
| `@tanstack/react-router` | 1.170.46 |
| Vitest | 5.1.1 |
| Playwright | 1.65.1 |
| Orval | 8.48.0 |
| Paraglide | 3.2.2 |

## Consequences

- TypeScript 7.0.2 passed type checking, TanStack route generation, Paraglide compilation, Orval generation from the OpenAPI 3.1 seed, the build, Biome, Vitest and Playwright with no compiler alias. If a future tool needs the compiler API, scope the `@typescript/typescript6` alias to that tool. If more than three tools need it, use TypeScript 6 for the project. The 2026-11-22 research identified 6.0.2 on that fallback line.
- The scaffold pins Router 1.170.46 because TanStack Start 1.169.7 depends on that exact version. The scaffold pins Orval 8.48.0 because pnpm's minimum release age rejected 8.49.0 about three hours after publication. The age gate remains in effect for Orval. A later bump to 8.49.0 is a one-line pin change once the release meets the gate.
- Keep `nodejs_compat` off. With `main` set to `src/server.ts` in `wrangler.jsonc`, the Workers runtime runs the Paraglide middleware. Locale selection and concurrent requests passed with the flag off. The framework's default server entry bypasses that middleware.
- Biome's `noRestrictedImports` rule rejects static, side-effect and dynamic imports of `prototypes/` from `src/`, keeping design prototypes out of the application.

## Rejected alternatives

- Use typescript-eslint on the initial TypeScript 7 stack. Its supported peer range excluded that compiler in the research.
- Use openapi-typescript as the first generator. Its compiler API dependency conflicts with the initial TypeScript choice. Orval's fetch output fits the server-side boundary.

## Sources

- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Frontend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
- [Frontend scaffold PR and verification](https://github.com/bavanchun/ariadnev-feed-frontend/pull/1)
