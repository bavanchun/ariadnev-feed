# Signed-in check repairs: implementation report

Date: 2026-12-13. Status: DONE. Every PR is open; none was merged by this work. #66, #86, #87 and #88 were merged by the coordinator.

## Pull requests (none merged)

Backend (bavanchun/ariadnev-feed-backend):
- #66 `bugfix/identity-package-advisories`: moves the .NET 10.0.15 band to 10.0.16 for GHSA-jhxf-6qff-p2jg, GHSA-fq9x-gv3c-8fxr and GHSA-47j5-f64q-w7xc. https://github.com/bavanchun/ariadnev-feed-backend/pull/66
- #68 `feature/current-user-roles`: adds `roles` to `GET /v1/me`. `oasdiff breaking` reports no breaking change. https://github.com/bavanchun/ariadnev-feed-backend/pull/68
- After #66 merged, develop was merged into #68 (fb78246). `gh pr update-branch` refused because of a README hash conflict, so the merge was done locally and pushed normally.
- #71 `feature/dev-admin-stand-in`: the updated #68 merged in (7728b7f); development admin option. https://github.com/bavanchun/ariadnev-feed-backend/pull/71

Frontend (bavanchun/ariadnev-feed-frontend), all rebased on develop e2aa375:
- #85 `bugfix/signed-in-member-state`: the first-paint check uses the member session, and the README puts the local sign-in settings into `.dev.vars`. https://github.com/bavanchun/ariadnev-feed-frontend/pull/85
- #86 `bugfix/account-frame-geometry`: closes #68, account frames by geometry with the pixel comparison retired. https://github.com/bavanchun/ariadnev-feed-frontend/pull/86
- #87 `bugfix/import-stars-narrow-column`. https://github.com/bavanchun/ariadnev-feed-frontend/pull/87
- #88 `bugfix/account-strip-current-tab`: one current tab in the account and admin strips. https://github.com/bavanchun/ariadnev-feed-frontend/pull/88
- #89 `feature/dev-admin-session`: admin session for `admin.visual.spec.ts`, stacked on #85. https://github.com/bavanchun/ariadnev-feed-frontend/pull/89

## Cause findings

- **The backend had no roles.** There was no role model and no `roles` in `/v1/me`, so a stand-in admin could not work alone. The owner approved Q1 (roles in `/v1/me`) and Q2 option a (grant compiled out of Release).
- **Local sign-in stayed disabled.** The preview Worker reads its bindings only from `.dev.vars`, and shell exports do not reach it, so the setup timed out on the disabled button. The cause was proven by changing one variable at a time; the fix is in the README of #85.
- **The account frame check was wrong on first run.** It asked every route for the strip and breadcrumbs, which the prototype puts only on some routes. Fixed with per-route declarations and absence checks.
- **The Profile tab was marked current on every nested screen.** The router's default prefix matching set `aria-current="page"` over the caller's value. A unit test failed with two current links on each strip before the fix.
- **`/import-stars` sat in the standard column.** A unit test failed before the fix.
- **Admin frames fail by design.** The product shows "admin unavailable" until the admin API exists. The coordinator moved that criterion to the admin API stage.

## Local runs of `signed-in-visual`

The three runs below were combined on one local merge of all five frontend branches and the backend with `--github-stand-in --seed-feed --dev-admin`.

| Run | Passed | Failed |
|---|---|---|
| 1 | 76 | 34 |
| 2 | 76 | 34 |
| 3 | 76 | 34 |

In every run:
- Both setups and all 40 account frames passed.
- The failures were 32 admin frames (unavailable screen) and 2 first-paint phone cases (#67).

Run 2 was repeated once, because another session's preview server held inspector port 9229.

Other checks:
- **Frontend, each branch:** biome, tsc and parity pass, and vitest passes (639 to 641).
- **Default visual suite on #88:** 490 passed and 10 failed. All 10 failures were load timeouts, and the same specs fail the same way on the parent commit.
- **Backend stand-in branch:** the full Api integration suite passes (83/83), and contract tests pass (74/74).
- **Release build of the stand-in branch:** the solution builds with 0 warnings, and the Release Api DLL has no `DevelopmentAdminGrant`.

## kongming advice

1. **Design.** Go ahead with the hardening: coupling to the stand-in endpoint, a Development-only registration, a narrow grant and a warning log. Split the work into two backend PRs and one frontend PR, and prove absence in layers.
2. **CA1805 in the Release build.** Use a method for the Debug flag, and check the Release build locally because tests cannot catch it.
3. **Sign-in failure.** The cause was confirmed against the Cloudflare docs, and the docs-only fix is right. A fail-fast assertion could follow as an owner-approved change.
4. **Account frames.** Declare the strip and breadcrumbs per route, with absence on both sides. The tab colour is a real product defect to fix in `AppLink`, on its own branch. The admin frames should only be reported.

## Open issues and suggestions

- **The `--project=signed-in-visual` route fails without `E2E_SIGNED_IN=1`.** The config is detected from argv, which worker processes do not see. This dates from #27 and is noted in #85; I did not change it.
- **The backend Dockerfile still pins the 10.0.15 runtime image and SDK.** Follow-up to #66.
- **Process.** I committed the README fix in #85 before consulting kongming. The rule says to consult it first; I consulted it right after, and it confirmed the fix.
- **Branch name.** `bugfix/account-frame-geometry` is used because `test/` is not an allowed branch prefix.
- After the merges, frontend #85 and #89 had develop merged in (no rebase); each conflict was only the Vietnamese README hash. Each passes tsc, biome and vitest 642/642.
- After the merge, #71 checks: Debug and Release builds clean; Release DLL has 0 `DevelopmentAdminGrant`; contract 74/74; integration 83/83.
- The frontend README still lists issue #68 as open, though #86 closed it. Left as a suggestion.
