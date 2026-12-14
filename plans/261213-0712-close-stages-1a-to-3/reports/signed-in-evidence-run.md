# Signed-in end-to-end evidence run (2026-12-14, Asia/Saigon)

## Result

The signed-in project ran to completion once: 110 tests, 78 passed, 32 failed, 0 skipped, 0 flaky. All 32 failures are in `tests/e2e/signed-in/admin.visual.spec.ts` (issue #83), as expected. No other failure.

A first invocation with the README command did not get past setup (see below).

## Commits

- Frontend `develop` = `origin/develop`: `28d732773e7bd4d24b619e8dade55e83d0c2e848` (PR #93)
- Backend `develop` = `origin/develop`: `77c27f34b391b51252f24f86e42e8eb278e455a3`

## Commands

Backend, from `backend/`, through `ak host gate --`:

    .local/aspire/aspire run --non-interactive --nologo --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in --dev-admin

Frontend, from `frontend/`, after `pnpm install --frozen-lockfile`:

    E2E_SIGNED_IN=1 E2E_PORT=3000 PROTOTYPE_PORT=4139 ak host gate -- pnpm playwright test --project=signed-in-visual

`--seed-feed` was not used; the frontend README does not ask for it. The web client secret was a random value made for this run, not one from the vault, and was never printed.

## Counts

| Spec file | Passed | Failed |
|---|---|---|
| `support/sign-in.setup.ts` (setup) | 2 | 0 |
| `signed-in/account-menu-name.spec.ts` | 1 | 0 |
| `signed-in/account.visual.spec.ts` | 50 | 0 |
| `signed-in/admin-refuses-member.spec.ts` | 9 | 0 |
| `signed-in/admin.visual.spec.ts` | 8 | 32 |
| `signed-in/home-stable-first-paint.spec.ts` | 6 | 0 |
| `signed-in/home.visual.spec.ts` | 2 | 0 |
| Total | 78 | 32 |

The 32 failures are the routes overview, sources, moderation, users, digests, ingestion, api and audit, each in dark and light at desktop and phone. Each reports `product region size, prototype is <width>x<height>` as its error.

Duration: 3.3 minutes (Playwright); 04:47:51 to 04:51:11 wall clock, including the gate and the build. Workers: 4. Retries: 0.

## First invocation

The same command without `E2E_SIGNED_IN=1` (the form in the frontend README) ran 04:47:09 to 04:47:36: 1 failed, 109 did not run.

- Test: `[signed-in-setup] sign-in.setup.ts:37 sign in as the development member`
- Error: `Project "signed-in-setup" not found in the worker process. Make sure project name does not change.`
- Likely cause (read from `playwright.config.ts`, not separately proven): the config turns the signed-in projects on by looking for `signed-in-visual` in `process.argv`, which worker processes do not have. They do inherit `E2E_SIGNED_IN=1`.

## Cleanup

- Stopped the AppHost and its services. No new containers, volumes or networks remain.
- Ports 3000 and 4139 are free, and nothing from this run listens on 18081. Listeners on `127.0.0.1:18080`, `[::1]:18080` and `172.26.0.1:18081` were there before the run and were left alone.
- Removed `frontend/.dev.vars`, `frontend/.auth/` and this run's Aspire dashboard folder.
- Not removed: `frontend/dist/` (a local hook blocks access; the build may have copied the now-dead run secret to `dist/server/.dev.vars`), the Playwright output folders, and a new `~/.aspire/secrets/apphost-d5ee941df5ff1795/` holding generated local service passwords.
- No code changed; both checkouts are clean.

## Verification run after the config fix

Done 2026-12-14, about 04:55 to 05:07 (Asia/Saigon), in the frontend worktree on `bugfix/signed-in-project-in-workers`. Backend `77c27f34b391b51252f24f86e42e8eb278e455a3`. Pull request: https://github.com/bavanchun/ariadnev-feed-frontend/pull/97 (CI green, not merged).

Cause, now proven: a temporary probe in `playwright.config.ts` showed the runner with the CLI arguments and every worker with none. The fix records an argument-based choice in `E2E_SIGNED_IN` / `E2E_BACKEND`, which workers inherit.

| Commit | Tree (`git rev-parse HEAD^{tree}`) | Content |
|---|---|---|
| `41f2c3841eb1324e6ec3e4242a1795774aa0ee2b` | `9cc01daa791c2a457289e4a727d784c33a6412f7` | config fix |
| `3d518c11264cd5d10bb1dc955a9f7e2386084bc4` | `59714e5ad7a2042aba7b2ac643e4a337b213bac5` | README journey command sets `OIDC_ISSUER` (both languages) |

Commands, run through `ak host gate --` with `E2E_SIGNED_IN` and `E2E_BACKEND` unset:

    E2E_PORT=3000 PROTOTYPE_PORT=4139 pnpm playwright test --project=signed-in-visual
    E2E_PORT=3000 PROTOTYPE_PORT=4139 pnpm playwright test tests/e2e/journey tests/e2e/auth-flow
    OIDC_ISSUER=http://localhost:18081/v1/ E2E_PORT=3000 PROTOTYPE_PORT=4139 pnpm playwright test tests/e2e/journey tests/e2e/auth-flow

| Run | Code | Backend options (besides `--github-stand-in`) | Result |
|---|---|---|---|
| Signed-in, before the fix | `28d7327` | `--dev-admin` | 1 failed, 109 did not run (project not found) |
| Journey, before the fix | `28d7327` | `--dev-admin` | 3 failed, 4 did not run (project not found) |
| Signed-in, after the fix | `41f2c38` | `--dev-admin` | 78 passed, 32 failed, all in `admin.visual.spec.ts` (issue #83) |
| Journey, after the fix | `41f2c38` | `--seed-feed --dev-admin` | 2 passed, 5 failed (setup mistake: `--dev-admin` adds an account page; `OIDC_ISSUER` unset) |
| Journey, after the fix | `41f2c38` | `--seed-feed` | 6 passed, 1 failed (`OIDC_ISSUER must be set for the journey`) |
| Journey, corrected command | `3d518c1` content | `--seed-feed` | 7 passed |

`pnpm biome ci` (exit 0) and `pnpm tsc --noEmit` passed on the fix; `pnpm vitest run` passed before the README commit.

Cleanup: the three AppHost runs are stopped with their processes and containers, and ports 3000 and 4139 are free. The worktree's `.dev.vars` and `.auth/` are removed. The worktree's `dist/` is still there because a local hook blocks access to it; it may hold a copy of the now-dead run secret.
