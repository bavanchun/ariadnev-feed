# 0027 Issue tokens to the BFF through OpenIddict

## Status

Accepted on 2026-11-23 (approved by the project lead under the owner's delegated authority).
Amended on 2026-11-24 ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)): the Data Protection key ring is encrypted with a certificate held in the vault, and certificate rotation (current and previous entries, decrypt-only previous Data Protection certificates, 60-day expiry alarm and rehearsed rollover) closes the "certificate rotation before production traffic" requirement of section 6; KMS-backed key protection remains open. Cloudflare fronts the API with a cache-bypass rule, and bearer `401` responses send `Cache-Control: no-store`.

## Context

ADR 0011 chose ASP.NET Core Identity and OpenIddict inside the .NET API host as the shared identity and authorization boundary, and ADR 0014 placed the web application's Backend-for-Frontend (BFF) on Cloudflare Workers so tokens stay server-side and never enter browser JavaScript (FE-02, FE-03). Stage 1A implements GitHub sign-in and issues tokens to the first-party BFF client while honouring path versioning under `/v1` (API-01), hardened cookie attributes (SEC-04), minimal personal-data collection, and automated local end-to-end testing without requiring a human GitHub login.

## Decision

### 1. OpenID Connect issuer and endpoints under `/v1/`

- Host the OpenIddict 7.9.0 server and OpenIddict client inside `AriadnevFeed.Api`, with issuer `{api-origin}/v1/` (locally `http://localhost:18081/v1/`). Outside `Development`, `Identity:Issuer` is required and must be an absolute `https` URI ending cleanly in `/v1/` with no query or fragment.
- Serve all OIDC endpoints under `/v1/`: discovery at `GET /v1/.well-known/openid-configuration`, JWKS at `GET /v1/.well-known/jwks`, authorization at `GET /v1/connect/authorize` (passthrough, top-level browser navigation), token at `POST /v1/connect/token` (`authorization_code` and `refresh_token`), UserInfo at `GET /v1/connect/userinfo`, revocation at `POST /v1/connect/revoke`, end-session at `GET /v1/connect/endsession` (passthrough), and the upstream GitHub callback at `GET /v1/connect/github/callback`.
- Keep these OIDC protocol endpoints outside the generated OpenAPI 3.1 REST contract (`api/openapi/v1.json`); they are described by the OpenID Connect discovery document instead.

### 2. GitHub upstream provider and account linkage

- Use the OpenIddict client web provider (`AddGitHub`) with **zero requested OAuth scopes**. The backend reads only GitHub's public profile fields (`id`, `login`, `name`, `avatar_url`) and collects no email address in Stage 1A.
- Link external logins by GitHub's immutable numeric `id` (`IdentityUserLogin` mapped to `ApplicationUser` with application-generated UUID v7 `Id`). Store `DisplayName`, `GitHubLogin`, and `AvatarUrl` (only when hosted on `https://avatars.githubusercontent.com`). Concurrent first sign-in races for the same GitHub account are reconciled in `UserAccounts` using a PostgreSQL savepoint, duplicate-key (`23505`) and `DuplicateUserName` recovery, and row-level locking (`SELECT ... FOR UPDATE`) before profile updates so parallel callbacks never fail with `500`.
- Validate return URLs on `/v1/connect/github/callback` strictly so only relative `/v1/connect/authorize?...` paths are accepted; unsafe return URLs fail with `400` Problem Details and no `Location` header.

### 3. Confidential first-party BFF client, scopes, and tokens

- Seed and manage the first-party confidential client `ariadnev-feed-web` (`OpenIddictClientSeeder`) with `client_secret_basic`, mandatory `S256` PKCE (`plain` explicitly removed), `response_type=code`, `response_mode=query`, and implicit consent.
- Configure redirect URIs via `Identity:Clients:Web:RedirectUris` (local `http://localhost:3000/auth/callback`, production `https://feed.ariadnev.com/auth/callback`) and post-logout redirect URIs (`http://localhost:3000/`, `https://feed.ariadnev.com/`). `OpenIddictClientSeeder` fails startup if any configured redirect or post-logout redirect URI is blank, malformed, relative, or non-HTTP/HTTPS.
- Register scopes `openid`, `profile`, `offline_access`, and `api` (audience `ariadnev-feed-api`). ID token and UserInfo claims emit `sub` (user UUID v7), `name`, `preferred_username` (GitHub login), and optional `picture` (avatar URL), never `email`.
- Token formats and lifetimes:
  - Authorization code: 2 minutes.
  - Access token: 15 minutes, JWE-encrypted (opaque to the BFF), validated locally by `OpenIddictValidationAspNetCore` for REST endpoints (`GET /v1/me` requires scope `api` and audience `ariadnev-feed-api`).
  - ID token: 15 minutes, RS256 signed.
  - Refresh token: 14 days, rotated on every use (rolling refresh tokens with OpenIddict's default reuse leeway; reuse outside leeway revokes the token chain, so the BFF serialises concurrent refreshes per session).
- Prune expired authorizations and tokens periodically via `TokenPruningService`.

### 4. Backend sign-in cookie and end-session rules

- Issue a short-lived sign-in cookie on the API origin only (`AriadnevFeed.SignIn` scheme): name `__Host-ariadnev-signin`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, session cookie with a 30-minute absolute lifetime (`SlidingExpiration = false`). The BFF never inspects or forwards this cookie, and REST endpoints (`GET /v1/me`) reject cookie-only requests with `401`.
- Because `__Host-` requires `Secure`, local sign-in runs in Chromium or Firefox (which accept `Secure` cookies on `http://localhost`); Safari does not.
- `GET /v1/connect/endsession` requires both a valid `id_token_hint` and a registered `post_logout_redirect_uri`. Expired ID tokens are still accepted as hints because a BFF session outlives the 15-minute ID token lifetime. `EndSessionEndpoint` signs out `__Host-ariadnev-signin` only when the authenticated sign-in cookie's `sub` matches the validated `id_token_hint`'s `sub`, preserving the cookie and redirecting normally otherwise. Missing, forged, or unregistered requests return `400` Problem Details without clearing `__Host-ariadnev-signin`.
- `prompt=none` on `GET /v1/connect/authorize` without an active sign-in cookie currently starts the GitHub challenge instead of returning `login_required`. The first-party BFF does not use silent authentication (`prompt=none`); if a future client requires it, `AuthorizationEndpoints` will need an explicit `prompt=none` check.

### 5. Development sign-in stand-in and environment startup guards

- Provide a standalone development/test project (`tests/Support/GitHubStandIn`), kept outside all deployable hosts and business layers, launched locally only when `aspire run` is invoked with `-- --github-stand-in`. It exercises the exact same `/v1/connect/*` endpoints, BFF client, PKCE checks, and token issuance with a fixed development member so automated tests and local frontend journeys do not block on a human GitHub login.
- For local `ak secrets run` compatibility (which requires POSIX environment variable identifiers), `AriadnevFeed.AppHost` applies `SecretParameterAliases` so `Parameters__web_client_secret` / `ARIADNEV_WEB_CLIENT_SECRET`, `Parameters__github_client_id` / `GITHUB_OAUTH_CLIENT_ID`, and `Parameters__github_client_secret` / `GITHUB_OAUTH_CLIENT_SECRET` fall back cleanly whenever the corresponding `Parameters:*` setting or user secret is unset.
- `IdentityStartupGuard` fails startup immediately outside the `Development` environment if any `Identity:GitHub:{AuthorizationEndpoint,TokenEndpoint,UserInformationEndpoint}` override, `Identity:UseEphemeralKeys`, or non-default `Identity:AuthorizationCodeLifetime` / `Identity:RefreshTokenReuseLeeway` is configured, if `Identity:Issuer` is missing or not an absolute `https://.../v1/` URI, or if `Identity:SigningCertificate:Path`, `Identity:EncryptionCertificate:Path`, or `Identity:Clients:Web:ClientSecret` is missing.

### 6. Keys, certificates, and accepted residual risk

- Persist ASP.NET Core Data Protection keys to `identity.data_protection_keys` via `IdentityDbContext` (`IDataProtectionKeyContext`) so multiple API instances share cookie and state protection keys.
- In `Development`, OpenIddict uses development certificates (or ephemeral keys when `Identity:UseEphemeralKeys` is enabled for integration tests). Outside `Development`, signing and encryption X.509 certificates are loaded from PKCS#12 files configured under `Identity:SigningCertificate` and `Identity:EncryptionCertificate`.
- **Accepted residual risk (DOC-03) — key ring at rest**: Data Protection key rows in `identity.data_protection_keys` and configured certificate files are not encrypted at rest with a KMS or Vault master key in Stage 1A. Database access control and host file permissions mitigate exposure until Stage 9 (Production readiness) introduces KMS/Vault-backed key protection and certificate rotation before public launch.
- **Accepted residual risk (DOC-03) — post-sign-out access token window and bearer `401` cache headers**: Access tokens are validated locally without a per-request token-entry lookup, so a previously issued access token can remain accepted for up to its 15-minute lifetime after sign-out. This window is accepted for Stage 1 because access tokens never leave the server-side BFF (FE-03), the BFF revokes the refresh token and destroys its session object on sign-out even if revocation fails, and deleted users already receive `401` from `/v1/me`. Revisit before Stage 5 (when role changes or bans must take effect in under 15 minutes) or Stage 7 (if tokens are issued to any client other than the first-party BFF). Likewise, bearer-challenge `401` responses omit `Cache-Control: private, no-store` and `Vary: Authorization`, accepted for Stage 1 because `401` responses are uncached by default and no CDN sits in front of the API; revisit when a cache fronts the API (Stage 9).

## Consequences

- `GET /v1/me` and future authenticated endpoints share one bearer-token validation policy (`ApiScope`) without coupling to browser cookies.
- The BFF (Stage 3, ADR 0014, ADR 0023) integrates against the standard OIDC discovery document at `/v1/.well-known/openid-configuration` and serialises refresh requests per session to respect refresh token rotation.
- Local development and CI integration tests (`GitHubSignInFlowTests`, `OAuthSecurityTests`, `OpenIddictDiscoveryTests`, `CurrentUserTests`) verify the full OAuth/OIDC flow, cookie attributes, end-session rules, and non-Development startup guards without external network calls.
- Stage 9 must close the key-ring encryption-at-rest residual risk before opening production traffic.

## Rejected alternatives

- **Separate identity service (for example Keycloak)**: Rejected in ADR 0011; adds an extra stateful service to deploy, patch, and secure when the .NET API can host OpenIddict in its own `identity` schema.
- **Browser-held OAuth/OIDC tokens (SPA public client)**: Rejected in ADR 0014; exposes bearer and refresh tokens to XSS and violates FE-02 and FE-03.
- **Placing OIDC endpoints outside `/v1` (`/.well-known/*`, `/connect/*`)**: Violates API-01 path versioning. OpenIddict 7.9.0 supports `/v1/` as the issuer path and serves discovery, JWKS, and connect routes cleanly under `/v1/`.

## Sources

- [ADR 0011 Use ASP.NET Core Identity and OpenIddict](0011-use-identity-and-openiddict.md)
- [ADR 0014 Use TanStack Start on Cloudflare Workers with a BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0023 Store BFF sessions in Durable Objects](0023-store-bff-sessions-in-durable-objects.md)
- [API contract rules](../rules/api-contract.md)
- [Security rules](../rules/security.md)
- [Backend first slice plan](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md)
