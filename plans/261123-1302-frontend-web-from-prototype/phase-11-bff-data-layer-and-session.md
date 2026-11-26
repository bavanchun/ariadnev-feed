---
phase: 11
title: "Phase 11: BFF data layer and session store"
status: completed
priority: P1
effort: 1.5d
dependencies: [4]
group: C
repo: frontend
branch: feature/bff-data-and-session
pr_title: "feat(bff): add the server data layer, session store and feature availability"
---

# Phase 11: BFF data layer and session store

## Overview

Give the app its server side: TanStack Query with SSR streaming, a server-only API client around the generated Orval client, HAL helpers, Problem Details errors, feature availability derived from the root resource's links, the Durable Object session store chosen in ADR 0023, the session cookie, and CSRF protection for state-changing server functions. No feature endpoint is called yet; the root `GET /v1` already exists.

## Context

- ADR 0014 (BFF, cookie attributes, CSRF), ADR 0023 (session store: Durable Objects, idle limit 14 days, absolute limit 30 days; decided in plan.md), FE-02, FE-03, FE-04, SEC-04, API-02, API-04, API-05, API-06.
- Existing: `orval.config.ts` generates a `fetch` client and Zod schemas into `src/lib/api/generated/`; `openapi/v1.json` describes only `GET /v1` (`source=backend`); `src/server.ts` wraps the Start handler in the Paraglide middleware; `wrangler.jsonc` has no bindings; `nodejs_compat` is off and must stay off unless a dependency needs it (README decision).
- [Contract handshake](plan.md#contract-handshake) C1 and C6; [Extension trace](plan.md#extension-trace).
- Runs in parallel with 6, 7, 8, 9; touches no UI.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (pins; TanStack Query SSR integration; Durable Objects SQLite API; Workers secrets), `ak-tanstack` (server functions, request middleware, router context), `ak-security` (session, CSRF, cookie), `ak-devops` (Workers bindings), `ak-web-testing`, `ak-code-review`, `ak-docs`.

## Packages

| Package | Pin | Licence | Section |
|---|---|---|---|
| `@tanstack/react-query` | newest 5.108.x past the age gate (5.108.2 at plan time) | MIT | dependencies |
| `@tanstack/react-router-ssr-query` | 1.167.3 | MIT | dependencies |
| `oauth4webapi` | 3.8.9 | MIT | dependencies (used by phase 19; installed here with the session code that stores its tokens) |

## Files

Owns: `src/server/**` (`env.ts`, `session/` with the Durable Object class and store interface, `csrf.ts`, `middleware.ts`), `src/server.ts`, `src/router.tsx`, `src/lib/api/*.ts` (`client.ts` server-only wrapper, `hal.ts`, `problem.ts`, `availability.ts`, `features.ts`), `src/lib/query/**`, `orval.config.ts` (mutator only), `src/lib/api/generated/**` (regenerated, never hand-edited), `wrangler.jsonc`, `.dev.vars.example`, `tests/unit/bff-*.test.ts`, `tests/e2e/bff/**`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**`.

## Requirements

0. **Spike first.** Before anything else, prove that a SQLite-backed Durable Object exported from `src/server.ts` can be created, written and read under `pnpm build && vite preview` with `@cloudflare/vite-plugin` 1.70.1. If it cannot after `ak-debug`, report to the orchestrator and switch to the recorded fallback: D1 with a `version` column and compare-and-swap updates behind the same store interface; phase 2's ADR 0023 is then amended in a follow-up. Workers KV and cookie-held tokens are not options.
1. **Environment** (`src/server/env.ts`): typed access to `API_BASE_URL` (var), `PUBLIC_ORIGIN` (var), `OIDC_ISSUER`, `OIDC_CLIENT_ID` (vars), `OIDC_CLIENT_SECRET` (secret; value from the vault entry `ARIADNEV_WEB_CLIENT_SECRET`), `SESSION` (Durable Object binding). `.dev.vars.example` lists the names with empty values. No value is committed (CORE-06). When `API_BASE_URL` is unset the app runs in "API not configured" mode.
2. **API client** (`src/lib/api/client.ts`, server-only, guarded so importing it from client code fails the build): an Orval `mutator` that prefixes `API_BASE_URL`, sends `Accept: application/prs.hal-forms+json`, attaches the session's access token when present, applies a timeout, forwards `If-None-Match` when given, and turns non-2xx into a typed `ApiProblem` (Problem Details fields plus status) and network failures into `ApiUnreachable`. Regenerate the client after the config change and commit the result; the `contract` job must stay green.
3. **HAL helpers** (`hal.ts`): `link(resource, rel)`, `hasLink`, `embedded(resource, rel)`, `template(resource, name)`; cursor helpers reading `next` and `prev` hrefs into opaque cursor strings.
4. **Feature availability** (`features.ts`, `availability.ts`): a typed list of product features with the root link relation that turns each on (`feed` -> `feedItems`, `me` -> `me`, `signIn` -> `openidConfiguration` present, `OIDC_ISSUER` and `OIDC_CLIENT_ID` set and the discovery document answering, and the later features from the inventory with the relations the backend is expected to use, marked as expected names). A server function `getAvailability()` reads `GET /v1` (React Query key `["root"]`, `staleTime` 60 s), returning `available`, `unavailable` or, when the API is unreachable, `unreachable`. The root document and the OIDC discovery answer are public and the same for everyone, so the server keeps each in a module-level memo for 60 seconds (never anything fetched with a token); a page view then costs the backend no extra call for availability; "API not configured" returns `unavailable` for every feature. Screens import `useFeature(feature)`.
5. **Query and router**: a `QueryClient` per request in the router context, `setupRouterSsrQueryIntegration`, sensible defaults (`staleTime` 30 s, no refetch on window focus for public lists, retry once for `ApiUnreachable`, never for 4xx).
6. **Session store** (Durable Objects if ADR 0023 says so): class `SessionObject` with SQLite storage holding `{ createdAt, lastSeenAt, accessToken, accessTokenExpiresAt, refreshToken, idToken, user summary }`; operations create, read, update tokens (access, refresh and the newest ID token together, inside the object so two refreshes cannot interleave), touch, destroy; idle expiry 14 days and absolute expiry 30 days enforced by alarm; a store interface so a different store choice changes one file. The same interface holds the short-lived sign-in transaction for phase 19: `putAuthTransaction(id, { state, nonce, codeVerifier, returnPath })` with a 10-minute expiry and `takeAuthTransaction(id)`, which returns it once and deletes it. Exported from `src/server.ts`; `wrangler.jsonc` adds the binding and the SQLite migration.
7. **Session cookie**: `__Host-av-session`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, no `Domain`; value is a 256-bit random id (base64url); created only at sign-in (phase 19); read by a request middleware that loads the session into the request context. Under `vite preview` on `http://localhost`, browsers accept `Secure` cookies on localhost; verify and record.
8. **CSRF**: every state-changing server function (any method other than GET) passes a middleware that checks the `Origin` (or `Sec-Fetch-Site: same-origin`) against `PUBLIC_ORIGIN` and a per-session token sent in a header; failure returns 403 Problem Details.
8a. **Response headers** for every HTML and server-function response, set in the request middleware: `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Content-Security-Policy: frame-ancestors 'none'` with `X-Frame-Options: DENY`, and, whenever a session was loaded for the request, `Cache-Control: private, no-store`. A response rendered for a signed-in user must never be stored by a shared cache or by the service worker (phase 18 relies on this). A full script policy with nonces is not part of this stage; it is recorded as a residual risk in plan.md.
9. **Session summary**: a server function `getSessionSummary()` returning `null` or `{ displayName, githubLogin, avatarUrl, roles }` from the session (`roles` stays empty until the backend adds roles in Stage 5) (no tokens), exposed through `useSession()`; it returns `null` until phase 19 creates sessions. Phase 10's guards and session area use it.
10. **No token in the browser**: server functions return view models only, never tokens; `src/lib/api/client.ts` is unreachable from client bundles (assert in a unit test over the client build manifest or with a build-time guard).

Tests:
- Unit (`bff-*.test.ts`): the sign-in transaction is returned once and then gone, and expires after 10 minutes; the root memo is not used for a request with a token; HAL helpers; availability from a recorded root document with and without `feedItems` (the extension-trace proof); "not configured" and "unreachable" modes; Problem Details parsing; CSRF accept and reject cases; cookie serialisation attributes; session expiry rules (pure functions).
- e2e (`tests/e2e/bff/`): with `API_BASE_URL` unset, a page that reads availability renders and no request leaves the app origin; client storage holds no token-like value; a POST server function without the CSRF header gets 403; every HTML response carries the three security headers. The Durable Object binding is checked by hand under `vite preview` (record the steps and result in the PR); no test-only endpoint that creates sessions may exist. Phase 19 automates the check through the real sign-in.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/bff-data-and-session`; ports `E2E_PORT=4122 PROTOTYPE_PORT=4123`.
2. The Durable Object spike (requirement 0); record the result in the PR.
2a. Re-check and add packages; `pnpm check:packages`.
3. Env typing and `.dev.vars.example`; Orval mutator; regenerate; `pnpm api:generate && git diff --stat src/lib/api/generated`.
4. HAL, problem, availability, Query integration.
5. Session object, store interface, wrangler binding, cookie and middleware; CSRF.
6. Tests; README and AGENTS (env names, modes, session cookie, how to run with a local backend via Aspire) and translations.

## Todo

- [ ] Durable Object spike under `vite preview` recorded
- [ ] Packages pinned and checked
- [ ] Env names and example file without values
- [ ] Server-only API client and regenerated Orval output
- [ ] HAL, problem and availability helpers
- [ ] Query SSR integration
- [ ] Session store with the sign-in transaction, cookie, middleware, CSRF, response headers
- [ ] Unit and e2e tests
- [ ] Docs in both languages

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/bff-data-and-session`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(bff): add the server data layer, session store and feature availability` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/bff-data-and-session
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm api:generate && git diff --exit-code src/lib/api/generated || echo "commit the regenerated client"
pnpm build
E2E_PORT=4122 PROTOTYPE_PORT=4123 pnpm playwright test
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI, including the `contract` job after regeneration.
- README, AGENTS and translations name every environment variable and binding (names only).

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Durable Objects do not run under `vite preview` | The spike fails | `ak-debug`; check `@cloudflare/vite-plugin` docs; then the D1 fallback behind the same interface, reported to the orchestrator so ADR 0023 is amended |
| Orval mutator changes the generated signatures | Type errors where nothing consumes the client yet | Expected; only `GET /v1` exists |
| A dependency needs `nodejs_compat` | Build or runtime error naming a Node module | Stop and report; the README decision says the flag stays off unless needed and justified |
| Query SSR integration version skew | Peer warning or runtime error | Use the integration version whose peer range includes the installed router; record it |
