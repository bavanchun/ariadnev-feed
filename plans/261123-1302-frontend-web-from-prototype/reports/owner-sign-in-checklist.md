# Owner's real sign-in checklist

Purpose: the one real GitHub sign-in through the web app's BFF that closes the sign-in part of the stage (the final owner-only check). It is the only step that uses the real GitHub OAuth App; every other sign-in check runs on the development stand-in.

Never write a token, the client secret, an authorization code or a full cookie value into any note, screenshot, chat message or file. Record names, statuses and attributes only.

## Before you start

- The sign-in change (BFF `/sign-in`, `/auth/github`, `/auth/callback`, `/auth/sign-out`) is merged into the frontend `develop` branch, and the admin-guard tests are merged.
- Nothing else holds port 3000 (`lsof -i :3000` prints nothing). The backend registers only `http://localhost:3000/auth/callback` as a redirect for local sign-in.
- Use Chromium or Firefox. Safari refuses `Secure` cookies on `http://localhost`.
- The GitHub OAuth App exists, its callback is the backend's GitHub callback, and you can sign in to GitHub in this browser.

## Steps

1. Start the backend **without** the stand-in: `aspire run` in the backend repo, with no `--github-stand-in` argument. Load the GitHub OAuth parameters (client id and secret) into the backend's configuration from the vault, the way the backend README says. Wait until the backend answers on `http://localhost:18081/v1`.
2. In the frontend worktree on `develop`, copy `.dev.vars.example` to `.dev.vars` and set `API_BASE_URL=http://localhost:18081`, `PUBLIC_ORIGIN=http://localhost:3000`, `OIDC_ISSUER=http://localhost:18081/v1/`, `OIDC_CLIENT_ID=ariadnev-feed-web`. Take `OIDC_CLIENT_SECRET` from the vault entry `ARIADNEV_WEB_CLIENT_SECRET`. Do not print it.
3. Start the app on port 3000 (`pnpm dev`, or the built Worker on port 3000).
4. In a fresh private window of Chromium or Firefox, open `http://localhost:3000/sign-in`. Choose "Continue with GitHub". Approve the request on GitHub's own page.
5. You should land signed in on `/home` with no screen in between. Open the browser's developer tools, Application (or Storage) tab, Cookies for `http://localhost:3000`.
6. Visit `http://localhost:3000/account` (the profile shows your GitHub name) and `http://localhost:3000/admin` (the 403 screen for a member, with a "go home" button and no admin sign-in offer).
7. Sign out from the avatar menu. Reload `/account`: you are a guest again. Reuse of the old cookie value gives a guest too (the orchestrator checks this from the recorded name only, so do not paste the value).
8. Stop the app and the backend, and delete `.dev.vars` if you do not keep it.

## What to record

Write these down, in your own words or as a screenshot with the value column hidden:

- Browser and version, date and time.
- Whether step 5 landed on `/home` without an extra screen.
- Status codes of: the redirect from `/auth/callback` (expected 302), `/account` (200), `/admin` (403).
- For the cookie `__Host-av-session`: it is present after sign-in and gone after sign-out; `HttpOnly` yes; `Secure` yes; `SameSite` Lax; `Path` `/`; `Domain` empty (host-only); expiry. **Not the value.**
- Whether any other cookie, `localStorage`, `sessionStorage` or IndexedDB entry holds something that looks like a token (a long `eyJ…` string or an opaque access token). Say yes or no, never copy it.
- Anything that looked wrong: an error banner on `/sign-in`, a flash of an intermediate page, a request in the Network tab going to `localhost:18081` from the page (every request should go to `localhost:3000`).

Send the record to the orchestrator.

## What the orchestrator checks afterwards

- Cookie: the name has the `__Host-` prefix; the recorded attributes are `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, no `Domain`.
- Status and flow: the callback redirects once to `/home`; `/account` is 200; `/admin` is 403 with `Cache-Control: private, no-store`; sign-out ends the session.
- No token anywhere in the record, the screenshots or the page's storage.
- Network: no browser request went to the backend's origin.
- The signed-in member admin spec (`tests/e2e/signed-in/admin-refuses-member.spec.ts`) has passed with a member session from the development stand-in; it may also be run once with a storage state taken from this real session (kept in the git-ignored `.auth/` folder, deleted after the run).
- Then the plan marks the real sign-in item done, or "pending the owner" with the reason if any step failed. The orchestrator never runs a step of this list for you.
