---
phase: 6
title: "Phase 6: Rankings, repository and star-history API"
status: done-with-open-check
priority: P1
effort: 2.5d
dependencies: [5]
---

# Phase 6: Rankings, repository and star-history API

## Goal

`/v1` serves the published rankings, one repository with its figures, and its star history, as HAL-FORMS resources with cursors, ETags and Problem Details. The root resource advertises `rankings` and `repositories`. The committed OpenAPI document changes additively only.

## Decisions used

D6-D14 (what the figures mean and which exist), D21 (the `languages` aggregate on the day ranking).

## Context

- Endpoint pattern: `backend/src/AriadnevFeed.Api/Feed/FeedItemEndpoints.cs` has route names, `HalNegotiation.TryNegotiate`, a `Dispatcher` query, `HalResults.Ok` with a `CachePolicy`, `ProducesProblem`, and cursor validation (`MaxCursorLength`, `CursorCodec`).
- Root: `Hypermedia/RootLinks.cs:5-9` and `RootEndpoint.cs:17-28`. A new required link property in the response is additive for clients. `oasdiff breaking` in the `contract` job decides, and it must pass without exceptions.
- Mapping: `/v1` group in `Program.cs:98-110`. The rate limiter (`Hosting/RateLimitSetup.cs`) already covers the group.
- API-05 asks for opaque cursors on collections, and API-06 for an `ETag` and `If-None-Match`. API-08 says the OpenAPI document is generated, never edited by hand.

## Contract

| Method and path | Resource | Cache |
|---|---|---|
| `GET /v1/rankings/{period}{?cursor,limit}` (`period` = `day`, `week`, `month`) | `Ranking` | `public, max-age=300` with a strong ETag |
| `GET /v1/repositories/{owner}/{name}` | `Repository` | `public, max-age=300` with a strong ETag |
| `GET /v1/repositories/{owner}/{name}/star-history{?cursor}` | `StarHistory` | `public, max-age=3600` with a strong ETag |

Root links added: `rankings` → `/v1/rankings/{period}{?cursor,limit}` (templated) and `repositories` → `/v1/repositories/{owner}/{name}` (templated). Phase 7 adds `liveUpdates`.

**Ranking**:
- Properties: `period`, `asOf` (date), `windowStart` (date), `snapshotAt`, `publishedAt`, `eligibleCount`, `trackedCount`.
- `languages`: up to 8 `{language, gain}` summed over the stored rows, on every period (feeds the home tile, D21).
- `_embedded.entries[]` of `RankingEntry`: `rank`, `previousRank`, `gain`, `growthPercent` (null when the ratio is null), `starsAtStart`, `starsAtEnd`, and `_embedded.repository` (`RepositorySummary`).
- `_links`: `self`, `next` (opaque cursor over `rank`; at most 100 rows reachable, D8), and `repository` (templated).
- `limit` defaults to 50 with a maximum of 100. When no publication includes the period yet, the response is 404 Problem Details with type `…/ranking-not-published`, so the frontend can show "collecting history".

**RepositorySummary** (embedded):
- Properties: `fullName`, `owner`, `name`, `description`, `language`, `topics`, `stars`, `gains` `{day, week, month}` (each null without a baseline), `trend` (the last 90 daily totals, oldest first, null before tracking), `trendEndsOn`.
- `_links`: `self` and `original` (`https://github.com/{owner}/{name}`).

**Repository**:
- Everything in the summary, plus `forks`, `licence`, `homepage`, `trackedSince`, `archived`, `snapshotAt` and `updatedAt`.
- `weeklyRank` `{current, previous, eligible}` or null.
- `weeklyRankHistory`: 30 entries of a number or null.
- `dailyNetChange`: 30 entries of an integer or null (null for a day without a stored count), replacing the unstars flow (D10).
- `_embedded.related`: up to 4 `RepositorySummary` (D13).
- `_links`: `self`, `starHistory`, `rankings` and `original`.
- Lookup is by `full_name_key`, then by `repository_aliases` (D14). An alias answers 200 with the canonical `self` link. Unknown, `gone` or `excluded` repositories answer 404 Problem Details, and `gone` or `excluded` ones are left out of rankings, language totals and related lists. A malformed owner or name answers 400.

**StarHistory**:
- Properties: `fullName`, `from`, `to`, `points[]` `{date, stars}` (daily, or Mondays only beyond 13 months, D13), and `trackedSince`.
- Newest window first, at most 366 days per page.
- `_links`: `self` and `previous` (an opaque cursor encoding the window end; no offsets).

Compare needs no endpoint: the BFF reads up to four `Repository` resources (phase 9). Fewer contract surfaces, and the API's 404 drives the compare 404.

## Files (backend repo, owned by this phase)

- Create in `src/AriadnevFeed.Application/Repositories/Queries/`: `GetRanking*.cs`, `GetRepository*.cs`, `GetStarHistory*.cs`, the view records, `IRepositoryReader.cs`.
- Create in `src/AriadnevFeed.Infrastructure/Repositories/`: `RepositoryReader.cs` (parameterised Npgsql commands, since Dapper is not a dependency; one query per resource plus one for related rows and the 90-day trends of a page in a single `ANY(@ids)` query, so a page costs a fixed number of round trips).
- Create in `src/AriadnevFeed.Api/Repositories/`: `RankingEndpoints.cs`, `RepositoryEndpoints.cs`, the resource, link and embedded records, and `RepositoryMapping.cs`.
- Modify: `Api/Program.cs` (map after line 110), `Hypermedia/RootLinks.cs`, `Hypermedia/RootEndpoint.cs`, `Hypermedia/Problems.cs` (the `ranking-not-published` type), `api/openapi/v1.json` (regenerated by the build, never edited by hand), `load/smoke.js` (add a ranking, a repository and a star-history request with thresholds like the feed's).
- Tests:
  - Contract `tests/AriadnevFeed.Api.ContractTests/RepositoriesContractTests.cs`: required properties and links, templated root links, `OpenApiContractTests` still green.
  - Contract `RepositoryMappingTests.cs`: nulls, D10 and D13 shapes.
  - Integration `tests/AriadnevFeed.Api.IntegrationTests/Repositories/RepositoriesApiTests.cs` with real PostgreSQL seeded through the Infrastructure stores:
    - Both media types, and 406 on others.
    - `ETag` and 304.
    - Cursor round trip, a bad cursor gives 400, and `limit` bounds hold.
    - Unknown repository 404 and malformed name 400 as `application/problem+json`.
    - Alias resolution; a `gone` repository gives 404; the ranking before publication gives 404 `ranking-not-published`.
    - A fixed number of SQL commands per request (Npgsql command counter).

## Steps

1. Branch `feature/rankings-api`.
2. Write the queries and the reader. Check with `EXPLAIN` that the per-page queries use the phase 2 indexes.
3. Write the endpoints, the mappings and the root links. Regenerate `api/openapi/v1.json` through the build.
4. Run `oasdiff breaking` against `develop` locally, the way the `contract` job does (`ci.yml:86-90`).
5. Write the tests, extend k6, run the checks, open a PR, and merge once CI is green.

## Verification

- `dotnet test tests/AriadnevFeed.Api.ContractTests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Api.IntegrationTests`
- `oasdiff breaking` with the pinned 1.39.0 shows no breaking change. The `contract` CI job is green.
- `ak host gate -- k6 run load/smoke.js` against a local stack seeded with `--seed-repositories`.

## Acceptance criteria

- [x] `GET /v1` carries `rankings` and `repositories`, and the frontend can detect both.
- [x] All three resources pass the media-type, ETag, cursor and Problem Details tests.
- [x] The OpenAPI diff is additive, and the contract job is green.
- [ ] A ranking page of 100 rows answers within the k6 threshold used for the feed. Open: the local stand-in tracks 40 repositories, so the k6 smoke on 2026-12-15 measured a 38-row page (p95 32.5 ms against the 100 ms threshold). The 100-row page is covered for shape and command count by the integration tests only; measure it with k6 once the deployed host has 100 or more ranked rows (phase 10).

## Docs impact

- Workspace `docs/architecture/overview.md`: the rankings read path. English and Vietnamese, in one workspace PR made in this phase.
- No change to API rules beyond phase 1.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The 90-point trend for 100 rows makes responses heavy (about 50 KB) | Medium | Low | One batched query, a public cache with a 300-second max age, and ETag revalidation in the BFF public cache |
| `oasdiff` flags the new required root links as breaking | Low | Medium | Prove it locally first. If flagged, ask the owner before any exception; never loosen the check (CORE-13) |
| Case-insensitive lookups miss because of Unicode in names | Low | Low | The name regex allows only ASCII, matching GitHub's rules |

## Rollback

Revert the PR on `develop`. The endpoints are additive, and the frontend still treats the relations as expected (unavailable) until phase 9.
