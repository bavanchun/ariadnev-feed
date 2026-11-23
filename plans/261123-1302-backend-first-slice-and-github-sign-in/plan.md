---
title: "Backend first slice and GitHub sign-in"
description: "Stage 1A: one approved RSS item flows through the outbox, RabbitMQ and Ingestion into PostgreSQL and out of the HAL-FORMS API, with a trace in Grafana, GitHub sign-in through OpenIddict, Renovate enabled, and backend release v0.2.0."
status: in-progress
priority: P1
effort: 15.5d
branch: develop
tags: [backend, messaging, identity, api, renovate]
blockedBy: [261122-1512-foundation-scaffold-and-governance]
blocks: []
created: 2026-11-23
---

# Backend first slice and GitHub sign-in

## Overview

This plan delivers Stage 1A of the [roadmap](../../docs/roadmap/roadmap.md). Stage 0 is complete: all four repos released `v0.1.0`, and backend `develop` is at `947008a`. The backend already has the thin dispatcher, the transactional outbox, the inbox consumer, a HAL-FORMS root resource, generated OpenAPI 3.1, six test projects and the Aspire AppHost. This plan builds the first real product path on top of that scaffold.

Exit evidence, from the roadmap:

1. One RSS item from the approved source traverses the transactional outbox, RabbitMQ and the Ingestion host into PostgreSQL, then appears in the REST HAL-FORMS API.
2. A trace of that path is visible in Grafana.
3. GitHub sign-in works through OpenIddict.
4. Renovate is enabled after the owner installs its app.

The plan also delivers the read API the web frontend needs first: the feed item list and detail (HAL-FORMS, opaque cursor pagination, ETag) and the authenticated current-user resource. A separate frontend plan consumes this contract; see [Contract handshake](#contract-handshake). This plan contains no frontend work.

Production-grade means: real code paths, the test layers the rules require (TEST-01), no fake data or mocks to pass checks (CORE-10), and the open backend issues #8, #9, #10 and #12 fixed before the first real event type ships.

## Decisions from the project lead

The owner delegated full authority for this stage to the project lead. These decisions were recorded on 2026-11-23 and every phase follows them. Where a rule asks for the owner's agreement (CORE-05, CORE-16, GIT-05, an ADR approval), the PR body quotes the matching decision followed by "approved by the project lead under the owner's delegated authority, 2026-11-23".

| Decision | What it settles |
|---|---|
| CI edit for issue #12 | The backend `.github/workflows/ci.yml` change in phase 4 (job timeouts and the per-context migration check) is approved (CORE-16). |
| Policy bundle follow-on | The frontend plan adds `OFL-1.1` to the library tier (approved). GIT-06 then requires each child repo to re-sync `.policy/` and move the pinned policy SHA in its `ci.yml`. Those one-line workflow edits in backend and infra (phase 11) are covered by the same approval. |
| First RSS source | **web.dev Blog** is the approved first source: feed `https://web.dev/static/blog/feed.xml`, site `https://web.dev/blog/`, language `en`, poll every 60 minutes, excerpt permitted up to 500 characters. Reason: an explicit RSS 2.0 feed whose items carry a publisher-written plain-text summary, developer-relevant, and every article page states "the content of this page is licensed under the Creative Commons Attribution 4.0 License" (terms: `https://developers.google.com/site-policies`), which permits storing and showing title, link, date and an excerpt with attribution. Attribution is given by the source name and the link to the original page. Checked on 2026-11-23: the feed answers `200`, sends `Last-Modified`, holds 10 items of about 5 KB in total. |
| BFF client secret | The project lead generates `ARIADNEV_WEB_CLIENT_SECRET` into the `ak secrets` vault. It is not an owner action. |
| ADR approval | The project lead approves ADRs 0025, 0026 and 0027 in the PRs that add them. |
| Development sign-in | The backend offers a development-only sign-in path (the GitHub stand-in, phase 6) so automated tests and the frontend journey reach member pages without a GitHub account. Reason: SEC-04 and FE-03 name end-to-end tests that need a signed-in session, and they must not wait for a person. |
| Release | After the exit evidence (phase 10), cut backend `v0.2.0` through `release/0.2.0` into `main` with a merge commit, then merge `main` back into `develop` with a merge commit (CORE-04, GIT-02). The owner's agreement to that merge into `main` is pre-granted for this stage; the release PR quotes it (CORE-05). Phase 12 does this. |
| Execution roles | A Gemini orchestrator (`agy`) dispatches one worker per phase. Workers never commit, push, open PRs or merge. A separate Codex git agent does every commit, PR and merge. See [Execution roles](#execution-roles). |

## Scope

| In this plan | Out of this plan |
|---|---|
| Outbox and inbox hardening (issues #8, #9), trace context carried through the outbox, messaging metrics | Hacker News, GitHub Releases, dev.to and more RSS sources (Stage 4) |
| Cheap public health route with dependency checks off the public path (issue #10); CI job timeouts (issue #12) | Rate limiting of public routes (Stage 7) |
| Per-module PostgreSQL schemas with one shared transaction across module `DbContext`s | Rankings, star snapshots, SSE (Stage 2) |
| `Ingestion` module: approved RSS sources, polite polling, parsing, outbox event | Admin UI or API for managing sources (Stage 5) |
| `Feed` module: idempotent read model of feed items | Google and email sign-in, MCP client registration (later stages) |
| `Identity` module: ASP.NET Core Identity, OpenIddict server, GitHub sign-in via the OpenIddict client | The BFF, session store and any frontend change (frontend plan) |
| Read API: `GET /v1/feed/items`, `GET /v1/feed/items/{id}`, `GET /v1/me`, root links, regenerated OpenAPI | Production deployment, certificates, DNS (Stage 9) |
| Renovate configuration for workspace, backend and infra; enabled after owner installs the app | Renovate for container images and checksum-pinned CLI tools (stay manual) |
| ADRs, rule and architecture doc updates in English and Vietnamese | Releases of the workspace and infra repos (they stay on `develop`; not part of the release decision) |
| Policy bundle re-sync in backend and infra after the font licence change (GIT-06) | |
| Backend release `v0.2.0` after the exit evidence | |

## Phases

| # | Phase | Repo | Group | Depends on | Branch | Status |
|---|---|---|---|---|---|---|
| 1 | [Harden outbox and inbox delivery](./phase-01-harden-outbox-and-inbox-delivery.md) | backend | A | none | `feature/harden-outbox-and-inbox-delivery` | Complete |
| 2 | [Generalise the HAL-FORMS resource layer](./phase-02-hal-forms-resource-layer.md) | backend | A | none | `feature/hal-forms-resource-layer` | Complete |
| 3 | [Split public and internal health checks](./phase-03-split-health-checks.md) | backend | A | none | `bugfix/cheap-public-health-endpoint` | Complete |
| 4 | [Module databases and shared transactions](./phase-04-module-databases-and-shared-transactions.md) | backend | B | 1, 3 | `feature/module-databases-and-shared-transactions` | Complete |
| 5 | [RSS ingestion into the outbox](./phase-05-rss-ingestion.md) | backend | C | 4 | `feature/rss-ingestion` | Complete |
| 6 | [GitHub sign-in through OpenIddict](./phase-06-github-sign-in-through-openiddict.md) | backend | C | 4 | `feature/github-sign-in` | Complete |
| 7 | [Feed read model](./phase-07-feed-read-model.md) | backend | D | 5 | `feature/feed-read-model` | Complete |
| 8 | [Feed items and current-user API](./phase-08-feed-and-current-user-api.md) | backend | E | 2, 6, 7 | `feature/feed-and-current-user-api` | Complete |
| 9 | [Renovate](./phase-09-renovate.md) | workspace, backend, infra | A | none (owner install only for its last check) | `chore/renovate` in each repo | Complete |
| 10 | [Slice verification and documentation](./phase-10-slice-verification-and-docs.md) | workspace (+ evidence runs in backend) | F | 1–9, 11 | `docs/first-backend-slice` | Complete |
| 11 | [Policy bundle re-sync](./phase-11-policy-bundle-resync.md) | backend, infra | C | 4, and the frontend plan's phase 2 merged in the workspace | `chore/policy-bundle-font-licence` in each repo | Complete |
| 12 | [Release v0.2.0](./phase-12-release-v0-2-0.md) | backend | G | 10 | `release/0.2.0` | Complete |

Every phase file states its `branch` and `pr_title` in its front matter and repeats them under "Roles and hand-off".

### Execution order for the orchestrator

```text
Group A (parallel):  1, 2, 3, 9        disjoint files (see File ownership)
Group B:             4                 after 1 and 3 are merged into backend develop
Group C (parallel):  5, 6              after 4 is merged
Group D:             7                 after 5 is merged (6 may still be running)
                     11                any time after 4 is merged and the workspace policy change
                                       (frontend plan phase 2) is merged; it never blocks 5, 6, 7 or 8
Group E:             8                 after 2, 6 and 7 are merged
Group F:             10                after 8, 9 and 11 are merged
Group G:             12                after 10 is merged and the exit evidence is recorded
```

Each worker starts its worktree from the current `develop` of its repo after its dependencies merged. The git agent squash-merges each PR into `develop` only after CI is green (CORE-04, CORE-12).

## Execution roles

| Role | Who | Does | Never does |
|---|---|---|---|
| Orchestrator | Gemini (`agy`) | Dispatches one worker per phase with the phase file and this plan; checks hand-offs against the phase's done criteria; tells the git agent when a change set is ready; relays blockers to the project lead | Edits product files; commits |
| Worker | One per phase, started by the orchestrator | Executes the phase file in its own worktree; runs the validation; ends with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the changed-file list and a PR body draft | Commits, pushes, opens a PR, merges, edits files the phase does not own |
| Git agent | Codex | Creates the branch named in the phase, commits (Conventional Commits, English, no AI mention, CORE-03), opens the PR with the phase's `pr_title` into `develop`, waits for CI, squash-merges; for phase 12 uses merge commits as that phase says | Changes file content beyond conflict resolution by rebase and lock-file regeneration |
| Project lead | Holds the owner's delegated authority | Answers questions, approves ADRs and the decisions above | |
| Owner | | Only the three actions under [Prerequisites](#prerequisites) | |

Rules that follow from the roles:

- The agent guard is a Claude Code hook; it does not run for Gemini workers or the Codex git agent (AGENT-05). The rules still bind them: no hook bypass, no push to `main` or `develop`, no hand edit of `.policy/`, and a workflow edit only where this plan records the agreement (phases 4 and 11).
- When a listed `ak-*` skill is not installed in the worker's runtime, the worker follows the rule that skill implements (AGENT-01 lists them) and says so in its hand-off.
- A phase of 2 days or more (5 and 6) may be too large for one worker session. A worker that runs low on context stops at a step boundary and reports `DONE_WITH_CONCERNS` with the steps completed; the orchestrator starts a fresh worker on the same branch. One PR per phase either way.
- A phase that reaches an owner-only prerequisite finishes and tests everything else first, then reports the blocker; it never stalls waiting.

## Coordination rules

- One worker per phase, one worktree per phase, created with `ak-worktree` from the repo's `develop` (backend worktrees under `backend/`'s own git, workspace worktrees from the workspace repo). The main checkouts stay on `develop`.
- Workers leave changes uncommitted on the phase branch. The git agent commits with Conventional Commits in English, no AI mentions, and no plan IDs, phase numbers, rule codes or finding codes in commit messages, code names, test names or comments (CORE-03, CORE-08). Issue references go in the PR body as `Fixes #8` (allowed: PR bodies are not commits).
- Every phase that adds a package: verify current version and licence with `ak-docs-seeker` before pinning; pin exactly in `Directory.Packages.props`; regenerate lock files; run `tools/check-packages.sh` and `tools/check-licences.sh` (CORE-01, CORE-09, DEP-01, DEP-02).
- `ak-debug` before fixing any failure whose cause is not proven (AGENT-01). Stop and report when blocked (AGENT-03); never loosen a check (CORE-13, TEST-02).
- Backend `README.md` has one section per concern. A phase edits only the sections it names, and updates `docs/vi/_root/README.md` in the same PR with a refreshed `source_sha256` (DOC-02).
- `api/openapi/v1.json` is regenerated by build, never edited by hand (API-08). Only phases 2 and 8 change it.
- Changing `.github/workflows/ci.yml` needs agreement (CORE-16). Only phases 4 and 11 do it, and both agreements are recorded under [Decisions from the project lead](#decisions-from-the-project-lead); each PR body quotes its line. Phase 11 never runs while phase 4's PR is open, because both edit backend `ci.yml`.
- Microsoft packages aligned with the runtime stay on the `10.0.x` band (ADR 0005). `11.0.0` is on NuGet since November 2026; never pin it.
- **Shared workspace files with the frontend plan.** Both plans edit `docs/rules/dependencies-and-licences.md` (this plan's phase 9, the frontend plan's phase 2), `docs/rules/enforcement-matrix.md`, `docs/rules/security.md`, `docs/architecture/overview.md` and `docs/roadmap/roadmap.md` (this plan's phase 10, the frontend plan's phase 20), each with a Vietnamese copy that carries `source_sha256`. The git agent merges workspace PRs one at a time; the later PR rebases, re-applies its edit to the merged text and refreshes every affected `source_sha256` before CI runs.
- **ADR numbers are reserved across both plans** so parallel work cannot collide: the frontend plan uses 0022 (web design system stack), 0023 (BFF session store) and 0024 (OFL-1.1 for fonts); this plan uses 0025 (Renovate, phase 9), 0026 (module schemas and the outbox path, phase 10) and 0027 (tokens for the BFF through OpenIddict, phase 10). A number may land before a lower one; that is expected.

## File ownership

| Phase | Owns (backend paths relative to `backend/`) |
|---|---|
| 1 | `src/AriadnevFeed.Infrastructure/Platform/{Outbox,OutboxMessage,OutboxPublisher,InboxConsumer,InboxMessage,BrokerQueues,EventDelivery,IEventDelivery,PlatformDbContext}.cs`, new `Platform/MessagingTelemetry.cs`, `Platform/TraceContext.cs`, new migration under `Platform/Migrations/`, `tests/AriadnevFeed.Ingestion.IntegrationTests/**` messaging tests, README section "Messaging" |
| 2 | `src/AriadnevFeed.Api/Hypermedia/**`, `tests/AriadnevFeed.Api.ContractTests/**`, new `tests/AriadnevFeed.Api.IntegrationTests/HypermediaTests.cs`, `api/openapi/v1.json` (not `Program.cs`) |
| 3 | `src/AriadnevFeed.ServiceDefaults/**`, `src/AriadnevFeed.Infrastructure/Platform/{RabbitMqHealth,PostgresHealth,ValkeyHealth,PlatformReadiness,PlatformServices}.cs`, new `Platform/BrokerConnection.cs`, `src/AriadnevFeed.Api/Program.cs` (health mapping only), `src/AriadnevFeed.Ingestion/IngestionHost.cs`, `src/AriadnevFeed.AppHost/Program.cs`, `tests/AriadnevFeed.Api.IntegrationTests/ApiHealthTests.cs`, `load/smoke.js` (health only if touched), README section "Run locally" |
| 4 | `src/AriadnevFeed.Infrastructure/Platform/{CommandTransaction,PlatformServices,PlatformDbContext,PlatformDbContextFactory,InboxConsumer,Outbox}.cs`, new `src/AriadnevFeed.Infrastructure/Persistence/**`, `src/AriadnevFeed.Ingestion/Program.cs`, `tests/Support/**`, `tests/AriadnevFeed.ArchitectureTests/**`, new `tools/check-migrations.sh`, `.github/workflows/ci.yml`, new `tests/AriadnevFeed.Ingestion.IntegrationTests/SharedTransactionTests.cs`, README section "Verify" |
| 5 | `src/AriadnevFeed.{Domain,Application,Infrastructure}/Ingestion/**`, `src/AriadnevFeed.Ingestion/{IngestionHost.cs,SourcePollingService.cs,appsettings.json}` (sources list committed empty), `tests/AriadnevFeed.Domain.Tests/Ingestion/**`, `tests/AriadnevFeed.Application.Tests/Ingestion/**`, `tests/AriadnevFeed.Ingestion.IntegrationTests/Ingestion/**`, `Directory.Packages.props` + lock files, README section "Feed sources" |
| 6 | `src/AriadnevFeed.{Domain,Application,Infrastructure}/Identity/**`, new `src/AriadnevFeed.Api/Identity/**`, `src/AriadnevFeed.Api/{Program.cs,appsettings*.json}`, `src/AriadnevFeed.AppHost/Program.cs` and its project file, new `tests/Support/GitHubStandIn/**` (runnable stand-in used by tests and by the AppHost development sign-in), `tests/AriadnevFeed.*.Tests/Identity/**`, `tests/AriadnevFeed.Api.IntegrationTests/Identity/**`, `Directory.Packages.props` + lock files, the solution file, README section "Sign-in" |
| 7 | `src/AriadnevFeed.{Domain,Application,Infrastructure}/Feed/**`, `src/AriadnevFeed.Ingestion/IngestionHost.cs` (module registration lines), `src/AriadnevFeed.Ingestion/appsettings.json` (the approved source), `tests/AriadnevFeed.*.Tests/Feed/**`, `tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/**`, README section "Feed sources" |
| 8 | new `src/AriadnevFeed.Api/Feed/**`, `src/AriadnevFeed.Api/Identity/CurrentUserEndpoint.cs`, `src/AriadnevFeed.Api/Hypermedia/RootEndpoint.cs` (links), `src/AriadnevFeed.Api/Program.cs` (endpoint mapping, OpenAPI security scheme), `api/openapi/v1.json`, `tests/AriadnevFeed.Api.ContractTests/**`, `tests/AriadnevFeed.Api.IntegrationTests/Feed/**`, `load/smoke.js`, README section "API" |
| 9 | workspace `renovate/default.json`, workspace `renovate.json`, `docs/adr/0025-update-dependencies-with-renovate.md`, `docs/rules/dependencies-and-licences.md`, `docs/rules/enforcement-matrix.md` and their `docs/vi/` copies; backend `renovate.json`; infra `renovate.json` |
| 10 | workspace `docs/adr/0026-*.md`, `docs/adr/0027-*.md`, `docs/architecture/overview.md`, `docs/roadmap/roadmap.md`, `docs/rules/{data-and-messaging,observability,security,api-contract}.md`, `docs/rules/enforcement-matrix.md` (after phase 9 merged) and their `docs/vi/` copies, `plans/261123-1302-backend-first-slice-and-github-sign-in/reports/**`; backend `AGENTS.md` + `docs/vi/_root/AGENTS.md` |
| 11 | backend `.policy/**` (written by `policy/sync.sh` only) and the `uses:` SHA of the `policy` job in backend `.github/workflows/ci.yml`; the same two things in infra |
| 12 | backend `CHANGELOG.md` (generated by git-cliff on `release/0.2.0`), the tag `v0.2.0`, this plan's `reports/release-0.2.0.md` |

Phase 1 does not own `PlatformServices.cs`. If it cannot avoid a registration, it may change only the body of `AddPlatformMessaging` there, while phase 3 changes only `AddPlatform`; the two hunks do not overlap and the second PR rebases.

Shared files touched by serial phases only: `.github/workflows/ci.yml` (4 then 11), `PlatformServices.cs` (3 then 4), `InboxConsumer.cs` (1 then 4), `IngestionHost.cs` (3, then 5, then 7), `Api/Program.cs` (3, then 6, then 8), `AppHost/Program.cs` (3 then 6), `Ingestion/appsettings.json` (5 then 7), `docs/rules/enforcement-matrix.md` (9 then 10), `Directory.Packages.props` (5 and 6 run in parallel: each adds its own lines; the second PR to merge rebases and re-runs `dotnet restore --force-evaluate` to refresh lock files).

## Contract handshake

What the frontend plan can rely on, and when it lands on backend `develop`. The frontend runs `pnpm api:sync` only after the phase that changes `api/openapi/v1.json` has merged.

### REST resources (in the OpenAPI document)

| Endpoint | Media types | Auth | Schema (component name) | Lands in |
|---|---|---|---|---|
| `GET /v1` | `application/prs.hal-forms+json`, `application/hal+json` | none | `RootResource` (the component is named `Resource` until phase 8 renames it; the frontend's generated type name changes at that sync): `_links.self`, `_links.feedItems` (templated `/v1/feed/items{?cursor,limit}`), `_links.me`, `_links.openidConfiguration` | links in phase 8 (shape refactor in phase 2 keeps `_links.self`) |
| `GET /v1/feed/items?cursor&limit` | both HAL types | none | `FeedItemCollection`: `_links.self`, `_links.next` (present only when more items exist), `_embedded.items[]` of `FeedItem`, `pageSize` | 8 |
| `GET /v1/feed/items/{id}` | both HAL types | none | `FeedItem`: `id` (UUID v7), `title`, `excerpt` (plain text, nullable), `language` (`vi` or `en`), `publishedAt` (RFC 3339, nullable), `listedAt` (RFC 3339), `_links.self`, `_links.original` (`type: text/html`), `_links.collection`, `_embedded.source` (`FeedSource`: `id`, `name`, `siteUrl`, `_links.site`) | 8 |
| `GET /v1/me` | both HAL types | `Authorization: Bearer <access token>` with scope `api` | `CurrentUser`: `id` (UUID v7, equals the token `sub`), `displayName`, `githubLogin`, `avatarUrl` (nullable), `_links.self` | 8 |
| Errors on all of the above | `application/problem+json` | | RFC 9457 `ProblemDetails`; `400` invalid cursor or limit; `401` with `WWW-Authenticate: Bearer` (missing, invalid or expired token, or a deleted user); `403` token without scope `api`; `404`; `406` unsupported `Accept` | 8 (406 in 2) |

Rules the frontend can depend on:

- Pagination: `limit` 1–50, default 20. `cursor` is opaque; the frontend only follows `_links.next.href`. Order is newest first by `listedAt`, then `id`. A cursor stays valid for at least 24 hours and survives new items being added at the head.
- Caching: feed resources return a strong `ETag` and `Cache-Control: public, max-age=60`, and answer `If-None-Match` with `304`. `/v1/me` returns `Cache-Control: private, no-store` and no `ETag`.
- `Vary: Accept` on every HAL response; `Vary: Authorization` on `/v1/me`.
- No CORS headers are served. The BFF calls the API server-to-server (FE-02).
- OpenAPI declares an `openIdConnect` security scheme (`openIdConnectUrl: /v1/.well-known/openid-configuration`) on `/v1/me` only.

### OpenID Connect (not in the OpenAPI document; described by discovery)

| Item | Value | Lands in |
|---|---|---|
| Issuer | `{api-origin}/v1/`; local `http://localhost:18081/v1/` | 6 |
| Discovery | `GET /v1/.well-known/openid-configuration`; JWKS at `/v1/.well-known/jwks` | 6 |
| Authorization endpoint | `GET /v1/connect/authorize` (top-level browser navigation, not a script call) | 6 |
| Token endpoint | `POST /v1/connect/token` (`authorization_code`, `refresh_token`) | 6 |
| UserInfo | `GET /v1/connect/userinfo` | 6 |
| Revocation | `POST /v1/connect/revoke` (BFF revokes the refresh token on sign-out) | 6 |
| End session | `GET /v1/connect/endsession` with `id_token_hint` and a registered `post_logout_redirect_uri`. An ID token past its 15-minute lifetime is still accepted as the hint, because a BFF session outlives it. Without a valid hint the endpoint signs nobody out and answers `400` | 6 |
| BFF client | `client_id` `ariadnev-feed-web`; confidential; `client_secret_basic`; PKCE `S256` required; `response_type=code`; `response_mode=query`; implicit consent (first-party) | 6 |
| Redirect URIs | local `http://localhost:3000/auth/callback`; production `https://feed.ariadnev.com/auth/callback`; configurable list `Identity:Clients:Web:RedirectUris` | 6 |
| Post-logout redirect URIs | local `http://localhost:3000/`; production `https://feed.ariadnev.com/` | 6 |
| Scopes | `openid`, `profile`, `offline_access`, `api` (audience `ariadnev-feed-api`) | 6 |
| ID token claims | `sub` (user UUID), `name`, `preferred_username` (GitHub login), `picture` (avatar URL) | 6 |
| Token lifetimes | authorization code 2 min; access token 15 min, opaque to the BFF (encrypted); ID token 15 min, RS256 signed; refresh token 14 days, rotated on every use; reuse after OpenIddict's short leeway revokes the chain, so the BFF must serialise refreshes per session | 6 |
| Backend sign-in cookie | on the API origin only: `__Host-ariadnev-signin`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, session cookie capped at 30 minutes. The BFF never sees or forwards it. | 6 |
| GitHub | the backend requests no GitHub scope: the public profile (`id`, `login`, `name`, `avatar_url`) is all it reads; no email is collected in this stage | 6 |
| Development sign-in | Local only. `aspire run -- --github-stand-in` starts the GitHub stand-in and points the API's GitHub provider at it; it signs in one fixed development user with no screen to click through. Nothing changes for the BFF: same endpoints, client, redirect URIs and tokens. The API refuses to start with a provider endpoint override outside the Development environment | 6 |

The BFF's own session cookie (`__Host-` prefix, SEC-04, FE-03), its session store and CSRF protection belong to the frontend plan. The frontend plan also adds a `renovate.json` extending the workspace preset from phase 9; this plan does not touch the frontend repo.

Local browsers: `__Host-` cookies need `Secure`. Chromium and Firefox accept `Secure` cookies on `http://localhost`; Safari does not, so local sign-in is done in Chromium or Firefox.

## Prerequisites

Variable names only; never paste values into the chat or files (CORE-06).

### Owner-only actions

A phase that depends on one of these finishes and tests everything else first, then reports the blocker. Nothing in groups A to E waits for them.

| # | Action | Used by | What proceeds without it |
|---|---|---|---|
| 1 | Create a GitHub OAuth App for local development with callback URL `http://localhost:18081/v1/connect/github/callback`; store `GITHUB_OAUTH_CLIENT_ID` and `GITHUB_OAUTH_CLIENT_SECRET` in the `ak secrets` vault. A production app comes with Stage 9 because a GitHub OAuth App allows one callback URL. | Phase 10 step 7 | Phase 6 and phase 8 are built and tested against the GitHub stand-in; the development sign-in works |
| 2 | Install the Renovate GitHub App on `ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-infra` and `ariadnev-feed-frontend`, with access to those repositories only. | Phase 9 last check, phase 10 step 9 | The configuration merges and is validated by dry run; the status is "configured, awaiting install" |
| 3 | Sign in once with a real GitHub account through the local stack for the exit evidence. | Phase 10 step 7 | Every other evidence item; phase 10 reports the stage as "evidence complete except the owner's sign-in" and phase 12 waits for it |

### Handled by the project lead (not owner actions)

| Item | How |
|---|---|
| First RSS source | Decided: web.dev Blog (see [Decisions from the project lead](#decisions-from-the-project-lead)); phase 7 commits it. |
| `ARIADNEV_WEB_CLIENT_SECRET` | Generated into the vault before phase 6's manual check; the frontend plan reads the same name. |
| Agreement to the `ci.yml` edits | Recorded above for phases 4 and 11. |
| ADRs 0025–0027 | Approved in their PRs. |
| Merge of `release/0.2.0` into `main` | Agreement pre-granted for this stage; quoted in the release PR (phase 12). |

## Skills for workers

Every phase lists its skills. Shared: `ak-cook` to execute the phase file, `ak-worktree` for isolation, `ak-docs-seeker` before any pin, `ak-debug` before any unexplained fix, `ak-test` for the validation commands, `ak-code-review` before handing the diff to the git agent. Identity and fetch code add `ak-security`; secrets handling adds `ak-vault`. The `ak` set has no .NET skill, so backend workers follow the backend rules and official Microsoft, OpenIddict and RabbitMQ documentation.

## Acceptance criteria

- [x] Issues #8, #9, #10 and #12 closed by merged PRs, each with the test the issue asks for.
- [x] Integration test: a feed entry fetched from a real HTTP server is written to `ingestion` state and the outbox in one transaction, published with confirms, consumed exactly once under redelivery, and stored in `feed.items`; the consumer span shares the trace ID of the poll span.
- [x] `GET /v1/feed/items` and `GET /v1/feed/items/{id}` return HAL-FORMS and HAL with `_links.self`, cursor pagination, strong `ETag` and `304` on `If-None-Match`; errors are Problem Details.
- [x] Integration test: authorization code + PKCE through `/v1/connect/*` with a GitHub stand-in server issues tokens; `/v1/me` returns the linked user; refresh rotates; revocation works.
- [x] Architecture tests: layer direction, module internals, proto types, and each module `DbContext` maps only its own schema.
- [x] `api/openapi/v1.json` regenerated, `oasdiff breaking` against the previous `develop` contract reports no error, Spectral lint clean.
- [x] `aspire run` brings up the whole system; within one poll interval an item from the approved source is listed by the API; the trace (poll, outbox write, send, process, feed write) is visible in Grafana Tempo.
- [x] The development sign-in (GitHub stand-in) issues tokens to `ariadnev-feed-web` on the local stack and `/v1/me` answers; it cannot be enabled outside Development.
- [x] The owner signs in with GitHub through the local stack and obtains `/v1/me` through a token issued to `ariadnev-feed-web`.
- [x] k6 smoke passes on the root and feed item list.
- [x] Renovate's dry run proposes only `chore/renovate-*` kebab-case branches and passing commit messages; after the owner installs the app, its first PR targets `develop` and passes the `policy` job in each configured repo.
- [ ] ADRs 0025–0027 approved by the project lead; affected docs updated in English and Vietnamese; `check-docs-parity.sh`, `check-docs.sh` and `check-conformance.sh` green (CORE-12). (ADRs 0025–0027 approved, EN/VI docs, check-docs-parity.sh, and check-docs.sh are done; check-conformance.sh API-09 remains open pending frontend api:sync per Gate 3 Q4)
- [x] Backend and infra carry the current policy bundle (`check-conformance.sh` reports no repo behind).
- [x] Backend `v0.2.0` is tagged on `main`, `main` is merged back into `develop` with a merge commit, and the release PR quotes the pre-granted agreement.

## Residual risks and open questions

| Risk | Mitigation | Owner of the check |
|---|---|---|
| OpenIddict may not accept an issuer with a `/v1/` path and discovery at `/v1/.well-known/openid-configuration` | Phase 6 proves it first with a spike test; if unsupported, the worker stops and the project lead chooses between an ADR exception to API-01 for `/.well-known` and `/connect` or another layout, and tells the frontend plan | Phase 6 |
| The OpenIddict GitHub web provider may not allow overriding GitHub URLs for the stand-in server | Phase 6 tries provider URL overrides first; fallback: register the stand-in as a generic OAuth 2.0 provider beside GitHub, keep the GitHub claim mapping under unit tests and state the gap; the owner's real sign-in in phase 10 covers it | Phase 6 |
| EF Core `UseTransaction` across several module `DbContext`s on one shared `NpgsqlConnection` | Phase 4 proves commit and rollback across two contexts with integration tests before any module uses it | Phase 4 |
| Renovate branch names must be kebab-case after `chore/` (CORE-02) | Phase 9 sets `branchPrefix` and `branchNameStrict` and validates with `renovate-config-validator` and the first real PR | Phase 9 |
| RabbitMQ.Client 7 built-in tracing may already create consumer spans, duplicating ours | Phase 1 checks the library's activity sources first and only adds spans the library lacks | Phase 1 |
| `__Host-` cookies require `Secure`; local runs use `http://localhost` | Chromium and Firefox accept them on `localhost`, Safari does not; phase 6 verifies in Chromium and documents the browser rule in README; production uses HTTPS | Phase 6 |
| A development sign-in path could reach production | The stand-in is a separate project outside the three layers and both hosts, started only by the AppHost flag; the API fails start-up when a provider endpoint override is present outside Development; tested | Phase 6 |
| The feed fetcher is redirected to an internal address | Phase 5 refuses non-public addresses at connect time outside Development and tests | Phase 5 |
| Renovate proposes .NET 11 packages against ADR 0005 | The preset caps runtime-aligned packages below `11.0.0` | Phase 9 |
| GIT-04 says an agent never merges into `main`; the release decision has the git agent merge `release/0.2.0` with a pre-granted agreement | The release PR quotes the agreement (CORE-05). If the project lead prefers the literal rule, the owner presses merge on that one PR; nothing else in phase 12 changes | Phase 12 |
| The frontend journey against this API runs locally only (no backend in frontend CI) | Recorded as evidence in both plans; a CI lane for it is a later decision | Phase 10 |
| Data Protection keys and OpenIddict signing keys in production | Phase 6 persists Data Protection keys in the `identity` schema and loads signing and encryption certificates from configuration outside Development; protecting them at rest is a Stage 9 task recorded in ADR 0027 | Phase 6, phase 10 |

No question is open for the owner. The first RSS source and the `v0.2.0` release are decided above.
