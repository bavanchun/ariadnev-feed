# Frontend rules

Group FE. Applies to the `frontend` repo (TanStack Start on Cloudflare Workers).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| FE-01 | Build the app with TanStack Start and render on the server (SSR). | First paint and crawlers need HTML; edge caching needs a server render. | Scaffold and build in the `verify` CI job; review. |
| FE-02 | The browser never calls the backend. It calls server functions only, and those call the backend (a backend-for-frontend). | The backend stays unreachable from page scripts, and tokens stay server-side. | `tests/unit/bff-server-only.test.ts` and the server-only marker that fails `pnpm build` on a client import (`verify` CI job); `tests/e2e/bff/bff.spec.ts`: no request leaves the app's origin on the status page with no API configured (`e2e` CI jobs); against a local backend, `tests/e2e/journey/` checks the feed and the signed-in path (local only, not in CI); review. |
| FE-03 | Access tokens and refresh tokens never reach the browser. The browser holds only an `HttpOnly` session cookie. | Page script injection cannot steal what the page never sees. | `tests/unit/bff-server-only.test.ts` (no token names in `src/lib/query/` or `src/routes/`); `tests/e2e/bff/bff.spec.ts` (no token in client storage and no server-only names in the scripts the landing page references, without a session); against a local backend, `tests/e2e/journey/signed-in.spec.ts` checks storage, responses and the session cookie of a signed-in person (local only, not in CI); review. |
| FE-04 | The API client is generated from the committed OpenAPI document and is never written or edited by hand. | The client cannot drift from the contract (API-09). | `contract` CI job (regenerate and diff). |
| FE-05 | No hard-coded user-facing strings. Every string comes from the message catalogue, in Vietnamese and English. | A bilingual interface breaks when one string skips the catalogue. | Typed message keys fail the type check; lint rule when available; review. |
| FE-06 | Design tokens (colour, type scale, spacing, motion) are defined in exactly one place and consumed through that definition. | Neutral shared tokens let other Ariadnev products reuse them. | `tests/unit/tokens.test.ts` (`src/styles/tokens.css` equals the prototype's tokens), `no-raw-colours.test.ts`, `no-arbitrary-values.test.ts` and `motion-tokens.test.ts` in `tests/unit/` (`verify` CI job); review. |
| FE-07 | Every animation respects `prefers-reduced-motion`. | Motion must not harm users who disable it. | Playwright `reduced-motion` project: the specs tagged `@motion` run with `prefers-reduced-motion: reduce` (`e2e` CI jobs); review. |
| FE-08 | Prototypes live in `prototypes/` and are never imported from `src/`. | A prototype is a design aid, not product code. | Import-boundary rule in lint; review. |

FE-02, FE-03, FE-06 and FE-07 have the automated checks named above in the frontend repo, and review still covers the rest: CI has no backend, so the checks that need a real sign-in run only locally; a browser check covers only the pages and animations it visits; and the token tests cannot judge every way a design value could be duplicated.
