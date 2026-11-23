---
phase: 6
title: "Phase 6: GitHub sign-in through OpenIddict"
status: complete
priority: P1
effort: 3d
dependencies: [4]
group: C
repo: backend
branch: feature/github-sign-in
pr_title: "feat(identity): sign in with GitHub through OpenIddict"
---

# Phase 6: GitHub sign-in through OpenIddict

## Overview

Add the `Identity` module and make the API host an OpenID Connect provider (ADR 0011). Users sign in with GitHub; the backend links the GitHub account to an ASP.NET Core Identity user and issues tokens to the first-party BFF client `ariadnev-feed-web` through the authorization code flow with PKCE. This phase delivers every OIDC item in the plan's [Contract handshake](./plan.md#contract-handshake). Phase 8 adds the REST `/v1/me` resource on top.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{security,api-contract,backend-architecture,data-and-messaging,observability,testing}.md`, ADR 0011, ADR 0014 (BFF holds tokens), ADR 0020 (no behavioural data here).
- After phase 4: `AddModuleDbContext<T>()`, `IModuleDbContext`, `UnitOfWork`, `DatabaseMigrator`.
- Current `src/AriadnevFeed.Api/Program.cs` (after phase 3), `src/AriadnevFeed.AppHost/Program.cs` (after phase 3).
- No owner action blocks this phase. Automated tests and the development sign-in use the GitHub stand-in, never real GitHub credentials. The GitHub OAuth App (owner-only prerequisite 1) is needed only for the optional real-GitHub check in step 9; without it, finish everything else and report the check as pending. The project lead puts `ARIADNEV_WEB_CLIENT_SECRET` in the vault.
- This is the largest phase. Checkpoint: after step 5 (storage and application layer with their tests green) a worker short of context may stop with `DONE_WITH_CONCERNS`; a fresh worker continues from step 6 on the same branch.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (OpenIddict 7.x server, validation, client and web providers; ASP.NET Core Identity 10; Data Protection EF Core), `ak-security`, `ak-vault`, `ak-databases`, `ak-debug`, `ak-test`, `ak-code-review`.

## Packages

Verify current version and licence with `ak-docs-seeker` before pinning (ADR 0011 recorded OpenIddict 7.9.0 on 2026-11-22, still the newest 7.x on NuGet on 2026-11-23; take the current 7.x patch that supports `net10.0`). Microsoft packages stay on `10.0.x` (10.0.15 on 2026-11-23), never `11.x` (ADR 0005). All must pass the library tier.

| Package | Project | Expected licence |
|---|---|---|
| `OpenIddict.AspNetCore` | Api | Apache-2.0 |
| `OpenIddict.Client.WebIntegration` | Api | Apache-2.0 |
| `OpenIddict.EntityFrameworkCore` | Infrastructure | Apache-2.0 |
| `Microsoft.AspNetCore.Identity.EntityFrameworkCore` (10.0.x) | Infrastructure | MIT |
| `Microsoft.AspNetCore.DataProtection.EntityFrameworkCore` (10.0.x) | Infrastructure | MIT |

## Design decisions (record in ADR 0027 during phase 10)

1. **Endpoints under `/v1`.** Issuer `{api-origin}/v1/`; discovery `/v1/.well-known/openid-configuration`; JWKS `/v1/.well-known/jwks`; `/v1/connect/{authorize,token,userinfo,revoke,endsession}`; GitHub redirection endpoint `/v1/connect/github/callback`. This keeps API-01 without an exception. **First step of the phase:** prove with a test that OpenIddict serves discovery at that path and that all advertised endpoint URIs carry `/v1/`. If OpenIddict cannot, stop and report (AGENT-03); the project lead decides between an ADR exception to API-01 and another layout, and the frontend plan is told before either side continues.
2. **Passthrough.** Enable passthrough for authorization, end-session and the GitHub callback; implement them as minimal-API handlers in `Api/Identity/`. Token, userinfo, revocation and discovery stay OpenIddict-native.
3. **BFF client.** Seeded at API start by `OpenIddictClientSeeder` (`IHostedService`) from configuration `Identity:Clients:Web` (`ClientId` default `ariadnev-feed-web`, `ClientSecret` from configuration only, `RedirectUris`, `PostLogoutRedirectUris`). Confidential, `client_secret_basic`, permissions: authorization, token, revocation and end-session endpoints; `authorization_code` and `refresh_token` grants; response type `code`; scopes `openid`, `profile`, `offline_access`, `api`; requirement `PKCE`; consent type implicit. The seeder creates or updates the application so configuration changes apply on restart; a missing secret outside Development fails start-up with a clear message naming the variable.
4. **Scopes and audience.** Register scope `api` with resource `ariadnev-feed-api`. The API validates access tokens through `OpenIddict.Validation.AspNetCore` with `UseLocalServer` and requires audience `ariadnev-feed-api` and scope `api` for protected endpoints.
5. **Tokens.** Authorization code 2 min; access token 15 min (OpenIddict default encrypted format; the BFF treats it as opaque); ID token 15 min; refresh token 14 days, rolling (a new refresh token on every use; reuse after the leeway revokes the token chain). Claims destinations: `sub` everywhere; `name`, `preferred_username`, `picture` in the ID token and userinfo when `profile` is granted. No email.
6. **GitHub.** OpenIddict client with the GitHub web provider and no requested scope: a GitHub OAuth token without scopes reads the public profile, which is all this stage uses (confirm with `ak-docs-seeker` that the provider adds none by default; if the provider cannot work without one, use `read:user` and record why). Client ID and secret from `Identity:GitHub:ClientId` and `Identity:GitHub:ClientSecret`. On callback: read GitHub numeric `id`, `login`, `name`, `avatar_url`; dispatch `LinkGitHubAccount`; sign in the local Identity cookie; redirect back to the original authorize request. The return URL travels in the OpenIddict client's protected state and is accepted only when it is a relative URL whose path is exactly `/v1/connect/authorize` followed by `?` and the query; anything else (an absolute URL, `//host`, a backslash, another path) falls back to a `400` Problem, never a redirect.
7. **Local sign-in cookie.** Cookie scheme on the API origin: name `__Host-ariadnev-signin`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, session cookie (no persistent expiry), 30-minute absolute lifetime. It exists only to resume authorization requests; it is never accepted by REST endpoints (those require bearer tokens).
8. **Users.** `ApplicationUser : IdentityUser<Guid>` with `Id = Guid.CreateVersion7()` set in code (DATA-02), `DisplayName`, `GitHubLogin`, `AvatarUrl`, `CreatedAt`, `LastSignInAt`. The GitHub link is an Identity external login (`LoginProvider = "GitHub"`, `ProviderKey` = numeric GitHub ID as string; the login name can change, the ID cannot). Profile fields refresh on every sign-in. No password sign-in, no email, no registration endpoint.
9. **Schema.** `IdentityDbContext` (schema `identity`) implements `IModuleDbContext`, holds Identity tables (renamed to snake_case `users`, `user_logins`, `user_claims`, `user_tokens`, `roles`, `role_claims`, `user_roles`), the OpenIddict entities with `Guid` keys (`openiddict_applications`, `openiddict_authorizations`, `openiddict_scopes`, `openiddict_tokens`), and `data_protection_keys`. Migration `CreateIdentitySchema`. Configure the OpenIddict entities inside `OnModelCreating` (`modelBuilder.UseOpenIddict<Guid>()`) rather than through `DbContextOptions`, because the Ingestion host's `--migrate` discovers and migrates this context without loading the Identity module services.
10. **Keys.** Development: OpenIddict development signing and encryption certificates. Other environments: load signing and encryption certificates from configuration (`Identity:SigningCertificate:Path`/`Password` and `Identity:EncryptionCertificate:Path`/`Password`, both secret) and fail start-up when missing. Tests: ephemeral keys. Data Protection keys persist to `identity.data_protection_keys` with application name `AriadnevFeed` so several API instances share them; at-rest protection of that key ring is a Stage 9 item recorded in ADR 0027.
11. **Transport.** `DisableTransportSecurityRequirement()` only when the environment is Development or the test environment; never in Production.
12. **Token pruning.** Enable OpenIddict's Quartz-free pruning by calling the token manager's prune method from a small `BackgroundService` every 6 hours (no Quartz dependency).
13. **End session.** The passthrough handler signs the local cookie out only for a request whose `id_token_hint` validates (signature, issuer, client) and whose `post_logout_redirect_uri` is registered; an ID token past its lifetime is still a valid hint, because a BFF session outlives the 15-minute ID token. A request with no hint or a bad hint changes nothing and returns a `400` Problem, so a third-party page cannot sign a user out.
14. **Development sign-in (the GitHub stand-in).** A small runnable project `tests/Support/GitHubStandIn` (Kestrel, no dependency on the three layers or the hosts) implements GitHub's authorize redirect, token exchange and `/user` over real HTTP and signs in one fixed development user (numeric ID, login `ariadnev-dev`, display name "Development member", no avatar) without any screen. The integration tests start it in-process. The AppHost adds it as a resource only when started with `--github-stand-in` and then sets the API's `Identity:GitHub:{AuthorizationEndpoint,TokenEndpoint,UserInformationEndpoint}` overrides and a throwaway client ID and secret for it. The API host fails start-up with a clear message when any of those overrides is set outside the Development environment. The stand-in is test and development tooling for a third-party service that automation cannot reach; it replaces none of our own services (TEST-03) and ships in no deployable host. If the GitHub web provider cannot take endpoint overrides, register the stand-in as a second, generic OAuth 2.0 provider that exists only when the flag is on, and keep the same start-up guard.

## Application (`AriadnevFeed.Application/Identity`)

- Command `LinkGitHubAccount(long GitHubId, string Login, string? Name, string? AvatarUrl, DateTimeOffset SignedInAt)`: creates the user on first sign-in, otherwise updates profile fields; idempotent; validates lengths (login ≤ 39, name ≤ 255, avatar URL absolute https on `avatars.githubusercontent.com`, else stored as null).
- Query `GetUserByGitHubId(long)` → `UserSummary?` and query `GetCurrentUser(Guid UserId)` → `CurrentUserView?` (`Id`, `DisplayName`, `GitHubLogin`, `AvatarUrl`); phase 8 uses the latter.
- Port `IUserAccounts` implemented in Infrastructure with `UserManager<ApplicationUser>`; Application never references Identity types (BE-01).

## Logging and privacy

Never log tokens, codes, client secrets, GitHub logins, names or avatar URLs (OBS-02). Log the user's UUID and the outcome. Use `LoggerMessage` source generators as existing code does. OpenIddict's own logging at `Warning` and above outside Development.

## Files owned

- Create: `src/AriadnevFeed.Domain/Identity/**` (only if a domain type is needed, for example `GitHubAccountId`), `src/AriadnevFeed.Application/Identity/**`, `src/AriadnevFeed.Infrastructure/Identity/**` (context, migrations, factory, `ApplicationUser`, `UserAccounts`, `AddIdentityModule`)
- Create: `src/AriadnevFeed.Api/Identity/{AuthorizationEndpoints,GitHubCallbackEndpoint,EndSessionEndpoint,OpenIddictClientSeeder,IdentityOptions,TokenPruningService,IdentityServiceExtensions}.cs`
- Modify: `src/AriadnevFeed.Api/Program.cs` (call `AddApiIdentity` and `MapIdentityEndpoints`, `UseAuthentication`, `UseAuthorization`), `src/AriadnevFeed.Api/appsettings.json`, `appsettings.Development.json` (non-secret defaults: issuer, redirect URIs for localhost)
- Modify: `src/AriadnevFeed.AppHost/Program.cs` and its project file: secret parameters `github-client-id`, `github-client-secret`, `web-client-secret` passed to the API as `Identity__GitHub__ClientId`, `Identity__GitHub__ClientSecret`, `Identity__Clients__Web__ClientSecret`; `Identity__Issuer` set to the API's HTTP endpoint plus `/v1/`; the `--github-stand-in` switch that adds the stand-in resource and its overrides (with the switch on, the two GitHub parameters are not required)
- Create: `tests/Support/GitHubStandIn/**` and add it to the solution
- Modify: `Directory.Packages.props`, project files, lock files
- Create: `tests/AriadnevFeed.Application.Tests/Identity/**`, `tests/AriadnevFeed.Api.IntegrationTests/Identity/**` (including the GitHub stand-in server)
- README section "Sign-in" and its Vietnamese copy

Phase 5 runs in parallel: do not touch `Ingestion` folders, the Ingestion host, or `IngestionHost.cs`.

## Implementation steps

1. Worktree from backend `develop` with phase 4 merged; branch `feature/github-sign-in`.
2. `ak-docs-seeker` for OpenIddict 7.x: issuer with a path, endpoint URIs, passthrough, client web providers (GitHub options and whether provider endpoints can be overridden), `UseLocalServer`, rolling refresh tokens, pruning API. Pin packages; licence and package checks.
3. **Spike test first (design decision 1):** discovery at `/v1/.well-known/openid-configuration` with all endpoints under `/v1/`. Stop if it fails.
4. Infrastructure: `IdentityDbContext`, entities, migration (`--context IdentityDbContext --output-dir Identity/Migrations`), `UserAccounts`, Data Protection persistence.
5. Application: command and queries with unit tests.
6. Api: OpenIddict server, validation, client; cookie scheme; passthrough handlers; client seeder; pruning service; `Program.cs` wiring.
7. AppHost parameters and the `--github-stand-in` switch. Document in README "Sign-in": the development sign-in command, the browser rule (Chromium or Firefox locally; Safari refuses `Secure` cookies on `http://localhost`), and how to load values from the vault into the AppHost user secrets without printing them, for example `ak secrets get GITHUB_OAUTH_CLIENT_SECRET | dotnet user-secrets set "Parameters:github-client-secret" --project src/AriadnevFeed.AppHost` (confirm the exact `ak secrets` read syntax with `ak-vault`; never echo values).
8. Integration tests (below).
9. Manual check with the development sign-in: `aspire run -- --github-stand-in`, open the authorize URL in Chromium with a PKCE pair generated locally, land on the redirect URI with a `code`, exchange it with `curl` using the client secret from the vault (never echoed), call `/v1/connect/userinfo`. Record the outcome (status codes only, no tokens) in the PR body. If the GitHub OAuth App already exists, repeat once against real GitHub; if not, report that check as pending. Phase 10 does the real sign-in with the owner. Stop the AppHost afterwards.
10. `ak-security` review (redirect URI exact match, open-redirect on return URLs, PKCE enforced, cookie flags, end-session without a hint, the stand-in start-up guard, secrets handling, logging); `ak-code-review`; hand over.

## Tests

| Layer | Test |
|---|---|
| Unit (`Application.Tests/Identity`) | `LinkGitHubAccount` validation rules: limits, avatar host allow-list, idempotent update |
| Integration (`Api.IntegrationTests/Identity`, `WebApplicationFactory<ApiHost>` + `PlatformContainers`) | Discovery document: issuer, endpoints under `/v1/`, `code_challenge_methods_supported` contains only `S256`, grant types, scopes |
| Same | Full flow with a **GitHub stand-in**: a Kestrel server started by the test implements GitHub's authorize redirect, token exchange and `/user` response over real HTTP. The OpenIddict GitHub provider is pointed at it through provider configuration in the test host. Steps: authorize (no cookie) → redirect to stand-in → callback → local cookie set with the required attributes → redirect to the BFF redirect URI with `code` → token exchange with PKCE verifier and `client_secret_basic` → ID token claims → userinfo → refresh (new refresh token; the old one rejected after the leeway) → revocation → refresh rejected |
| Same | Rejections: missing PKCE, `plain` method, wrong verifier, unregistered redirect URI, wrong client secret, unknown scope, expired code → OAuth error responses, no tokens |
| Same | End session with `id_token_hint` and a registered post-logout URI clears the local cookie; an unregistered URI is rejected; a request with no hint or a forged hint leaves the cookie in place and returns 400; an ID token past its lifetime is accepted as the hint |
| Same | Return URL: an absolute URL, `//host`, a backslash form and another path are each refused with 400 and no `Location` header |
| Same | Start-up guard: with a GitHub provider endpoint override and environment `Production`, the host fails to start with the message naming the setting |
| Same | The discovery document advertises the scopes and endpoints of the plan's handshake table, compared item by item |
| Same | Second sign-in with the same GitHub ID but a new login updates the user, does not create a second one |
| Same | Log capture contains no token, code, secret, login or name |
| Architecture | Application and Domain do not depend on `Microsoft.AspNetCore.Identity` or `OpenIddict` namespaces (add to the existing layer tests); schema ownership covers `IdentityDbContext` |

The stand-in replaces an external third-party service that tests cannot reach with credentials; it speaks the real protocol over real HTTP and lives in `tests/Support/GitHubStandIn`, outside every deployable project. It does not replace PostgreSQL, Valkey or RabbitMQ (TEST-03), and it is not used to pass a check (CORE-10). If the GitHub web provider cannot be pointed at it, use the OpenIddict client's generic OAuth 2.0 registration against the stand-in (design decision 14), keep a unit test on the GitHub claim mapping, and state the gap in the PR; the owner's real sign-in in phase 10 closes it.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/github-sign-in`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(identity): sign in with GitHub through OpenIddict` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
DOTNET_EF=.local/ef/dotnet-ef bash tools/check-migrations.sh
dotnet test --project tests/AriadnevFeed.Application.Tests
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
dotnet test --solution AriadnevFeed.slnx
git diff --exit-code -- api/openapi/v1.json     # OIDC endpoints are excluded from the OpenAPI document
bash tools/check-packages.sh && bash tools/check-licences.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit                          # gitleaks: no secrets in appsettings or tests
```

Done (CORE-12): green locally and in CI; README "Sign-in" in both languages; PR body lists the OIDC endpoints and client settings exactly as in the contract handshake (any difference is reported to the orchestrator before merge so the frontend plan can follow), plus the manual check result and whether the real-GitHub check ran or is pending. Stop every process you started.

## Risks

| Risk | Mitigation |
|---|---|
| Issuer with path unsupported | Spike in step 3; stop and escalate |
| GitHub provider not configurable for the stand-in | Fallback described under Tests |
| `__Host-` cookie on `http://localhost` | Chromium and Firefox treat `localhost` as secure, Safari does not; the integration test asserts attributes, not browser acceptance; the manual check covers Chromium; README states the browser rule |
| The development sign-in reaches a deployed environment | Separate project outside the hosts, AppHost switch, start-up guard with a test |
| Refresh token reuse window too strict for the BFF's concurrent requests | Keep OpenIddict's default reuse leeway; document it in the handshake for the frontend plan to serialise refreshes per session |
| Account takeover through login rename | Link by numeric GitHub ID only |
| Open redirect via the return URL | Accept only relative return URLs starting with `/v1/connect/authorize`; tested |

## Rollback

Revert the squash commit. Back up first (DATA-04); the `CreateIdentitySchema` migration `Down` drops the `identity` tables. Users and tokens created in local environments are lost; no production data exists in this stage.
