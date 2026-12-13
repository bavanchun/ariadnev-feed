# Owner's real GitHub sign-in (frontend #73)

Checked against frontend `develop` at `1f5ec9e` and backend `develop` at `77c27f3` (2026-12-13). This is the one sign-in check that uses the real GitHub OAuth App, so only you run it, on the MacBook that holds the OAuth App values. Budget about 20 minutes; the first backend start can take up to 15 minutes by itself.

Never send, paste or screenshot a token, a client secret, an authorization code, a cookie value, a URL containing `code=` or `state=`, or the start script's logs. The record at the end asks only for names, statuses and yes/no.

## Before you start

- **Tools:** Docker Desktop running; the .NET SDK from the backend's `global.json`; Aspire CLI 17.0.0 (backend README, "Set up"); Node.js 24.22.3; pnpm 12.21.0 (pnpm switches to it by itself); Python 3; git. macOS already has `lsof` and `curl`.
- **Checkouts:** the workspace with `backend/` and `frontend/` inside it, both on `develop` and pulled (`git pull --ff-only`). The start script refuses any other state.
- **Ports:** nothing else holds 3000 or 18081. The backend accepts only `http://localhost:3000/auth/callback` as the local return address.
- **Browser:** Chrome (or Chromium) or Firefox. Safari refuses `Secure` cookies on `http://localhost`.
- **GitHub OAuth App:** your local development app, never the production one. Its "Authorization callback URL" must be exactly `http://localhost:18081/v1/connect/github/callback`.

### Secrets: what you need and where they go

| Name | What it is | How you give it |
|---|---|---|
| `GITHUB_OAUTH_CLIENT_ID` | The local GitHub OAuth App's client ID | The start script asks for it with hidden input. Paste it from your vault or password manager |
| `GITHUB_OAUTH_CLIENT_SECRET` | The local GitHub OAuth App's client secret | Same: hidden prompt |
| `ARIADNEV_WEB_CLIENT_SECRET` | The secret the web app and the local backend share | Nothing to do: the script makes a fresh random value for each run. If you export your own (vault entry `ARIADNEV_WEB_CLIENT_SECRET`), it may hold only letters, digits and `. _ ~ -` |

If you prefer, export them in your own shell before step 1 without echoing them, one line per name:

```bash
IFS= read -r -s GITHUB_OAUTH_CLIENT_ID && export GITHUB_OAUTH_CLIENT_ID
IFS= read -r -s GITHUB_OAUTH_CLIENT_SECRET && export GITHUB_OAUTH_CLIENT_SECRET
```

The script gives the GitHub values only to the backend process. It writes the shared web secret into `frontend/.dev.vars` (mode 600), because the web app reads its settings from that file only. Exported variables do not reach it. The stop script deletes that file. Never type a value into the Aspire dashboard's parameter prompt: it stores what you type on disk.

## Steps

1. From the workspace root, run `bash plans/261213-0712-close-stages-1a-to-3/reports/owner-real-sign-in-start.sh`. If the scripts were sent to you separately, run them from any folder and add `--backend <path to backend> --frontend <path to frontend>`. Wait for `Ready.` Copy the three lines under it (`started`, `backend`, `frontend`) for record line 1. If the script stops with an error, it has already stopped what it started. Send the error line, not the log.
2. Open a new private window in Chrome or Firefox. Open the developer tools, then the Network tab, and turn on "Preserve log" (Firefox: "Persist Logs").
3. Go to `http://localhost:3000/sign-in` and choose "Continue with GitHub" ("Tiếp tục với GitHub"). If the page says signing in with GitHub is not connected, stop here and write that on line 2.
4. GitHub's own page at `github.com` opens. Sign in there if asked and approve the app.
5. You should land signed in on `/home`, with no other page shown in between.
6. In the developer tools, open Application (Firefox: Storage), then Cookies for `http://localhost:3000`, and find `__Host-av-session`. Check `HttpOnly` and `Secure` are ticked, `SameSite` is `Lax`, `Path` is `/`, and `Domain` is `localhost` with no leading dot (a host-only cookie). Do not copy or screenshot the value. While you are there, look through the other cookies, Local Storage, Session Storage and IndexedDB for anything that looks like a token: a long string starting with `eyJ`, or a long random string. Answer yes or no; never copy it.
7. Open `http://localhost:3000/account`. Your GitHub name should show on the profile.
8. Open `http://localhost:3000/admin`. You should see the 403 screen for a member: a "Go home" ("Về trang chủ") button and no offer to sign in as an admin. In the Network tab, the `admin` document should have status 403.
9. In the Network tab, choose the Fetch/XHR filter and type `18081` in the filter box. Nothing should be listed. The page navigations during sign-in and sign-out that go through `localhost:18081` and `github.com` are expected; they show under "Doc" or "All", not under Fetch/XHR.
10. Sign out from the avatar menu ("Sign out" / "Đăng xuất"). Reload `http://localhost:3000/account`. You should be a guest again (sent to sign-in), and `__Host-av-session` should be gone from the cookies.
11. Close the private window. Run `bash plans/261213-0712-close-stages-1a-to-3/reports/owner-real-sign-in-stop.sh`. It should end with `port 3000: free` and `port 18081: free`. It stops only what the start script launched, deletes `.dev.vars`, and removes every parameter value and dashboard run Aspire stores for this backend under `~/.aspire` (including values saved by an earlier run; your GitHub client ID and secret stay in your vault).

## The record to send back

Ten lines. Yes or no, plus names and statuses only. If a line is "no", add a few words of your own: the screen, the text of the error banner, or the status code.

1. Date and time, browser name and version, and the `backend` and `frontend` commits from step 1.
2. GitHub's own page at `github.com` opened and you approved there: yes/no
3. Landed signed in on `/home` with no page in between: yes/no
4. `/account` shows your GitHub name: yes/no
5. `/admin` shows the member 403 screen ("Go home", no admin sign-in offer) and the document status is 403: yes/no
6. `__Host-av-session` after sign-in is `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, host-only (`localhost`, no leading dot): yes/no
7. After sign-out you are a guest on `/account` and `__Host-av-session` is gone: yes/no
8. No token-like value in any other cookie, Local Storage, Session Storage or IndexedDB: yes/no
9. No Fetch/XHR request to `localhost:18081` while on `/home`, `/account` and `/admin`: yes/no
10. The stop script printed `port 3000: free` and `port 18081: free`: yes/no

## What changed since the 2026-11-26 sheet

- The web app now reads `API_BASE_URL`, `PUBLIC_ORIGIN`, `OIDC_ISSUER`, `OIDC_CLIENT_ID` and `OIDC_CLIENT_SECRET` from `frontend/.dev.vars` only. The start script writes that file and the stop script removes it.
- The start script builds the web app and serves the build on port 3000 (`vite preview`, the same way the tests serve it), instead of `pnpm dev`.
- The web client secret no longer has to come from the vault: the script makes one for each run, and the backend takes it on every start.
- `GET /v1/me` now returns `roles`, and the web app opens admin pages only for the `admin` role. A real GitHub account gets no role locally, so the 403 on `/admin` is still what you should see.
- Line 9 now says how to tell page requests (Fetch/XHR) apart from the sign-in and sign-out redirects, which do pass through `localhost:18081`.
