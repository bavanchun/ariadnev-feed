# Fidelity review

Status: the full-suite result, the per-target numbers and one Lighthouse pass are filled. First-load size per route could not be attributed from the build output (section 6).

The per-target numbers were measured on develop `dd6f3c5`, whose product code is identical to the release head `4db262d` (the release branch adds only the changelog and docs commits). Checked with `git diff --stat dd6f3c5 4db262d`: only `CHANGELOG.md`, `README.md`, `AGENTS.md` and the two Vietnamese copies under `docs/vi/_root/` differ.

## 1. Runs

| Suite | Where and how | Result |
|---|---|---|
| Full default suite (the `chromium` and `reduced-motion` projects) | CI run [45781510715](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/45781510715), pull request run for `chore(release): 0.2.0` on `4db262d` | success; all 5 shards green, 956 passed, none failed (177 + 186 + 205 + 190 + 198 over shards 5, 2, 3, 4, 1) |
| Per-target set | local, on `dd6f3c5`, `chromium` project, `tests/e2e/visual`: one test per screen and theme, desktop and Vietnamese preferred (202 tests) | 187 passed in the first pass; 15 hit the 30 s test timeout while the load guard had the container paused; all 15 passed when rerun by themselves on a quiet host (1 worker). No repeat failure |
| Journeys and sign-in flow | local only, on the signed-in checks branch at `f2aa267`, against the backend development stand-in, each test 3 times | 21 of 21 passed (feed to story with load more, unknown story 404, sign-in journey, `auth-flow`) |
| Signed-in visual and the admin-refuses-member spec | local only, same branch and stand-in, run once, before the account menu naming change (`dd6f3c5`); not rerun after it | 20 passed, 88 failed. `admin-refuses-member` 9 of 9, sign-in setup 1, `home.visual` 2, `admin.visual` 8 of 40, `account.visual` 0 of 50, `home-stable-first-paint` 0 of 6 |

Why the signed-in files failed, from a read-only look at that run:

- `admin.visual` (32 failures) needs an admin session (`E2E_ADMIN_STATE`); the stand-in signs in a member only, so the page is the 403 screen.
- `account.visual` frame comparisons (40) stop with `Expected options.clip.height to be greater than 0` on `.page-header`, also on populated routes. #68 records the cause: the spec hid the header's only children with `display: none`, so the region measured 0 px and failed `clip.height > 0`; behind that, the frames differ in header size from the prototype (#68).
- `account.visual` accessibility checks (10) report `label-content-name-mismatch` on one generated-id control on all ten account routes.
- `home-stable-first-paint` (6) reads `E2E_MEMBER_STATE` or `E2E_ADMIN_STATE` for its own context and gets neither with the default `.auth/member.json`, so it sees the signed-out page. This is a gap in the spec, not a product defect.

How the local per-target run went:

- One container (`--cpus=3 --memory=5g --shm-size=64m`) with a load guard that pauses above a 1-minute load of 12 and resumes under 10. A test frozen by a pause can exceed its 30 s timeout; that is the cause of all 15 first-pass failures (each reports only the timeout).
- An earlier full run of the visual folder was dropped. In it, one `docker pause` timed out and froze the container while Docker still reported it as running. The 4 tests that had failed by then were rerun by themselves and all passed; one of them needed a second solo attempt because the guard paused the first.
- The guard's pause was dry-tested before each run. Before the per-target run: `dry test 16:37:22: PAUSED at load 5.16 (limit 0) ... state=paused`. Before the solo reruns: `dry test 17:13:58: PAUSED at load 2.28 (limit 0) ... state=paused`.
- The guard now stops the container if it sees that stuck state. This stop branch has not been tested, because the state cannot be produced on demand; the lead accepted that.

The CI run keeps its own report only for a failed shard. The local images and JSON reports are in the session's scratch folder, which is temporary.

## 2. Per-target results

Every comparison is a named target with a ceiling in `tests/e2e/visual/tolerances/<area>.ts` (97 targets; 96 were measured). Values read **dark / light**.

- **Ratio** is the share of mismatched pixels among the pixels really compared. It was computed after the run from each test's attached images, with the repo's own `mismatch-ratio.ts` helper and the same 32 px cell rule as the comparison, because the test prints neither number when it passes.
- **Pass** means the comparison test passed: ratio within the ceiling, no cell over 25% mismatched, and no box or style difference on any element pair the spec declares for it. The report does not say how many pairs each comparison declares.
- **Note** gives the viewport and language measured. Other viewports and languages are covered by the CI run in section 1, which gives pass or fail only. Where several screens share one target, the worst value is shown. Only the two targets with the highest ratios had a diff image looked at.

| Area | Target | Ceiling | Ratio | Cells and geometry | Note |
|---|---|---|---|---|---|
| account | `saved-screen` | 0.005 | 0.004% / 0.005% | pass; 0 failing cells, worst cell 4.3% / 4.7% | desktop vi |
| account | `collections-screen` | 0.005 | 0.147% / 0.150% | pass; 0 failing cells, worst cell 5.4% / 5.5% | desktop vi |
| account | `collection-screen` | 0.005 | 0.094% / 0.090% | pass; 0 failing cells, worst cell 7.0% / 7.4% | desktop vi |
| account | `import-stars-screen` | 0.005 | 0.003% / 0.003% | pass; 0 failing cells, worst cell 0.9% / 0.9% | desktop vi |
| account | `account-screen` | 0.005 | 0.027% / 0.015% | pass; 0 failing cells, worst cell 9.3% / 9.4% | desktop vi |
| account | `account-preferences-screen` | 0.005 | 0.024% / 0.025% | pass; 0 failing cells, worst cell 11.4% / 12.7% | desktop vi |
| account | `account-api-keys-screen` | 0.005 | 0.017% / 0.017% | pass; 0 failing cells, worst cell 1.2% / 1.2% | desktop vi |
| account | `account-ai-screen` | 0.005 | 0.002% / 0.002% | pass; 0 failing cells, worst cell 1.2% / 1.2% | desktop vi |
| account | `account-privacy-screen` | 0.005 | 0.174% / 0.151% | pass; 0 failing cells, worst cell 13.8% / 13.3% | desktop vi; includes a solo rerun result |
| account | `notifications-screen` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| account | `account-route-frame` | 0.005 | not measured | not measured | compared only by the signed-in account spec, see section 1 |
| actions | `kit-actions-buttons` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| actions | `kit-actions-chips` | 0.005 | 0.043% / 0.043% | pass; 0 failing cells, worst cell 7.0% / 7.0% | desktop vi |
| actions | `kit-inputs-fields` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| actions | `kit-inputs-selection` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| actions | `kit-inputs-segments` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| admin | `admin-screen` | 0.005 | 0.004% / 0.004% | pass; 0 failing cells, worst cell 1.1% / 1.1% | desktop vi |
| admin | `admin-sources-screen` | 0.005 | 0.273% / 0.262% | pass; 0 failing cells, worst cell 16.1% / 15.8% | desktop vi; mismatch sits in text: the row action button labels and the never-fetched cells look doubled, as from a small offset (dark diff viewed) |
| admin | `admin-moderation-screen` | 0.005 | 0.011% / 0.011% | pass; 0 failing cells, worst cell 4.5% / 4.5% | desktop vi |
| admin | `admin-users-screen` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| admin | `admin-digests-screen` | 0.005 | 0.127% / 0.126% | pass; 0 failing cells, worst cell 20.7% / 20.7% | desktop vi; includes a solo rerun result |
| admin | `admin-ingestion-screen` | 0.005 | 0.385% / 0.375% | pass; 0 failing cells, worst cell 19.1% / 19.1% | desktop vi; mismatch sits in text: the row action button labels and a few muted lines look doubled, as from a small offset (dark diff viewed) |
| admin | `admin-api-screen` | 0.005 | 0.113% / 0.106% | pass; 0 failing cells, worst cell 12.9% / 12.9% | desktop vi |
| admin | `admin-audit-screen` | 0.005 | 0.104% / 0.117% | pass; 0 failing cells, worst cell 6.8% / 6.7% | desktop vi |
| admin | `admin-source-dialog` | 0.005 | 0.180% / 0.197% | pass; 0 failing cells, worst cell 7.9% / 9.4% | desktop vi |
| admin | `admin-user-sheet` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; includes a solo rerun result |
| admin | `admin-moderation-sheet` | 0.005 | 0.171% / 0.174% | pass; 0 failing cells, worst cell 10.7% / 10.9% | phone vi |
| charts | `kit-charts` | 0.01 | 0.001% / 0.001% | pass; 0 failing cells, worst cell 0.9% / 1.0% | desktop vi |
| core | `core-headers` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; worst of 3 comparisons per theme; includes a solo rerun result |
| core | `core-feed` | 0.005 | 0.070% / 0.055% | pass; 0 failing cells, worst cell 15.2% / 12.2% | desktop vi |
| core | `core-search` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| core | `core-digest` | 0.005 | 0.011% / 0.003% | pass; 0 failing cells, worst cell 7.5% / 3.1% | desktop vi; includes a solo rerun result |
| core | `core-digest-day` | 0.005 | 0.010% / 0.003% | pass; 0 failing cells, worst cell 7.5% / 3.1% | desktop vi |
| core | `core-repo` | 0.005 | 0.101% / 0.088% | pass; 0 failing cells, worst cell 21.9% / 21.9% | desktop vi; includes a solo rerun result |
| core | `core-compare` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; includes a solo rerun result |
| core | `core-rankings` | 0.005 | 0.080% / 0.074% | pass; 0 failing cells, worst cell 18.4% / 18.4% | desktop vi |
| core | `core-feed-item` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-badges` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-cards` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-table` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-list` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-data` | 0.005 | 0.011% / 0.011% | pass; 0 failing cells, worst cell 5.9% / 5.9% | desktop vi |
| display | `kit-display-nav` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-states` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| display | `kit-display-progress` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-themes` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-colour` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-type` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-space` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-motion` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| foundation | `kit-icons` | 0.015 | 0.128% / 0.135% | pass; 0 failing cells, worst cell 7.1% / 7.3% | desktop vi |
| home | `home-bento-view` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; includes a solo rerun result |
| home | `home-bento-edit` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; includes a solo rerun result |
| home | `home-screen-view` | 0.005 | 0.096% / 0.091% | pass; 0 failing cells, worst cell 3.2% / 3.2% | desktop vi |
| home | `home-screen-edit` | 0.005 | 0.006% / 0.006% | pass; 0 failing cells, worst cell 3.2% / 3.2% | desktop vi |
| home | `home-screen-preset-full` | 0.005 | 0.096% / - | pass; 0 failing cells, worst cell 3.2% / - | desktop vi; dark only: the spec has no light test |
| home | `home-screen-preset-balanced` | 0.005 | 0.082% / - | pass; 0 failing cells, worst cell 3.0% / - | desktop vi; dark only: the spec has no light test; includes a solo rerun result |
| home | `home-screen-preset-repos-first` | 0.005 | 0.102% / - | pass; 0 failing cells, worst cell 3.2% / - | desktop vi; dark only: the spec has no light test |
| home | `home-screen-preset-news-first` | 0.005 | 0.039% / - | pass; 0 failing cells, worst cell 2.4% / - | desktop vi; dark only: the spec has no light test |
| home | `home-screen-preset-minimal` | 0.005 | 0.072% / - | pass; 0 failing cells, worst cell 2.9% / - | desktop vi; dark only: the spec has no light test |
| home | `home-screen-preset-vietnamese` | 0.005 | 0.088% / - | pass; 0 failing cells, worst cell 6.1% / - | desktop vi; dark only: the spec has no light test; includes a solo rerun result |
| landing-auth | `landing-header` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `landing-hero` | 0.005 | 0.067% / 0.020% | pass; 0 failing cells, worst cell 5.9% / 2.7% | desktop vi |
| landing-auth | `landing-how` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `landing-feed-text` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `landing-home-text` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `landing-agents-text` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `landing-privacy` | 0.005 | 0.002% / 0.002% | pass; 0 failing cells, worst cell 0.6% / 0.6% | desktop vi |
| landing-auth | `landing-close` | 0.005 | 0.017% / 0.017% | pass; 0 failing cells, worst cell 3.1% / 3.1% | desktop vi |
| landing-auth | `landing-footer` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `auth-heading` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi; worst of 5 comparisons per theme |
| landing-auth | `landing-screen` | 0.005 | 0.029% / 0.037% | pass; 0 failing cells, worst cell 23.6% / 23.5% | desktop vi; includes a solo rerun result |
| landing-auth | `sign-in-screen` | 0.005 | 0.092% / 0.086% | pass; 0 failing cells, worst cell 12.7% / 12.0% | desktop vi; includes a solo rerun result |
| landing-auth | `sign-up-screen` | 0.005 | 0.018% / 0.016% | pass; 0 failing cells, worst cell 11.9% / 9.9% | desktop vi |
| landing-auth | `check-email-screen` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `forgot-password-screen` | 0.005 | 0.036% / 0.031% | pass; 0 failing cells, worst cell 13.1% / 10.4% | desktop vi |
| landing-auth | `reset-password-screen` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| landing-auth | `onboarding-screen` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| overlays | `kit-overlays-menu` | 0.005 | 0.014% / 0.011% | pass; 0 failing cells, worst cell 5.5% / 4.0% | desktop vi |
| overlays | `kit-overlays-popover` | 0.005 | 0.031% / 0.028% | pass; 0 failing cells, worst cell 6.9% / 6.0% | desktop vi |
| overlays | `kit-overlays-tooltip` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| overlays | `kit-overlays-dialog` | 0.005 | 0.017% / 0.017% | pass; 0 failing cells, worst cell 7.7% / 7.6% | desktop vi |
| overlays | `kit-overlays-confirm` | 0.005 | 0.118% / 0.116% | pass; 0 failing cells, worst cell 17.1% / 17.3% | desktop vi |
| overlays | `kit-overlays-sheet` | 0.005 | 0.014% / 0.014% | pass; 0 failing cells, worst cell 3.5% / 3.5% | desktop vi; includes a solo rerun result |
| overlays | `kit-overlays-toasts` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| overlays | `kit-overlays-toast-error` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| overlays | `kit-overlays-banners` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| palette | `palette-empty` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| pwa | `pwa-offline` | 0.005 | 0.000% / 0.045% | pass; 0 failing cells, worst cell 0.0% / 13.9% | desktop vi |
| shell | `shell-topbar` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| shell | `shell-sidebar` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| shell | `shell-rail` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | tablet vi, desktop vi; worst of 2 comparisons per theme |
| shell | `shell-tabbar` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | phone vi |
| shell | `shell-page-header` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| shell | `shell-not-found` | 0.005 | 0.070% / 0.068% | pass; 0 failing cells, worst cell 11.8% / 11.5% | desktop vi |
| shell | `shell-forbidden` | 0.005 | 0.000% / 0.000% | pass; 0 failing cells, worst cell 0.0% / 0.0% | desktop vi |
| shell | `shell-error` | 0.005 | 0.088% / 0.000% | pass; 0 failing cells, worst cell 23.1% / 0.0% | desktop vi |

No measured comparison has a failing cell. The highest ratios are `admin-ingestion-screen` (0.385% of a 0.5% ceiling) and `admin-sources-screen` (0.273%). The cells nearest the 25% limit are in `landing-screen` (23.6%), `shell-error` (23.1%) and `core-repo` (21.9%); they pass with little room.

The one target not measured is `account-route-frame`, because it is compared only by `tests/e2e/signed-in/account.visual.spec.ts`, which needs a signed-in session and does not pass against the development sign-in (header clip of height 0, #68); it is a known limit of 0.2.0, listed under "Known limits" in the release notes draft and in the body of #70.

Ceilings: every target is 0.005 except `kit-icons` (0.015, "Lucide geometry differs from the prototype's hand-drawn paths", the only place icon glyphs are compared) and `kit-charts` (0.01, "anti-aliased SVG strokes"). Both are existing decisions, not changed here.

## 3. Masks and hidden regions, with reasons

Icon boxes are masked on both sides by default in every comparison; only the icon grid turns that off. The other masks (reason strings are the ones in the code):

| Where | Reason |
|---|---|
| `tests/e2e/visual/core-screens.visual.spec.ts` | the live indicator renders only for a real stream, and the kit has none |
| `tests/e2e/visual/core-screens.visual.spec.ts` | the key hints name the keys the product binds: it has no save key, and binds O for the original |
| `tests/e2e/visual/core-screens.visual.spec.ts` | the prototype's own note that its editions are built from sample data |
| `tests/e2e/visual/core.visual.spec.ts` | the live indicator renders only for a real stream, and the product has none here |
| `tests/e2e/visual/home.visual.spec.ts` | the engine section shows frames only; bodies are compared in the home kit entry |
| `tests/e2e/visual/kit-display.visual.spec.ts` | the prototype counts the first figure up from zero when the page opens, so it is mid-count in its screenshot |
| `tests/e2e/visual/kit-display.visual.spec.ts` | the prototype shows numbered pages here; the product replaces them with cursor pagination, shown in its own section |
| `tests/e2e/visual/kit-display.visual.spec.ts` | the spinner and the meters belong to the button and chart sections, which draw them |
| `tests/e2e/visual/kit-foundation.visual.spec.ts` | each side documents its own helper names under the colour rules |
| `tests/e2e/visual/kit-foundation.visual.spec.ts` | the sentence names each side's own icon helper, so the words differ |
| `tests/e2e/visual/kit-overlays-floating.visual.spec.ts` | the popover's switch row belongs to the form controls, which are built apart from the layers; the panel, title and text are compared |
| `tests/e2e/visual/landing-auth-screens.visual.spec.ts` | The prototype's shortcuts block and its footer note belong to the prototype, not to the design. |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | The worked example is sample data and the public page shows none: the product draws an illustration there. The example is compared through the kit's landing screen. |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | The grid holds an illustration with placeholder bars where the prototype shows tile figures. On a phone its tiles take their height from their content, which differs, so it is removed from both pages. |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | The caption says the preview is an illustration; the prototype's says it is sample data. |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | The prototype adds a line saying every figure is sample data; the product has none. |
| `tests/e2e/visual/pwa.visual.spec.ts` | The offline page says something else than the error screen, and the error screen adds a copy button, a support code and a details block the offline page does not have. |
| `tests/e2e/visual/palette.visual.spec.ts` | page address under each page label |
| `tests/e2e/visual/shell.visual.spec.ts` | the prototype's own sample-data note and admin shortcut, which the product does not have |
| `tests/e2e/signed-in/account.visual.spec.ts` | the title and lead carry the signed-in person's data, and the actions stay disabled until the API behind them exists |
| `tests/e2e/signed-in/home.visual.spec.ts` | the signed-in person, the date and the freshness note differ from the prototype's sample member |

Clips: a comparison is clipped to its named region or rectangle; `viewportOnly` is used for fixed and sticky shell parts. The region of each entry is set by the `region` option in its spec.

## 4. Icons redrawn as owned SVGs

Checked at frontend `dd6f3c5`; the files in `src/components/icon/` have not changed since `b778ade`.

- `src/components/icon/owned/redrawn-icons.tsx` holds 40 redrawn glyphs where a Lucide icon of the same name reads as a different drawing in the design: pause, play, newspaper, resize, cpu, key, sparkles, flag, moon, keyboard, server, home, chart, pin, lock, search, tag, at-sign, copy, smartphone, folder, grid, code, bell, sliders, bookmark, share, trash, star, filter, book-open, refresh, database, git-branch, mail, zap, list, terminal, package and git-fork.
- `src/components/icon/brand-marks.tsx` holds three marks: the GitHub mark (Octicons geometry), the Google "G" from the design and a filled dot.
- Outside the icon set, `src/components/bento/bento-glyphs.tsx` draws the move, remove and resize marks of a tile's edit controls on the prototype's geometry, and `src/components/ui/display/brand-mark.tsx` draws the product mark. Charts and illustrations are not counted as icons.

## 5. Routes that still show the unavailable state, and what brings them

Checked at frontend `dd6f3c5`. For the features in `src/lib/api/features.ts`, `FeatureScreen` shows the designed state unless two things hold: the root resource advertises the relation (the API is configured and answers), and the build has a source in `src/features/*/sources/` for the feature. The only source is the feed's, so for every other row a published relation alone does not turn the screen on; the frontend also needs a source. The contract in the build (backend commit `56f385c`) publishes only `feedItems`, `me` and `openidConfiguration` besides `self`.

The last column is the stage in [the roadmap](../../../docs/roadmap/roadmap.md) whose scope or exit condition names the capability. The roadmap does not name relations, so the match is by capability.

| Feature (relation) | Where it shows | Which backend stage |
|---|---|---|
| feed (`feedItems`, published) | `/feed`, `/feed/:id`, the landing feed preview and the `/home` latest-news tile are on when the API answers; without it the two routes and the tile show the state, and the landing preview shows its illustration | Stage 1A (first feed item in the API); Stage 4 adds the other sources |
| feed, data not there yet | the `/home` releases and Vietnamese-sources tiles show the state even when the feed is on | Stage 4 (GitHub Releases, Vietnamese RSS) |
| signIn (`openidConfiguration`, published) | `/sign-in` and `/sign-up`: the GitHub button is disabled with a reason unless sign-in is configured and discovery answers | Stage 1A (GitHub sign-in) |
| me (`me`, published) | `/account/privacy` always shows the state: it has no populated view and no source | `me`: Stage 1A. Privacy controls: Stage 6 names consent, withdrawal and deletion; data export, which the screen's text also promises, is not scheduled in the roadmap |
| rankings (`rankings`, expected) | `/rankings`; the `/home` pulse, top-repos, rising and languages tiles. The landing ranking and home previews and the sign-in side board show illustrations instead | Stage 2 |
| repositories (`repositories`, expected) | `/repos/:owner/:name`, `/compare` | Repository pages: Stage 2. Comparison: not scheduled in the roadmap |
| digests (`digests`, expected) | `/digest`, `/digest/:date`, the `/home` digest tile. The landing digest preview shows an illustration and the sign-in digest line is left out | Stage 8 |
| search (`search`, expected) | `/search` | Stage 6 |
| savedItems (expected) | `/saved`, `/import-stars` (no populated view yet), the `/home` saved tile | Stage 5 (save repositories, import GitHub stars) |
| collections (expected) | `/collections`, `/collections/:collectionId` | Stage 5 |
| notifications (expected) | `/notifications` | not scheduled in the roadmap |
| apiKeys (expected) | `/account/api-keys` | Stage 5 |
| aiKeys (expected) | `/account/ai` | Stage 6 |
| admin (`adminUsers`, expected) and roles | the eight `/admin` screens; the guard answers 403 first to anyone without the `admin` role, and the contract's `/v1/me` has no `roles` field | Stage 5 (role-based access in the admin area) |
| liveUpdates (expected) | the `/home` live rank changes tile | Stage 2 (SSE delivers ranking changes) |
| homeLayout (expected) | no screen reads it; the home layout is saved on the device | saving the layout through the API: not scheduled in the roadmap (the Stage 3 exit names saved layouts, not where they are saved) |

Not driven by `features.ts`: `/check-email`, `/forgot-password`, `/reset-password` and `/onboarding` always show a fixed unavailable card, and the Google and email sign-in options are always shown as unavailable. These are not scheduled in the roadmap.

Renovate (checked 2026-11-26): the app is active on the frontend; the workspace preset `renovate/default.json` is on `develop`, the Dependency Dashboard issue #40 is open, no `renovate/configure` pull request is listed, and [#41](https://github.com/bavanchun/ariadnev-feed-frontend/pull/41), an open **draft** into `develop` from `chore/renovate-inlang-plugin-message-format-4-x`, is the only Renovate pull request.

## 6. First-load size and Lighthouse

The figures below are measurements with their method and its limits. Cause not investigated; no fix was tried.

Both were measured on `dd6f3c5` in the CI runner image, one container (`--cpus=3 --memory=5g --shm-size=64m`) with the load guard on. Dry test before the build: `dry test 17:33:29: PAUSED at load 0.61 (limit 0) ... state=paused`.

### Sizes from the build output

One `pnpm build`. All sizes are the gzip figures the command printed on its own standard output; the files it wrote were not read.

- Client JavaScript in total, without the service worker: **321 chunks, 769.31 kB gzip** (2,178.84 kB before compression). This is every route together, not a first load. The service worker `sw.js` is 18.44 kB gzip.
- **Limit:** the output does not say which chunks import which, which chunk is the entry, or which chunks a route needs. So first-load size of `/`, `/feed` and `/home` **cannot be attributed from it**. The table lists chunks whose names match. It is not a first-load size, and shared chunks with other names are missing.

| What the name suggests | Chunks (gzip kB) |
|---|---|
| entry (assumed from the name `index`; the output does not mark it) | `index-C89HP1X-.js` 98.65 |
| `/` | `landing-page` 6.95, `landing-previews` 5.06, `landing-sample` 2.31, `landing_sample` 0.91, `landing.screen` 0.84, `landing_proto_title` 0.14 |
| `/feed` | `feed-screen` 3.83, `feed-items` 2.09, `feed-9YdSOWa9` 0.72, `feed-unavailable` 0.70, `feed.screen` 0.69, `feed-Chn3aL1A` 0.15 |
| `/home` | `home-board` 30.74, `home-sample` 4.32, `home.screen` 0.86, `home-screen` 0.78, `home-CA5F2Ass` 0.21 |

### What Lighthouse saw `/` request

This is a second method, not the build output method. During the one Lighthouse load of `/` (no backend configured), the browser requested **125 scripts**. The list comes from the Lighthouse report and was matched to the build output by chunk name; all 125 matched, and their printed gzip sizes add up to **373.66 kB**. **Limit:** the list may include scripts that were preloaded or loaded lazily during that load, so it does not show which are needed before first paint. `/feed` and `/home` were not loaded, so there is no such figure for them. Cause not investigated.

**The 5 largest of those scripts.** Gzip sizes are from the build output (together 188.87 kB). Timings are the ones recorded in the report. Unused bytes are from its `unused-javascript` audit; they are uncompressed bytes and describe this one load only.

| Chunk | gzip kB | How it was requested | Deciding report fields | Unused bytes of total |
|---|---|---|---|---|
| `index-C89HP1X-.js` | 98.65 | link preload, asked for before any script file had arrived | `isLinkPreload` true; `rendererStartTime` 48 ms; `priority` Low | 125,837 of 315,741 (39.9%) |
| `reason-parts-jJZ_Cd1P.js` | 25.09 | link preload, same | `isLinkPreload` true; `rendererStartTime` 48 ms; `priority` Low | not listed by the audit |
| `schemas-DUw12Qyy.js` | 22.65 | link preload, same | `isLinkPreload` true; `rendererStartTime` 56 ms; `priority` Low | 64,193 of 78,571 (81.7%) |
| `features-EkaXLLK-.js` | 21.42 | not a link preload, asked for later; **whether it is a static or a dynamic (lazy) import cannot be told** | no `isLinkPreload`; `rendererStartTime` 1,211 ms; `priority` High | 55,231 of 66,104 (83.6%) |
| `matchContext-Ca_-sXys.js` | 21.06 | link preload, as the first three | `isLinkPreload` true; `rendererStartTime` 49 ms; `priority` Low | 30,507 of 59,459 (51.3%) |

How the third column was decided, and its limits:

- All 125 requests have `resourceType` Script, so that field does not tell them apart. The report has no initiator field.
- `isLinkPreload` does not say whether the link was `modulepreload` or another preload, or whether it came from a tag or a response header.
- The 121 requests with `isLinkPreload` all started before the first script file had finished (219 ms; the document finished at 34 ms), so no script file caused them. The other 4 started at about 1,211 ms.
- None of the five can be shown to be a lazy load.

### Lighthouse on `/`

One pass of Lighthouse 13.6.0 (performance and accessibility only) with the image's Chrome for Testing 159, against `vite preview` with no backend configured, default mobile profile with simulated throttling (150 ms round trip, 1,638.4 kbit/s, CPU slowed 4 times). No run warning or runtime error.

| Measure | Result |
|---|---|
| Performance score | 89 |
| Accessibility score | 100 (no failing audit) |
| Cumulative Layout Shift | 0.047 |
| First and Largest Contentful Paint | 2.2 s |
| Total Blocking Time | 320 ms |
| Speed Index | 2.2 s |

**Limits:** a single pass, against a local preview server whose responses were not compressed (1,123.50 kB of scripts transferred, 1,079.55 kB decoded); the deployed site was not measured. The cause of the 0.047 layout shift was not investigated.

### Phone first-paint shift on the signed-in home page (#67)

Measured on 2026-11-26, as recorded on #67: on the phone size the page is 2994 px high at first paint and 3348 px after load. The difference is three feed tiles: latest news (188 px), releases (83 px) and Vietnamese (83 px).

Inference, not proven: the data of these tiles is not preloaded. That streamed content is not being swapped in was not ruled out, and the prefetch change was not tried. The cause stays open.

## 7. Open points

- The 125 scripts requested during one Lighthouse load of `/` add up to 373.66 kB (gzip, matched by name). Cause not determined; the five largest chunks are listed in section 6. First-load size per route cannot be attributed from the build output, and `/feed` and `/home` have no figure (section 6). Tracked in frontend #72, a known limit of 0.2.0.
- The cause of the 0.047 layout shift that Lighthouse measured on `/` was not investigated (section 6).
- `account-route-frame` is the one target with no measured value, a known limit of 0.2.0 (#68, section 2). The signed-in visual files that failed need a fix or the missing session before they say anything (section 1).
- The phone first-paint shift on the signed-in home page is open, and its cause is not proven (#67, section 6).
- The accessibility finding on the account routes has not been checked since the account menu naming change in `dd6f3c5`.
- The owner's real GitHub sign-in is still to be done; see `owner-sign-in-checklist.md`.
