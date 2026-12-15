---
phase: 9
title: "Phase 9: Frontend sources, contract sync and live updates"
status: pending
priority: P1
effort: 2.5d
dependencies: [6, 7, 8]
---

# Phase 9: Frontend sources, contract sync and live updates

## Goal

The frontend syncs the merged backend contract, registers the `rankings` and `repositories` sources, and treats `rankings`, `repositories` and `liveUpdates` as defined relations. It streams ranking events through a BFF route so open rankings, repository and compare screens refresh by themselves. The home tiles chosen in D21 read the rankings. Then frontend `v0.3.0` is released.

## Decisions used

D16 (anonymous stream, notice-only events), D21 (home tiles), D24 (release).

## Context

- API-09 order: backend contract merged on `develop`, then `pnpm api:sync` (`scripts/api-sync.sh`), then Orval regenerates `src/lib/api/generated/`, which is never edited by hand (FE-04). The `contract` job and `check-conformance.sh` compare the copies.
- Feature switch: `src/lib/api/features.ts:26-37`. Flip `rankings`, `repositories` and `liveUpdates` from `expected(...)` to `defined(...)`.
- Source pattern: `src/features/feed/sources/feed.ts` (exports `feature` and `source`; `load(params)` calls server functions), `feed-functions.ts` (`createServerFn` with a zod validator and a lazy runtime import), `feed-runtime.ts`, `map-feed.ts`, and the BFF public cache (`src/server/public-cache.ts`) with ETags. Sources are collected by `import.meta.glob("/src/features/*/sources/*.ts")` (`src/app/feature-sources.ts:43-51`).
- The 404 path already exists: `rejectUnknownItem` turns a `problemStatus(error) === 404` into `notFound()` (`src/app/reject-unknown-item.ts`). The repository and compare routes call it (`src/routes/_app/repos.$owner.$name.tsx`, `compare.tsx`).
- BFF server-only routes are dispatched in `src/server.ts:23-27` through `handleAuthRoute`, before the router. `/api/*` is already private to the service worker (`src/pwa/cache-rules.ts:32`).
- Home tiles that read rankings: `src/features/home/tile-features.ts:5-15`. Their runtime shape checks are in `tiles/tile-view-guards.ts:9-21`. The live tile shows a live dot only with a real stream (`tiles/live-stream.tsx:4-9`).

## Requirements

### Contract and sources

1. `pnpm api:sync` from the merged backend `develop` revision that contains phases 6 and 7. Commit the synced document, its recorded origin and digest, and the regenerated client.
2. `src/features/rankings/sources/rankings.ts` with `rankings-functions.ts`, `rankings-runtime.ts` and `map-rankings.ts`:
   - `load({ period })` reads `GET /v1/rankings/{period}?limit=100` through the root's templated `rankings` link and maps it to `RankingsView`. A 404 of type `ranking-not-published` maps to `state: "collecting"`.
   - `load({ tile })` returns the projections for D21: `top-repos` from the three periods (first 5 each), `rising` (largest `previousRank - rank` moves in the week ranking), and `languages` (the ranking's `languages`). It returns `{}` for `pulse` (no data, like `feed.ts` `tilesWithoutData`).
   - Responses go through the BFF public cache with `If-None-Match`.
3. `src/features/repos/sources/repositories.ts` with `repos-functions.ts`, `repos-runtime.ts` and `map-repository.ts`:
   - `kind: "repository"` reads the templated `repositories` link and maps the result to `RepositoryView`, passing an API 404 up as a problem with status 404.
   - `kind: "compare"` with 1-4 IDs reads each repository in parallel. If any answers 404, the whole load fails with 404 (frontend #63). With 0 IDs it calls no repository endpoint.
   - `candidates` come from the week ranking's first 10 rows in both cases.
   - Server function inputs are validated with the same owner and name patterns as the backend.
4. Map `trend`, `totals`, `dailyNetChange` and `weeklyRankHistory` into the phase 8 types, and leave `unstars`, `added` and `removed` absent. A null day in `dailyNetChange` stays null (a gap), never 0.

### Live updates

5. BFF route `GET /api/live/rankings` (new `src/server/live/rankings-stream.ts`, dispatched in `src/server.ts` next to the auth routes):
   - It answers only when `liveUpdates` is available. Otherwise it answers 404 with `Cache-Control: no-store`.
   - It fetches the API's `liveUpdates` href with `Accept: text/event-stream` and passes on only `Last-Event-ID`. It sends no cookie, no session token and no `Authorization` (an anonymous stream, FE-03).
   - It returns the upstream body as a stream with `Content-Type: text/event-stream` and `Cache-Control: no-store`. An upstream 503 passes through with `Retry-After`. Other upstream failures answer 502 with no body detail.
   - The browser disconnecting aborts the upstream fetch (`request.signal`).
   - A browser `EventSource` stops for good on any non-200 answer, such as a 429 or 503, so live updates in that tab would end until a reload. The hook therefore reopens the stream itself after an error, waiting the `Retry-After` the route passes on (or a backoff starting at 10 seconds) with jitter. Also find out which client address the API sees behind the Cloudflare Tunnel and the Worker: if every stream shares a few Worker addresses, the per-IP `/v1` limit applies to all of them together, and the owner is told before any limit changes.
   - Before coding, confirm with `ak-docs-seeker` how Cloudflare Workers handle a long streamed response: duration, CPU accounting, and whether idle streams are cut `[UNVERIFIED]`. Record the findings in the phase report. If the platform cannot hold a stream for 15 minutes, set the backend `MaxLifetime` to fit (a phase 7 option, no code change), with the owner told.
6. Client hook `src/app/live/use-ranking-events.ts`, mounted once in the `_app` shell when `liveUpdates` is available:
   - One `EventSource("/api/live/rankings")` per tab. It closes when the tab has been hidden for 5 minutes and reopens on visibility.
   - On `rankings-published` it invalidates the `featureScreenKey` entries of `rankings` and `repositories`.
   - It provides `LiveStreamContext` so the live indicator shows a true live state. Any highlight animation respects reduced motion (FE-07).
7. The `live` tile keeps its no-data body until its figures are defined (D21). The indicator still reflects the real stream.

## Files (frontend repo, owned by this phase)

- Create:
  - `src/features/rankings/sources/rankings.ts`, `src/features/rankings/{rankings-functions,rankings-runtime,map-rankings}.ts`
  - `src/features/repos/sources/repositories.ts`, `src/features/repos/{repos-functions,repos-runtime,map-repository}.ts`
  - `src/server/live/rankings-stream.ts`, `src/app/live/use-ranking-events.ts`
- Modify: `src/lib/api/features.ts`, `src/server.ts`, the `_app` shell component that hosts providers (`src/routes/_app.tsx` or its shell), `src/lib/api/generated/**` and the synced OpenAPI file (both generated only), and `src/i18n/messages/**` (vi and en) for any new string.
- Tests:
  - Unit `tests/unit/rankings-mapping.test.ts`, `tests/unit/repository-mapping.test.ts`: the problem-to-404 path, the collecting state, compare with one unknown repository giving 404, and compare with none making no call.
  - Unit `tests/unit/bff-live-stream.test.ts`: headers, only `Last-Event-ID` forwarded, no cookie or token upstream, the abort reaching upstream, 503 passed through, 502 on other failures, 404 when unavailable.
  - Extend `tests/unit/bff-server-only.test.ts` coverage to the new runtime files.
  - E2E (CI, no backend): extend `tests/e2e/bff/bff.spec.ts` so `/api/live/rankings` answers 404 with no API configured and no request leaves the origin.

## Steps

1. Branch `feature/rankings-sources-and-live-updates` after the backend phases 6 and 7 are merged into backend `develop`.
2. `pnpm api:sync`, regenerate, flip the three relations.
3. Write the sources and mappers with their unit tests, then the BFF stream and the hook with theirs.
4. Run locally against the backend (`--github-stand-in --seed-repositories`): open `/rankings`, a repository page and `/compare`. Call the Debug-only `POST /development/repositories/next-day` on the Ingestion loopback health port (phase 5) and watch the open page refresh.
5. Run the checks. Open a PR, and merge once CI is green.

## Release R3: frontend `v0.3.0`

After phase 10's local journey passes: `release/0.3.0`, changelog, the owner's agreement quoted (CORE-05), and the git agent merges, tags and merges back. The web app still has no production deploy (`docs/roadmap/roadmap.md`, Stage 3 status). Record that in the evidence and do not deploy it as part of this plan.

## Verification

- `pnpm tsc --noEmit`, `pnpm biome ci`, `pnpm vitest run`, `pnpm build` (the server-only marker check)
- `pnpm playwright test` (default projects)
- `bash scripts/check-conformance.sh` from the workspace (API-09 passes for both repositories)

## Acceptance criteria

- [ ] The `contract` job is green, and the synced contract is byte-identical to backend `develop`.
- [ ] With a local backend, rankings, a repository page with its star-history chart, and compare render real data in both locales.
- [ ] A publication refreshes an open rankings page with no reload, through `/api/live/rankings`.
- [ ] Unit tests prove the BFF stream sends no credential upstream and aborts with the browser.
- [ ] `v0.3.0` is tagged with the owner's quoted agreement.

## Docs impact

- Workspace `docs/architecture/overview.md` "Feature availability": `rankings`, `repositories` and `liveUpdates` are defined relations, and the live stream route. English and Vietnamese, in one workspace PR made in this phase.
- Frontend `README.md`: the `--seed-repositories` backend option for local runs.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The request middleware buffers or rewrites the streamed body (`src/server/middleware.ts`) | Medium | High | A unit test reads the first event before the upstream ends. Fix the middleware path only for this route, with its own test |
| Each open tab holds a Worker invocation and an API connection | Medium | Medium | Hidden-tab close after 5 minutes, the 15-minute lifetime and the backend cap |
| The tile projections disagree with the ranking page | Low | Low | Projections take rows from the same API response; unit tests compare them |

## Rollback

Revert the PR. Flipping the relations back to `expected` turns every screen back to its unavailable state.
