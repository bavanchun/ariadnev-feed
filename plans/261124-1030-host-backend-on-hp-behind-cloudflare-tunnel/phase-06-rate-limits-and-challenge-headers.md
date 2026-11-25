---
phase: 6
title: "Phase 6: Rate limits and challenge headers"
status: completed
priority: P1
effort: 1d
dependencies: [5]
repo: backend
branch: feature/api-rate-limits
pr_title: "feat(api): rate-limit public and sign-in routes"
---

# Phase 6: Rate limits and challenge headers

## Overview

Add rate limits with the keying decided in Q14, the IETF RateLimit header fields and `Retry-After` on `429` (API-07), and `Cache-Control: no-store` on bearer `401` and `403` responses. This is an additive OpenAPI change (`429` responses). The frontend therefore re-syncs right after the merge (phase 6a, owned by Vchun-Lead), or the workspace conformance gate stays red (F11).

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{api-contract,frontend,security,testing}.md` (API-07, API-09, FE-02), ADR 0027, `reports/red-team-review.md` F8 and F11, `scripts/check-conformance.sh` (it compares the frontend OpenAPI copy byte for byte with backend `develop`).
- Entry conditions:
  - the owner has answered **Q14**;
  - the lead has told Vchun-Lead, before this phase starts, that phase 6a must follow the merge.
- The BFF (Workers) makes every token call, and the address the API sees for Worker subrequests is not established. Per-IP limits alone would put every user in one bucket.
- OpenIddict handles `/v1/connect/*` inside authentication, before endpoint routing.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (ASP.NET Core rate limiting, partitioned limiters, OpenIddict server event handlers for authenticated client requests, the IETF RateLimit header fields draft), `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. **Keying** (recommended answer to Q14; follow the owner's answer if it differs):
   - **Browser navigations** (`/v1/connect/authorize`, `/v1/connect/github/callback`, `/v1/connect/endsession`): fixed window by client IP, 20 per 60 s.
   - **Client endpoints** (`/v1/connect/token`, `/v1/connect/revoke`, `/v1/connect/userinfo`): a global limiter by client IP for unauthenticated attempts (30 per 60 s), so a spoofed `client_id` cannot drain the client's bucket. Once OpenIddict has authenticated the client, an OpenIddict event handler applies a per-`client_id` limiter (600 per 60 s), and `userinfo` is keyed by token subject. A rejection there answers `429` in the OAuth error format with `Retry-After`.
   - **REST routes** under `/v1`: by token subject when a valid bearer token is present, by client IP otherwise (120 per 60 s).
   - `/v1/health` and `/v1/alive` are exempt.
   - IPv6 client addresses are keyed by their `/64`.
   - All numbers live under `RateLimits:*`. `appsettings.json` enables them and `appsettings.Development.json` disables them, so the AppHost and the k6 smoke are unchanged.
2. **Responses.** A rejected REST or navigation request answers `429` `application/problem+json` with `Retry-After` and the `RateLimit-Policy` and `RateLimit` fields. The worker cites the draft version used. Declare `429` on the REST endpoints in OpenAPI.
3. **Pipeline order.** Forwarded headers (phase 4), then the rate limiter, then authentication.
4. **Challenge cache header.** `401` and `403` responses on `/v1` carry `Cache-Control: no-store`. No `Vary` change.
5. README section "Production configuration": the limits, the keying and the note "re-measure when the BFF is live". Vietnamese copy.

## Files owned (backend)

`src/AriadnevFeed.Api/Program.cs` (limiter and challenge header only), new `src/AriadnevFeed.Api/Hosting/{RateLimitSetup,ChallengeCacheHeaders}.cs`, `src/AriadnevFeed.Api/Identity/IdentityServiceExtensions.cs` (the per-client handler registration only), `src/AriadnevFeed.Api/appsettings.json`, `appsettings.Development.json`, `api/openapi/v1.json` (regenerated), contract test updates, new `tests/AriadnevFeed.Api.IntegrationTests/Hosting/RateLimitTests.cs`, README section and Vietnamese copy.

## Tests

| Test | Proves |
|---|---|
| The 121st anonymous REST request from one IP in a window gets `429` Problem Details with `Retry-After`, `RateLimit-Policy` and `RateLimit`; health stays `200` | API-07, health exempt |
| Two bearer tokens for different subjects from the same IP have separate buckets | The BFF does not share one bucket across users |
| The 31st unauthenticated `/v1/connect/token` request from one IP gets `429`; authenticated requests for `ariadnev-feed-web` from that IP continue up to the client limit | A spoofed client cannot drain the real client's bucket |
| The 21st authorize navigation from one IP gets `429` | Navigation bucket |
| Two IPv6 addresses in the same `/64` share a bucket; different `/64` do not | IPv6 keying |
| `/v1/me` without a token gets `401` with `Cache-Control: no-store` | Challenge header |
| Development configuration applies no limit | AppHost and k6 unchanged |

## Implementation steps

1. Worktree, branch `feature/api-rate-limits`.
2. Tests first, then requirements 1–4. Regenerate OpenAPI by building, then run the contract tests and `oasdiff breaking` (additions only).
3. README and translation, `ak-security`, `ak-code-review`, hand-off.
4. **Phase 6a (lead):** right after the merge, the lead asks Vchun-Lead for the frontend `api:sync` PR (API-09) and records its merge. Phases 12 and 14 wait for it.

## Roles and hand-off

As in phase 4. The PR body states the additive contract change and that phase 6a follows.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.Api.ContractTests
oasdiff breaking <(git show origin/develop:api/openapi/v1.json) api/openapi/v1.json --fail-on ERR
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| The per-client handler cannot reject inside OpenIddict cleanly | The worker proves it in the third test. If it is not possible, stop and report: the lead escalates a revised Q14 |
| The conformance gate is red until 6a merges | 6a is a listed dependency of phases 12 and 14 |

## Rollback

Revert the squash commit. The frontend re-syncs again (API-09).
