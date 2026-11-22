# 0015 Use the frontend toolchain

## Status

Accepted on 2026-11-22.

## Context

The web stack needs compatible tools for formatting, type checking, tests, client generation and bilingual SSR. TypeScript 7 lacks the compiler API some tools depend on.

## Decision

Use Biome for lint and format, TypeScript for type checking, Vitest and Playwright for tests, Orval for generated fetch clients and Zod schemas, and Paraglide for typed translations. The research verified these versions on 2026-11-22.

| Tool | Version |
|---|---|
| Biome | 2.6.8 |
| TypeScript | 7.0.2 |
| Vitest | 5.1.1 |
| Playwright | 1.65.1 |
| Orval | 8.49.0 |
| Paraglide | 3.2.2 |

## Consequences

The scaffold must verify route generation, Paraglide, Orval, Vitest and the build together. Use an `@typescript/typescript6` alias scoped to a tool that needs the compiler API. If more than three tools need it, use TypeScript 6 for the project. The 2026-11-22 research identified 6.0.2 on that fallback line. Test `nodejs_compat` with the flag off and enable it only if the Workers runtime requires it. Record the test matrix, any alias or fallback, and the flag decision and reason when the scaffold is verified.

## Rejected alternatives

- Use typescript-eslint on the initial TypeScript 7 stack. Its supported peer range excluded that compiler in the research.
- Use openapi-typescript as the first generator. Its compiler API dependency conflicts with the initial TypeScript choice. Orval's fetch output fits the server-side boundary.

## Sources

- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Frontend scaffold phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
