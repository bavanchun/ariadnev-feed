# Member home first paint on phones: implementation report

Date: 2026-12-13. Status: DONE. The PR is open: https://github.com/bavanchun/ariadnev-feed-frontend/pull/90 (into develop, Closes #67), and CI is running: https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49120156523.

## Cause (proven)

- **Streaming.** `/home` had no loader. The three tiles backed by the feed feature (`latest-news`, `releases`, `vietnamese`) were Suspense boundaries streamed after the first bytes. The raw HTML held list skeletons, later swapped through `$RC`. `releases` and `vietnamese` resolve to their static unavailable state.
- **No rows without a box.** `latest-news` arrived as an empty `.tile-content`: `NewsRows` needs the box `useContentBox` measures in the browser, and the server has none. On the phone grid (`.is-single-phone`) a tile takes its content's height, so the tile was 88 px (the minimum row) and grew to 370 px after measurement.
- **The numbers match.** 3348 - 3066 = 282 = 370 - 88. The earlier 2994 reading is the same state with skeletons not yet swapped.

## Fix

- `src/routes/_app/home.tsx` and the new `src/features/home/preload-tiles.ts`: the loader fills each tile's `featureScreenKey` cache entry when the API offers the feature and a source exists. It never throws and never retries. The server HTML now has 0 streamed segments (previously 3).
- `src/features/home/tiles/tile-parts.tsx` (`NewsRows`):
  - Before measurement it draws the nominal multi-column count for the tile's rows (`nominalContentHeight` in `use-content-box.ts`).
  - It marks the rows the phone grid leaves out.
  - On the phone grid outside edit mode, the count is `singleColumnNewsCount(h)`, which depends only on the tile's rows.
  - The age text carries `suppressHydrationWarning`.
- `src/features/home/home.css`: a container-query rule gives unmeasured rows on the phone grid the two-line form and hides the marked ones.
- `latest-news-body.tsx` and `vietnamese-body.tsx` use the new `NewsRows` props.
- The README and its Vietnamese translation no longer list #67 as an open reason the signed-in set fails.

## Measurements

| Viewport | Before: first / loaded | After: first / loaded |
|---|---|---|
| Phone 390 | 3066 / 3348 (spec) | 3348 / 3348 |
| Tablet 820 | equal (spec passed) | 2283 / 2283 |
| Desktop 1280 | equal (spec passed) | 1868 / 1868 |

The loaded latest-news tile is the same before and after at all three widths: 370/534/633 px high, with 4/5/5 rows.

## Verification

- **Signed-in first-paint spec:** 6/6 after the fix (dark and light at three viewports); 4/6 before, with the phone cases failing at 3066 vs 3348.
- **Static checks and unit tests:** biome and tsc are clean. Vitest passes 650/650, including 8 new tests in `tests/unit/home-first-paint.test.ts`.
- **Default home specs, run serially:** 49 passed and 2 failed. The specs were `tests/e2e/home`, `visual/home.visual`, `visual/home-screen.visual` and `a11y/home.a11y`. The failures are `a11y/home.a11y.spec.ts` edit mode, dark and light.
- **Console:** no console errors on `/home` at phone or desktop size.
- **Cache headers:**
  - Anonymous `/`, `/feed` and `/home` give the same headers as an origin/develop build; `/home` answers 307 to sign-in before any loader runs.
  - The member's `/home` stays `private, no-store`.

## Blocker: the a11y edit-mode spec

The spec opens `/kit/screens/home`, then waits for `html[data-hydrated]` and then for `.tile-content > *`, and then clicks Edit.

- **The kit screen hydrates late.** It is a `React.lazy` component inside Suspense, so it hydrates after the root marker. A click in that window reaches the button but React never handles it. I reproduced this on an origin/develop build as well.
- **The spec relied on client-only rows.** On develop, `.tile-content > *` matched only after client measurement, which is roughly 1 s later, after the lazy screen had hydrated. Server-rendered rows make that wait match at once.
- **A marker already exists.** The repo's own readiness marker, `readyKitScreen` (`[data-screen-region][data-screen-ready]` in `tests/e2e/support/kit-screen.ts`), fixes it: the click landed 3/3 times on the fix build.

Proposed test change (outside my file scope, so it needs approval):
- **`tests/e2e/a11y/home.a11y.spec.ts`:** wait for `readyKitScreen` after `waitForHydration`, before the mode branch, and keep the content wait.
- **`tests/e2e/home/tile-settle.spec.ts`:** add the same wait. It passed here, but it clicks Edit on the lazy screen after the same proxy wait, so it can flake under load.

This does not loosen a check: every assertion stays. It replaces an accidental readiness proxy with the repo's marker. kongming agreed and advised a `--repeat-each=5` run with default workers afterwards.

## Environment notes

- **Backend:** it ran from a detached worktree at origin/develop, because the local backend checkout lacks the advisory bump (NU1903). `aspire run` ignored the requested dashboard port and took a random one (28272). Port 18080 was never touched.
- **Local secret:** the vault had no entry for the local web client secret, so a random development value was generated into the scratchpad (mode 600) and into the git-ignored `.dev.vars`. It was never printed.
- **Cleanup:** all servers, the AppHost and its containers are stopped, and the helper worktrees are removed. The fix worktree remains at `worktrees/frontend-bugfix-member-home-first-paint` (with `.dev.vars` and `.auth/`, both git-ignored).

## Follow-ups (suggestions)

- Every other tile body also draws nothing until measured. Each will shift the phone layout the same way when its data source lands.
- A member with a saved layout still gets the default layout in the server HTML.
- Running `pnpm build` rewrites the generated Paraglide output, which breaks vitest until `pnpm run prepare` runs again.

## After approval

- **Merge.** origin/develop (#89) was merged normally (39f6b3a). The README conflict was resolved by keeping develop's wording without the #67 clause, in both languages, and recomputing the translation hash.
- **Spec change.** Commit 34ffc3c adds the `readyKitScreen` wait to `tests/e2e/a11y/home.a11y.spec.ts` and `tests/e2e/home/tile-settle.spec.ts`; every assertion stays.
- **Repeated run.** Both specs with `--repeat-each=5` and 4 workers: 50 of 50 passed.
- **Checks on the merged branch:** tsc, biome, vitest (650/650) and docs parity all pass.
- **PR.** Pushed normally and opened #90 with the heights table, a note on the readiness race, and the two follow-ups.
