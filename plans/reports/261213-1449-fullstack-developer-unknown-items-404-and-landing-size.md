# Unknown detail items 404 (#63) and landing first-load size (#72)

Date: 2026-12-13 (Asia/Saigon). Repo: `bavanchun/ariadnev-feed-frontend`. Worktrees under `worktrees/` (`frontend-bugfix-unknown-detail-items-answer-404`, `frontend-perf-landing-first-load`); the `frontend/` main checkout was never switched.

## #63: unknown digest, repository and compare items

- Branch `bugfix/unknown-detail-items-answer-404`. PR https://github.com/bavanchun/ariadnev-feed-frontend/pull/80 ("Refs #63"), merged into develop by the owner (e2aa375). #63 stays open on purpose.
- **The issue's premise does not hold today.** `openapi/v1.json` has only `/v1`, `/v1/feed/items`, `/v1/feed/items/{id}` and `/v1/me`. `digests` and `repositories` are expected relations the API does not publish, and only the feed has a source in `src/features/*/sources/`. So the three routes render their designed unavailable state with HTTP 200 and never ask the API, before and after the change (checked on a production build).
- **Delivered:** the feature-agnostic loader helper `src/app/reject-unknown-item.ts`, which replaces the story-only one and is used by the story, digest day, repository and compare routes. Compare uses `loaderDeps` with one shared id parser. Unit tests cover each screen's params: 404 becomes not-found; 500, 403 and unreachable keep the generic error; a known item fills the cache once; nothing is asked without the feature or a source. The README is updated in both languages. Anonymous response headers are identical before and after.
- **Not delivered:** an end-to-end check on HTTP 404 and the not-found copy in both locales. It cannot pass without faking a source or endpoint (CORE-10). This was confirmed with kongming and recorded in the PR and in an issue comment. It belongs with the first digests or repositories source.
- **Regression found and fixed in the same PR:** CI `first-load-bundle.spec.ts` failed, because `comparedIds()` in `loaderDeps` (eager route code) read `maxCompared` from `compare-screen.tsx`, which imports the charts. The constant moved to `compare-model.ts` (496060a). The CI run after the fix was fully green.

## #72: landing first-load size

- Branch `feature/landing-first-load`, renamed from the briefed `perf/landing-first-load` because the pre-push branch-name rule rejects `perf/`. PR https://github.com/bavanchun/ariadnev-feed-frontend/pull/84 ("Refs #72"; target not met). #72 has a comment with the numbers and the reason.
- **Method:** new `scripts/measure-first-load.mjs`, documented in the README and `AGENTS.md` in both languages. It runs a production build under preview with Chromium on a mobile profile (412x823, 150 ms RTT, 1.6 Mbit/s, 4x CPU), with no cache and no service worker. It counts the scripts whose request starts before FCP, plus everything requested by load, at gzip level 9 of the served bytes, and records CLS from a layout-shift observer.
- **Cause:** route options other than the component load with every page. The sign-in and sign-up `validateSearch` imported `auth-pages.tsx`, pulling the auth forms, Base UI field and landing previews. Zod classic in seven route validators brought `to-json-schema` (the `schemas` chunk, 22.4 kB). The root rendered the iOS install dialog.
- **Changes:** `src/features/auth/auth-search.ts`; route validators on `zod/mini` (same pinned zod 4.6.7); the iOS dialog lazy-loaded once asked for. The kit screen readiness marker is described below.

| Route | Before: scripts / gzip kB before FCP | After | CLS before / after |
|---|---|---|---|
| `/` | 121 / 335.6 | 107 / 294.2 | 0 / 0 |
| `/feed` | 150 / 389.6 | 138 / 356.2 | 0 / 0 |
| `/home` (guest, lands on `/sign-in`) | 118 / 325.7 | 116 / 298.9 | 0 / 0 |

Each figure is 3 runs, identical in bytes. The baseline is develop 3c8149d. FCP is in the PR but noisy, because the host ran at about 100 % CPU. There is no Lighthouse score: no tool is installed, and I added none.

- **Why 200 kB is not reachable without a design or framework change:** what `/` still needs (module-attributed gzip kB) is react-dom/React 74.7, TanStack Router 32.9, Start/seroval/Query 22.4 (framework 130), Base UI and Floating UI 54.6, tailwind-merge and icons 18.7, Paraglide 17.6, motion 15.1, zod/mini 5.7, app 40.2. With all Base UI and motion deferred it would still be about 212 kB, and deferring them is a design decision for the owner.
- **Regression found and fixed (3d81ac1):** CI failed the forgot-password kit comparison (region 1440x255 vs 900). Proven cause: kit screens load lazily, and their CSS arrives with them. The kit page's SSR HTML lacked the auth stylesheet, while the real `/forgot-password` and `/sign-in` keep it in their SSR head. A delayed-CSS repro gave 255 px with the old wait and 900 px with the new one in 3 of 3 runs. Fix: a `data-screen-ready` marker set inside the screen's Suspense boundary, waited on by `tests/e2e/support/kit-screen.ts` and the auth kit axe spec. This is a stricter precondition; no tolerance, timeout or retry changed.
- **Merged develop after #80** (a4b7e47): only the translation source hash conflicted.
- **Local, on the merged tree:** biome, tsc and vitest (60 files, 639 tests) pass, and the affected e2e specs pass 125 of 125. The full local `pnpm playwright test` was not completed: kit and component specs time out at random on this saturated host (the same 24-test selection failed 9 on develop and 11 on a branch). The hosted CI run 49104272854 on a4b7e47 passed every job, all five e2e shards included.

## Process notes

- kongming was consulted three times: the #63 premise, the Paraglide build-then-vitest trap, and both CI regressions.
- Every preview and Playwright server I started was stopped. Ports 4150, 4151 and 4152 are free.
- The coordinator's runner change: both branches were rebased (before first push) or merged (after) onto develop with `ubuntu-24.04` runners. Nothing was force-pushed, and no run queued on self-hosted runners.

## Suggestions (not done)

- A local `pnpm build` rewrites `src/i18n/paraglide/` into the Vite virtual form, and `pnpm vitest run` then fails to import messages until `pnpm run prepare` runs again. CI is unaffected because it runs vitest first.
- `src/app/feature-sources.ts` globs sources eagerly, and route loaders now reach it. A future source importing UI code would join every first load.
- The story's journey check asserts the Vietnamese not-found copy only.
- Compare: one stale id makes the whole page not-found; a per-id result in the contract would avoid that.

## Unresolved questions

- Should the owner accept the remaining gap to 200 kB on `/`, or decide on deferring Base UI tooltips/toasts or motion at hydration?
- Is the `feature/` prefix acceptable for the perf branch, or should the branch rules gain a `perf/` prefix?
