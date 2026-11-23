# 0023 Store BFF sessions in Durable Objects

## Status

Accepted on 2026-11-23, approved by the project lead under the owner's delegated authority.

## Context

ADR 0014 made the web application a backend for frontend (BFF) on Workers and left the session store to be chosen when the BFF is built. The API issues access and ID tokens valid for 15 minutes and a refresh token valid for 14 days that rotates on every use; reusing a rotated token revokes the whole chain. The store must therefore serialise refreshes per session and never lose a rotation.

## Decision

Store sessions in Durable Objects, SQLite-backed, one object per session id. Objects are strongly consistent, so a refresh-token rotation cannot be lost between two edge locations. SQLite-backed objects are available on the Workers Free and Paid plans, and an alarm expires the session.

The options considered:

- **Durable Objects (chosen).** One object per session id, strongly consistent, expiry by alarm. Cost: a binding and a migration in `wrangler.jsonc`.
- **Workers KV.** Simple, but eventually consistent: a write can take 60 seconds or more to reach other locations, which can break rotated refresh tokens.
- **Encrypted cookie.** No store, but the encrypted tokens travel to the browser, which goes against the intent of FE-03, and cookie size limits apply.

The session contract:

- The cookie is `__Host-` prefixed, `HttpOnly`, `Secure`, `SameSite=Lax` and `Path=/` (SEC-04).
- The session id is 256 random bits. Tokens stay in the store and never reach the browser.
- State-changing requests carry a CSRF token bound to the session (ADR 0014).
- Sessions expire after 14 days idle and 30 days absolute. The idle limit equals the refresh token's lifetime; the absolute limit bounds a stolen cookie.
- The short-lived sign-in transaction (state, nonce, PKCE verifier, return path) is kept in the same store for at most 10 minutes and read once, so the browser only ever holds opaque random ids.
- Sign-out revokes the refresh token, deletes the object and calls the end-session endpoint.

Fallback if Durable Objects cannot run under the project's preview and deploy tooling: D1 with a version column and compare-and-swap for the refresh. Workers KV and cookie-held tokens stay rejected.

## Consequences

Refresh rotation is serialised by the object. The Worker gains a Durable Object binding and a migration. Local development and `vite preview` must be able to run the object; this is checked first when the BFF is built, and the fallback above applies if it fails. Residual risks accepted: there is no nonce-based Content-Security-Policy until Stage 9, and the signed-in journey runs locally, not in CI, because CI has no backend.

## Rejected alternatives

- Workers KV, because of eventual consistency (see above).
- An encrypted cookie holding the tokens, because it moves tokens to the browser.
- Tokens in browser storage, rejected already in ADR 0014.

## Sources

- [ADR 0011 Use Identity and OpenIddict](0011-use-identity-and-openiddict.md)
- [ADR 0014 Use TanStack Start on Workers as a BFF](0014-use-tanstack-start-workers-bff.md)
- [Frontend rules](../rules/frontend.md)
- [Security rules](../rules/security.md)
- [Cloudflare: Durable Objects pricing and plans](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- [Cloudflare: how Workers KV works, consistency](https://developers.cloudflare.com/kv/concepts/how-kv-works/)
