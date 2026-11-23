---
phase: 8
title: "Phase 8: Feed items and current-user API"
status: complete
priority: P1
effort: 1.5d
dependencies: [2, 6, 7]
group: E
repo: backend
branch: feature/feed-and-current-user-api
pr_title: "feat(api): serve feed items and the current user as HAL-FORMS"
---

# Phase 8: Feed items and current-user API

## Overview

Serve the read API the web frontend needs first, using the HAL-FORMS layer from phase 2, the Feed queries from phase 7 and the bearer validation from phase 6: the feed item collection with opaque cursor pagination, the feed item detail, the authenticated current user, and links to all of them from the root. Regenerate the committed OpenAPI 3.1 document; this is the contract the frontend plan syncs. Extend the k6 smoke to the new collection.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{api-contract,security,testing,observability}.md`, ADR 0010, the plan's [Contract handshake](./plan.md#contract-handshake) (this phase must match it exactly; any deviation is reported to the orchestrator before merge so the frontend plan can follow).
- After phase 2: `HalNegotiation`, `HalResults`, `CachePolicy`, `CursorCodec`, `Problems`, typed resources; the root C# type still called `Resource`.
- After phase 6: OpenIddict validation scheme, scope `api`, audience `ariadnev-feed-api`; query `GetCurrentUser`.
- After phase 7: `AddFeedModule()`, queries `ListFeedItems` and `GetFeedItem`, views.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (ASP.NET Core 10 OpenAPI security schemes and transformers), `ak-security`, `ak-web-testing` (k6), `ak-test`, `ak-code-review`.

## Resources

| Route | Name | Handler behaviour |
|---|---|---|
| `GET /v1` | `getRoot` | `_links`: `self` `/v1`; `feedItems` `{ href: "/v1/feed/items{?cursor,limit}", templated: true }`; `me` `/v1/me`; `openidConfiguration` `{ href: "/v1/.well-known/openid-configuration", type: "application/json" }`. Rename the C# type to `RootResource` now that this phase owns `Program.cs`; the OpenAPI component is renamed from `Resource` to `RootResource` with it. `oasdiff` must still report no error (a component name is not part of the wire format); say in the PR body that the frontend's generated type name changes at its next `api:sync`. |
| `GET /v1/feed/items` | `listFeedItems` | Query `cursor` (string, max 200 chars) and `limit` (int 1–50, default 20). Decode the cursor with `CursorCodec` (400 Problem `Invalid cursor`), validate the limit (400 Problem with the offending parameter in `errors`), dispatch `ListFeedItems`. Body `FeedItemCollection`: `pageSize`, `_embedded.items` (each a full `FeedItem` resource), `_links.self` (the exact request URL with the normalised query), `_links.next` only when `Next` is present. Cache policy `Public(60 s)` with ETag. |
| `GET /v1/feed/items/{id:guid}` | `getFeedItem` | Dispatch `GetFeedItem`; 404 Problem when absent. Body `FeedItem`: `id`, `title`, `excerpt`, `language`, `publishedAt`, `listedAt`; `_links.self`, `_links.original` (`href` original URL, `type: "text/html"`, `title` = item title), `_links.collection` `/v1/feed/items`; `_embedded.source` (`FeedSource`: `id`, `name`, `siteUrl`, `_links.self` omitted because sources have no endpoint yet; `_links.site` to `siteUrl`). Cache policy `Public(60 s)` with ETag. |
| `GET /v1/me` | `getCurrentUser` | Requires the validation scheme, scope `api` and audience. `sub` → `GetCurrentUser`; when the user no longer exists, 401 with `WWW-Authenticate: Bearer error="invalid_token"`. Body `CurrentUser`: `id`, `displayName`, `githubLogin`, `avatarUrl`, `_links.self`. Cache policy `PrivateNoStore`, `Vary: Authorization`. |

All four honour `Accept` negotiation (406 Problem), declare both HAL media types for 200, and declare `application/problem+json` for their error statuses (API-02, API-04). No `_templates` are emitted: these resources expose no actions yet, and HAL-FORMS clients read their absence as "no actions" (API-03).

## OpenAPI

1. Move the inline `Link` schema transformer from `Program.cs` into `Api/Hypermedia/HalOpenApi.cs` (`AddHalSchemas`) and call it.
2. Stable component names: `RootResource`, `FeedItemCollection`, `FeedItem`, `FeedSource`, `CurrentUser`, `Link`, `ProblemDetails`.
3. Document transformer adds security scheme `openIdConnect` named `oidc` with `openIdConnectUrl` `/v1/.well-known/openid-configuration`; operation transformer applies it with scope `api` to `getCurrentUser` only.
4. Operation IDs equal the route names above; summaries and descriptions in English.
5. Build regenerates `api/openapi/v1.json`; `oasdiff breaking` against `develop` must report no error (additions only).

## Files owned

- Create: `src/AriadnevFeed.Api/Feed/{FeedItemEndpoints,FeedItemResources,FeedItemMapping}.cs`, `src/AriadnevFeed.Api/Identity/CurrentUserEndpoint.cs`, `src/AriadnevFeed.Api/Hypermedia/HalOpenApi.cs`
- Modify: `src/AriadnevFeed.Api/Hypermedia/{RootEndpoint,RootLinks,Resource}.cs` (rename to `RootResource.cs`), `src/AriadnevFeed.Api/Program.cs` (register `AddFeedModule`, map endpoints, OpenAPI helpers), `api/openapi/v1.json` (regenerated)
- Modify or create: `tests/AriadnevFeed.Api.ContractTests/**`, `tests/AriadnevFeed.Api.IntegrationTests/Feed/**`, `tests/AriadnevFeed.Api.IntegrationTests/Identity/CurrentUserTests.cs`
- Modify: `load/smoke.js`; README section "API" (resource list, example `curl` with `Accept`, pagination and caching rules) and its Vietnamese copy

## Implementation steps

1. Worktree from backend `develop` with phases 2, 6 and 7 merged; branch `feature/feed-and-current-user-api`.
2. Write contract and integration tests first.
3. Mapping from views to resources in `FeedItemMapping` (pure functions, unit-testable from `Api.ContractTests`).
4. Endpoints, root links, OpenAPI helpers; build; review the contract diff line by line against the handshake.
5. Extend `load/smoke.js`: a second request per iteration to `/v1/feed/items?limit=20` with checks for status 200 and `_links.self`; thresholds unchanged (`http_req_failed rate==0`, `p(95)<100`, `checks rate==1`). Run against `aspire run` with the approved source ingested. Never relax a threshold (TEST-02); if p95 fails, profile and fix.
6. README "API" in both languages. Validation; `ak-security` (no personal data in feed responses; `/v1/me` cache headers; error bodies); `ak-code-review`; hand over.
7. After merge, the orchestrator notifies the frontend plan that `api/openapi/v1.json` on backend `develop` carries the Stage 1A contract (frontend runs `pnpm api:sync`).

## Tests

| Layer | Test |
|---|---|
| Contract (`Api.ContractTests`) | Generated equals committed; operations `getRoot`, `listFeedItems`, `getFeedItem`, `getCurrentUser` exist with both HAL media types on 200 and `application/problem+json` on errors; component schemas present with required `_links.self`; `oidc` security scheme only on `getCurrentUser`; root response has the four links; `oasdiff breaking` from the seed and from the previous contract report no error |
| Integration (`Api.IntegrationTests/Feed`, real Postgres via `PlatformContainers`; feed rows inserted through the real `FeedEntryDiscoveredProcessor` in the test, not hand-written SQL) | List default limit 20; `limit=0`, `limit=51`, `limit=abc` → 400 Problem; tampered cursor → 400 Problem; following `_links.next` walks every item once in order; `_links.next` absent on the last page; detail 200 with `_embedded.source` and `_links.original`; unknown ID 404 Problem; `If-None-Match` with the returned ETag → 304 with no body; HAL vs HAL-FORMS negotiation; `Vary: Accept` |
| Integration (`Api.IntegrationTests/Identity/CurrentUserTests`) | Token obtained through the phase 6 flow (reuse its GitHub stand-in helper) → `/v1/me` 200 with the linked user and `Cache-Control: private, no-store`; no token → 401 with `WWW-Authenticate: Bearer`; token without scope `api` → 403; token for a deleted user → 401 `invalid_token`; the local sign-in cookie alone → 401 |
| Load (k6) | `load/smoke.js` passes on the local AppHost with ingested data |

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/feed-and-current-user-api`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(api): serve feed items and the current user as HAL-FORMS` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
git diff --stat -- api/openapi/v1.json
git show origin/develop:api/openapi/v1.json > /tmp/base-openapi.json
oasdiff breaking /tmp/base-openapi.json api/openapi/v1.json --fail-on ERR
oasdiff breaking .policy/contracts/openapi-seed-v1.json api/openapi/v1.json --fail-on ERR
docker run --rm -v "$PWD:/work:ro" -w /work \
  stoplight/spectral:6.17.1@sha256:3b05e6cd9d43375c454cc0c022e91b3285851043b05c3e738342ea3f84cde76d lint api/openapi/v1.json
dotnet test --project tests/AriadnevFeed.Api.ContractTests
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
dotnet test --solution AriadnevFeed.slnx
aspire run --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj &   # use the harness background runner; stop it afterwards
curl --fail -H 'Accept: application/prs.hal-forms+json' 'http://localhost:18081/v1/feed/items?limit=5'
k6 run load/smoke.js
bash tools/check-packages.sh && bash tools/check-licences.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): green locally and in CI (including the `contract` job's regenerate-and-diff, `oasdiff` and Spectral); README in both languages; PR body contains the contract diff summary and a statement that it matches the handshake. Stop the AppHost you started.

## Risks

| Risk | Mitigation |
|---|---|
| Contract drifts from the handshake the frontend plan already uses | Step 4 line-by-line check; any change reported before merge |
| ETag on lists changes on every new item | Expected; `max-age=60` bounds revalidation traffic |
| `/v1/me` cached by a shared cache | `private, no-store` and `Vary: Authorization`; tested |
| Spectral or the generator rejects a relative `openIdConnectUrl` | Report it to the orchestrator; do not hard-code a host name into the contract without a decision |
| An item's original URL is not http or https | The domain rejects it at ingestion (phase 5); this phase adds a contract test that `_links.original.href` is an absolute http or https URL, since the frontend renders it as a link |

## Rollback

Revert the squash commit; the contract file returns to its previous state. If the frontend already synced it, the frontend reverts its sync commit in the same window (API-09 order: backend first).
