# Release 0.2.0 notes (draft)

Status: draft prepared against frontend `develop` b778ade (2026-11-26), pending table updated against `c8e646f` and #64. Nothing here is committed, tagged or pushed. The release waits for the items under "Still pending".

## Still pending (the release waits for these)

| Item | Why it matters | Where it stands |
|---|---|---|
| #61 `fix(i18n): keep the page text and document language in step after a language switch` | The language-switch fix is part of 0.2.0 | Merged (`172cea3`) |
| #50 `feat(pwa): make the app installable with an offline page` (phase 18) | The installable app is a 0.2.0 feature; the kit-charts hydration fix is folded into it | Merged (`e81a159`) |
| Phase 19 (sign-in, current user, feed contract integration) | Stage 3 must not be "pending contract" | Merged as #62 (`c8e646f`) |
| Phase 20 (sign-in end-to-end specs, fidelity review, docs, stage closure) | Entry condition of phase 21 | #64 merged (`40f7f1c`) and #69 merged (`dd6f3c5`); the fidelity counts, the docs and the stage closure (this workspace PR) are still to come; project lead approval of the fidelity review is still needed |
| Owner's real GitHub sign-in recorded, every line yes | Entry condition of phase 21; the release PR into `main` merges only after it (project manager, 2026-11-26) | Sent to the owner on 2026-11-26 at 12:51 (MacBook, frontend `40f7f1c`); waiting for the record |

Until these are done the release is `BLOCKED`; it must not go out on partial evidence. Merge order from the project lead: #61, #50, phase 19, phase 20, then the release.

Open PRs that are not part of the release gate: #49 (balance the end-to-end shards) and #41 (Renovate update of `@inlang/plugin-message-format`). If either merges before the branch is cut, the changelog below gains one line each (a `test` and a `chore` entry).

## What 0.2.0 contains

Since `v0.1.0` there are 35 merged pull requests on `develop`. The web app goes from a status page to the full Depth v2 product shell.

### Design system and foundations
- Depth v2 prototype added as the reference design (#23); policy bundle synced for font and 0BSD licences (#24, #25).
- Design tokens, self-hosted fonts, light/dark theme and motion preferences (#26).
- UI kit route `/kit` with the fidelity checks against the prototype (#27).
- Owned component layer: actions and form controls (#29), data display, status and empty states (#31), dialog, sheet, menu, popover, tooltip and toast (#36), and six chart types (#30).

### Server side
- BFF data layer, Durable Object session store and feature availability (#28).
- Fixes to keep the configured issuer and to make the session store safe under concurrency (#33).
- Contract synced with backend `develop` (#53).

### Screens
- App shell, navigation, system screens and route transitions (#39); command palette and keyboard shortcuts help (#43).
- Landing page and sign-in screens (#44).
- Rankings, repository, compare, feed, digest and search screens (#45).
- Bento dashboard with drag, resize and saved layouts (#46).
- Member and account screens (#55) and the eight admin screens (#56); the admin area refuses signed-in members until roles exist (#58).
- Product routes show the designed unavailable state until their API exists.

### Fixes
- Theme reveal runs for its full duration (#32), the kit page renders at its final height with named toggles on the server (#35), and the button focus ring shows at once (#34).

### Tests and CI
- Visual tolerances kept in one file per area (#37); button and layout animation tests measure on settled or test-clock time (#42, #59).
- End-to-end tests run in sharded jobs on self-hosted runners with draft PR gating and separate runner lanes (#38, #52, #54, #57).

### Merged late in the stage
#61 (language-switch fix), #50 (installable app with offline page), #62 (sign-in and the live feed), #64 (404 for an unknown story, signed-in member checks, and the service worker leaving sign-in and auth routes to the server) and #69 (the account menu button is named with the initials it shows). The release branch was cut at `dd6f3c5`; the release PR is #70. Still to come: the phase 20 docs.

## Known limits
- The language-switch fix (#61) is measured only in Chromium; Firefox and WebKit are not measured.
- Real GitHub sign-in is recorded once by the owner on the local stack; everything else signed-in runs on the backend development sign-in stand-in.
- Most product routes show the unavailable state because their backend features do not exist yet (rankings, digest, search, collections, API keys, admin data). Populated designs are checked only in the kit screens area with labelled fixtures.
- The admin area returns 403 for every account until the backend contract carries roles.
- Pending: the signed-in visual checks (`tests/e2e/signed-in/`, local only, not in CI) do not pass against the backend's development sign-in. They are kept unchanged and tracked in #66:
  - the admin frames need an admin session, which the development sign-in does not offer;
  - the account frames do not compare with the prototype frames (different header sizes on the signed-in screens), so they need a different kind of check (#68);
  - the account-menu button failed the accessibility check that its name contains its visible text (the avatar initials); fixed in this release (#69);
  - the home first-paint check, once its member session is fixed, shows a layout shift on the phone size (2994 px at first paint, 3348 px after load, #67): three feed tiles are missing from the first paint; why is not yet proven; not fixed in 0.2.0.
- The scripts requested during one Lighthouse load of `/` add up to about 374 kB gzip (matched by chunk name; some may be preloads or lazy loads), above the stage's 200 kB first-load limit; the cause is not determined (#72). Lighthouse on `/`: performance 89, accessibility 100, layout shift 0.047.
- Bento layouts are saved on the device only; there is no server storage yet.
- Not in this release: production deploy, DNS and VPS, push notifications, email.
- The kit-charts dark/phone/en comparison was flaky in CI on `develop` b778ade (mismatch 2.727 % against a 1 % limit); the fix is folded into #50. The tolerance is not changed.

## Release PR body (draft)

Title: `chore(release): 0.2.0`

> Release 0.2.0 of `ariadnev-feed-frontend`: merges `release/0.2.0` into `main` with a merge commit, followed by tag `v0.2.0` and a merge-back pull request into `develop`.
>
> The changelog was generated with git-cliff 2.14.2 from the Conventional Commits on `develop`. The release contains the Depth v2 design system, the owned component layer and charts, the BFF data layer and session store, the app shell with every prototype screen (unavailable states and kit-checked populated designs), the bento dashboard, the installable app, and GitHub sign-in with the current user and feed integration. The fidelity review is in `reports/fidelity-review.md`.
>
> Agreement to merge `release/0.2.0` into `main` (CORE-05), pre-granted by the owner on 2026-11-25 and recorded by the project manager in `lead-asus/pm-order-pregranted-until-plans-done.md`, item 1: "CORE-05, frontend: merge release/0.2.0 into main with a merge commit, tag v0.2.0, merge main back into develop. Only after phase 20 is done, CI is green and check-conformance.sh is green."
> Owner selection, verbatim: "FE release 0.2.0 → main (Recommended)"

Notes for the git agent: the agreement lines are copied word for word from the pre-grant file (item 1); its conditions (phase 20 done, CI green, check-conformance.sh green) must all hold before the merge. The body must name the final contents once the pending items have merged (the paragraph above lists them as planned). Merge with a merge commit, never squash. Tag `v0.2.0` on the merge commit and push the tag. Then open `chore(release): merge main back into develop` and merge it with a merge commit. The release PR body from #21 also named the previous failure (#18); this body needs no equivalent.

## Gate checklist for the fresh worktree

Run on a fresh worktree of `develop` after every pending item has merged. "Today" is the CI state of `develop` b778ade as read with `gh`; it is not a local run.

| # | Command | Green on develop today? |
|---|---|---|
| 1 | `pnpm install --frozen-lockfile` | Yes, the CI `verify` job passes it |
| 2 | `pnpm typecheck` (the script is `tsc --noEmit`; CI runs `pnpm tsc --noEmit`) | Yes, `verify` is green |
| 3 | `pnpm biome ci` | Yes, `verify` is green |
| 4 | `pnpm vitest run` | Yes, `verify` is green |
| 5 | `pnpm api:generate && git diff --exit-code src/lib/api/generated` | Yes, the `contract` job is green |
| 6 | `pnpm build` | Yes, `verify` is green |
| 7 | `E2E_PORT=4142 PROTOTYPE_PORT=4143 pnpm playwright test` | No on b778ade: e2e shard 4 failed on the kit-charts comparison (flake, fix in #50). Green on the previous develop run (4c6d788) |
| 8 | Same with `--project=reduced-motion` | Reduced-motion is a project in `playwright.config.ts`, so CI shards run it with the rest; same state as row 7 |
| 9 | `pnpm check:packages` | Yes, the `licences` job is green |
| 10 | `bash .policy/check-docs-parity.sh .` | Likely: the `policy / policy` job is green, but ci.yml does not call this script by name, so run it locally |
| 11 | `lefthook run pre-commit` | Not run in CI; needs a local run on the fresh worktree |
| 12 | `lsof -i :4142 -i :4143 \|\| echo "ports free"` | Local only |
| 13 | After the merges: `git fetch origin && git merge-base --is-ancestor origin/main origin/develop && echo "main is merged back"` | Not applicable yet |
| 14 | `git tag --list v0.2.0` | Empty today (only `v0.1.0` exists) |
| 15 | `gh pr checks <release PR number> -R bavanchun/ariadnev-feed-frontend` | Not applicable yet |

Mapping of the CI jobs to the rows: `verify` covers rows 1 to 4 and 6 (checked in `.github/workflows/ci.yml`), `contract` row 5, `licences` row 9, `policy / policy` row 10, and the five `e2e` shards row 7.

Because the fresh worktree gate is the only proof for rows 7, 8, 11 and 12, they must be run locally; CI history alone does not close them.

## Changelog preview

Generated with `mise x git-cliff@2.14.2 -- git-cliff --tag v0.2.0 --unreleased` on develop b778ade, written to the scratchpad only. Not copied to `CHANGELOG.md`.

Scratchpad copy: `/tmp/claude-1000/-home-vchun-Codes-My-projects-AriadnevFeed-worktrees-frontend-locale-baseline/34646f1a-536b-4e54-b83f-97d5389fad68/scratchpad/changelog-preview.md`

Summary: 30 entries in these groups: Bug fixes 4, Continuous integration 4, Features 14, Maintenance 4, Refactoring 1, Tests 3. No AI mention. Findings are in the report.

Final: the committed changelog on `release/0.2.0` (#70, `a467998`, generated with `git-cliff --unreleased --tag v0.2.0 --prepend CHANGELOG.md`) has 35 entries: Bug fixes 7, Continuous integration 4, Features 16, Maintenance 4, Refactoring 1, Tests 3. The 0.1.0 section is unchanged.
