# Owner's real sign-in sheet for frontend #73, refreshed for develop

Date: 2026-12-13. Checked against frontend `origin/develop` `1f5ec9e` and backend `origin/develop` `77c27f3`. Nothing committed; the frontend and backend working trees were not changed (only `git fetch`).

## Deliverables

All in `plans/261213-0712-close-stages-1a-to-3/reports/`:

- `owner-real-sign-in.md`: the English sheet. It holds the prerequisites, a secrets table, 11 steps, the 10-line record and what changed since the 2026-11-26 sheet.
- `owner-real-sign-in.vi.md`: the Vietnamese copy; English prevails.
- `owner-real-sign-in-start.sh`, `owner-real-sign-in-stop.sh`: both executable and shellcheck-clean, and they avoid bash 4 features so they run on the bash 3.2 that ships with macOS.

## Sources

- The checklist at `60b2eb2` was used as the base.
- The 2026-11-26 sheet and its two scripts were never committed. A search of the history of all four repos (`--all`, file names and `-S` content) and of the file system found nothing. The sheet and scripts were rebuilt from the checklist and the current code.

## Verified against current develop

- **Real GitHub vs the stand-in:** the AppHost uses real GitHub whenever `--github-stand-in` is absent (`StandInOptions`).
  - `GITHUB_OAUTH_CLIENT_ID`, `GITHUB_OAUTH_CLIENT_SECRET` and `ARIADNEV_WEB_CLIENT_SECRET` reach the AppHost parameters through `SecretParameterAliases`.
  - A stored `Parameters:*` value would take precedence over these variables. Values typed into the dashboard prompt are stored under `~/.aspire/secrets`. The AppHost has no `UserSecretsId`, so that is the only store.
- **Callbacks:**
  - The web client redirect `http://localhost:3000/auth/callback` is set in `appsettings.Development.json`, and the issuer is `http://localhost:18081/v1/`.
  - The GitHub OAuth App callback must be `http://localhost:18081/v1/connect/github/callback` (`AuthorizationEndpoints.GitHubCallbackPath`).
- **Web client secret:** `OpenIddictClientSeeder` updates the web client on every start. So the start script can make a fresh random web client secret for each run, and the owner needs only the two GitHub values.
- **Frontend settings:** the frontend reads its settings from `.dev.vars` only. The tests serve the build with `pnpm build && vite preview --port <port> --strictPort`, and the start script does the same on port 3000.
- **Cookie:** `__Host-av-session` is `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, with no `Domain`.
- **Member 403:** `/admin` decides from `roles` (`isAdmin`: `roles.includes("admin")`). A real GitHub account gets no role locally, because the development admin grant needs the stand-in with `--dev-admin`. So the member 403 is still the expected result.

## Script behaviour

**Start script** (`owner-real-sign-in-start.sh`):

1. Preflight, before anything starts:
   - tools, Docker running, and Node 24;
   - ports 3000 and 18081 free (it prints who holds a busy port and never stops it);
   - both checkouts on `develop` and equal to `origin/develop`;
   - no existing `.dev.vars`, no earlier run recorded, and no stale values under `~/.aspire/secrets`.
2. Secrets:
   - Takes the two GitHub values from the environment, or from a hidden `/dev/tty` prompt.
   - Refuses with exit code 2 when a value is missing and there is no terminal, or when a value contains white space.
   - Makes a 256-bit hex web client secret when none is exported.
   - Values stay in unexported shell variables and are never printed.
3. Starting:
   - Writes `.dev.vars` with mode 600, then runs `pnpm install --frozen-lockfile && pnpm build` with the secret variables removed.
   - Starts `aspire run --non-interactive --nologo --apphost …` with no stand-in flag. Only this subshell exports the three values.
   - Waits up to 15 minutes for `/v1` and the discovery document.
   - Then starts `vite preview` on port 3000 without the secrets.
   - Each background job gets its own process group (`set -m` only while forking).
4. Records the group id and the leader's start time, plus the listener PIDs on both ports, under `~/.local/state/ariadnev-owner-sign-in/` (mode 700).
5. On any failure it shows the log tail with `code=`, `state=`, `t=` and `token=` masked, then runs the stop script.

**Stop script** (`owner-real-sign-in-stop.sh`):

1. Stops only the recorded groups, with SIGINT, then SIGTERM, then SIGKILL. It leaves a group alone when its leader's start time no longer matches (a reused PID).
2. Stops the recorded listeners only if the same PID still holds the port.
3. Deletes the `.dev.vars` it recorded.
4. Removes Aspire's on-disk copies with the backend README's cleanup.
5. Prints `port N: free` for both ports. It exits 1, naming the holder, when anything is still held.

**Dry checks done** (no real backend and no real secrets were used): stand-in `aspire`, `pnpm`, `docker`, `dotnet` and `lsof`, throwaway git repos on `develop` with an origin, and a separate `HOME`. Cases covered:

- `--help`, unknown arguments, a flag missing its value, and a bad directory;
- a secret missing with no terminal, a value with white space, and a bad web secret;
- a branch other than `develop`, an existing `.dev.vars`, stale Aspire values (the stop script removed only the matching folders);
- the happy path:
  - the backend received the three names, and no `--github-stand-in` was passed;
  - the web app received none of them;
  - `.dev.vars` had mode 600, five keys, and a secret equal to the backend's;
  - no secret appeared in the output or logs;
- a second start while running (refused);
- the backend failing at start (cleaned up automatically, and `.dev.vars` removed);
- an unrelated listener on port 3000 (start refused, and stop left it running);
- a reused-PID guard;
- no process left behind after stop.

Workspace checks: `scripts/check-docs.sh` and `.policy/check-docs-parity.sh .` pass, and `gitleaks dir` on the reports folder finds no leaks.

## Changes to #73's "Done when"

1. **Where the record goes.** "Added to the frontend release record in the workspace repo (at `60b2eb2`…)": that plan folder is gone. Phase 6 now puts the ten lines into a Stage 3 evidence file under `docs/roadmap/evidence/`, in both languages, for the 0.2.1 closure. The issue should say so.
2. **"No page requests to `localhost:18081`."** Sign-in (authorize and the GitHub callback) and sign-out (end-session) navigate the browser through `localhost:18081` by design. The line now means Fetch/XHR requests only, checked with that filter on `/home`, `/account` and `/admin`.
3. **"No domain."** Developer tools show a host-only cookie's Domain as `localhost`. The line now asks for host-only, with no leading dot, rather than an empty Domain field.
4. **Member 403.** The expected result is unchanged, but it now depends on `GET /v1/me` `roles` (frontend #91 contract sync). A real account has no role locally, so 403 is still correct.
5. **"How to run it" links.** The 2026-11-26 sheet and scripts do not exist in any repo. The issue should point to the new files once they are committed.

## Concerns

- The new files are not committed. For the owner to run the paths in the sheet from the workspace, they must be committed to the workspace, or sent along with `--backend`/`--frontend`.
- The scripts were not run on macOS. Bash 3.2 compatibility was reviewed (`printf -v`, `declare +x`, `${!1}` and `set -m` all exist in 3.2), but the scripts ran only under bash 5 on Linux.
- How real Aspire shuts down on SIGINT in `--non-interactive` mode was not exercised. Only the stand-ins were. The fallback is SIGTERM/SIGKILL plus the recorded listener PIDs. If a port is still held, stop exits 1 and prints the `aspire stop --apphost …` command.
- The cleanup (as the backend README prescribes) removes every `AriadnevFeed-*` dashboard run folder, not only this run's.
- On macOS, `lsof` without sudo cannot see listeners owned by root. A root process on port 3000 or 18081 would pass the preflight. `vite preview --strictPort` or the backend would then fail, and the start script cleans up.
- The local `frontend/` checkout here is two commits behind `origin/develop` (#75, #92). Neither touches sign-in.

Status: DONE_WITH_CONCERNS
Summary: The English and Vietnamese sheets and the start/stop scripts are ready, checked against current develop and dry-run with stand-ins. They are not committed and not yet run on macOS or with real Aspire.
Concerns/Blockers: The files must be committed or sent before the owner runs them. #73's "Done when" needs four wording updates and new links.
