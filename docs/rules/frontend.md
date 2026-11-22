# Frontend rules

Group FE. Applies to the `frontend` repo (TanStack Start on Cloudflare Workers).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| FE-01 | Build the app with TanStack Start and render on the server (SSR). | First paint and crawlers need HTML; edge caching needs a server render. | Scaffold and build in the `verify` CI job; review. |
| FE-02 | The browser never calls the backend. It calls server functions only, and those call the backend (a backend-for-frontend). | The backend stays unreachable from page scripts, and tokens stay server-side. | Review; e2e test asserts no direct backend request. |
| FE-03 | Access tokens and refresh tokens never reach the browser. The browser holds only an `HttpOnly` session cookie. | Page script injection cannot steal what the page never sees. | Review; e2e test inspects client storage and responses. |
| FE-04 | The API client is generated from the committed OpenAPI document and is never written or edited by hand. | The client cannot drift from the contract (API-09). | `contract` CI job (regenerate and diff). |
| FE-05 | No hard-coded user-facing strings. Every string comes from the message catalogue, in Vietnamese and English. | A bilingual interface breaks when one string skips the catalogue. | Typed message keys fail the type check; lint rule when available; review. |
| FE-06 | Design tokens (colour, type scale, spacing, motion) are defined in exactly one place and consumed through that definition. | Neutral shared tokens let other Ariadnev products reuse them. | Review; a token duplicate check is added when the design system lands. |
| FE-07 | Every animation respects `prefers-reduced-motion`. | Motion must not harm users who disable it. | e2e check with reduced motion on; review. |
| FE-08 | Prototypes live in `prototypes/` and are never imported from `src/`. | A prototype is a design aid, not product code. | Import-boundary rule in lint; review. |

Review-only parts, and why: FE-02, FE-03, FE-06 depend on how code is written, not on a file pattern a linter knows today. Each gets an automated check as soon as the first real code exists to test against.
