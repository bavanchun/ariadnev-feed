# Fidelity review (draft structure, no browser run yet)

Status: skeleton. Everything marked "pending run" is filled after the full suites run in a gap on the lead's go. Nothing here was measured; the lists below are read from the code at develop b778ade.

## 1. Runs to perform (all pending)

| Suite | Command (ports of the run's slot) | Result |
|---|---|---|
| Default suite | `pnpm playwright test` | pending run |
| Reduced motion | `pnpm playwright test --project=reduced-motion` | pending run |
| Journeys and sign-in flow | needs the backend with the development sign-in; waits for the sign-in change and the stand-in | pending (stand-in stopped; owner steps in report-p52-a02.md) |
| Signed-in visual and the admin-refuses-member spec | `--project=signed-in-visual` with a member storage state | pending (needs a member session) |

All prototype, product and diff images land in one HTML Playwright report (`playwright-report/`, from the html reporter) and in `test-results/fidelity/`.

## 2. Per-target results

Every comparison is a named target with a ceiling in `tests/e2e/visual/tolerances/<area>.ts` (96 targets). The "ratio" column is the measured share of mismatched pixels, "cells" the worst bad cell, "geometry" the pair checks, all filled from the run. One-line notes are written from the diff images.

| Area | Target | Ceiling | Ratio | Cells and geometry | Note |
|---|---|---|---|---|---|
| account | `saved-screen` | 0.005 | pending run | pending run | pending run |
| account | `collections-screen` | 0.005 | pending run | pending run | pending run |
| account | `collection-screen` | 0.005 | pending run | pending run | pending run |
| account | `import-stars-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-preferences-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-api-keys-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-ai-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-privacy-screen` | 0.005 | pending run | pending run | pending run |
| account | `notifications-screen` | 0.005 | pending run | pending run | pending run |
| account | `account-route-frame` | 0.005 | pending run | pending run | pending run |
| actions | `kit-actions-buttons` | 0.005 | pending run | pending run | pending run |
| actions | `kit-actions-chips` | 0.005 | pending run | pending run | pending run |
| actions | `kit-inputs-fields` | 0.005 | pending run | pending run | pending run |
| actions | `kit-inputs-selection` | 0.005 | pending run | pending run | pending run |
| actions | `kit-inputs-segments` | 0.005 | pending run | pending run | pending run |
| admin | `admin-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-sources-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-moderation-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-users-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-digests-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-ingestion-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-api-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-audit-screen` | 0.005 | pending run | pending run | pending run |
| admin | `admin-source-dialog` | 0.005 | pending run | pending run | pending run |
| admin | `admin-user-sheet` | 0.005 | pending run | pending run | pending run |
| admin | `admin-moderation-sheet` | 0.005 | pending run | pending run | pending run |
| charts | `kit-charts` | 0.01 | pending run | pending run | pending run |
| core | `core-headers` | 0.005 | pending run | pending run | pending run |
| core | `core-feed` | 0.005 | pending run | pending run | pending run |
| core | `core-search` | 0.005 | pending run | pending run | pending run |
| core | `core-digest` | 0.005 | pending run | pending run | pending run |
| core | `core-digest-day` | 0.005 | pending run | pending run | pending run |
| core | `core-repo` | 0.005 | pending run | pending run | pending run |
| core | `core-compare` | 0.005 | pending run | pending run | pending run |
| core | `core-rankings` | 0.005 | pending run | pending run | pending run |
| core | `core-feed-item` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-badges` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-cards` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-table` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-list` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-data` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-nav` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-states` | 0.005 | pending run | pending run | pending run |
| display | `kit-display-progress` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-themes` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-colour` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-type` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-space` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-motion` | 0.005 | pending run | pending run | pending run |
| foundation | `kit-icons` | 0.015 | pending run | pending run | pending run |
| home | `home-bento-view` | 0.005 | pending run | pending run | pending run |
| home | `home-bento-edit` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-view` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-edit` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-full` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-balanced` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-repos-first` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-news-first` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-minimal` | 0.005 | pending run | pending run | pending run |
| home | `home-screen-preset-vietnamese` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-header` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-hero` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-how` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-feed-text` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-home-text` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-agents-text` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-privacy` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-close` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-footer` | 0.005 | pending run | pending run | pending run |
| landing-auth | `auth-heading` | 0.005 | pending run | pending run | pending run |
| landing-auth | `landing-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `sign-in-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `sign-up-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `check-email-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `forgot-password-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `reset-password-screen` | 0.005 | pending run | pending run | pending run |
| landing-auth | `onboarding-screen` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-menu` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-popover` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-tooltip` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-dialog` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-confirm` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-sheet` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-toasts` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-toast-error` | 0.005 | pending run | pending run | pending run |
| overlays | `kit-overlays-banners` | 0.005 | pending run | pending run | pending run |
| palette | `palette-empty` | 0.005 | pending run | pending run | pending run |
| shell | `shell-topbar` | 0.005 | pending run | pending run | pending run |
| shell | `shell-sidebar` | 0.005 | pending run | pending run | pending run |
| shell | `shell-rail` | 0.005 | pending run | pending run | pending run |
| shell | `shell-tabbar` | 0.005 | pending run | pending run | pending run |
| shell | `shell-page-header` | 0.005 | pending run | pending run | pending run |
| shell | `shell-not-found` | 0.005 | pending run | pending run | pending run |
| shell | `shell-forbidden` | 0.005 | pending run | pending run | pending run |
| shell | `shell-error` | 0.005 | pending run | pending run | pending run |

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
| `tests/e2e/visual/landing-auth-screens.visual.spec.ts` | the prototype's shortcuts block and its footer note belong to the prototype, not to the design |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | the worked example is sample data and the public page shows none; the product draws an illustration there |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | the grid holds an illustration with placeholder bars where the prototype shows tile figures |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | the caption says the preview is an illustration; the prototype's says it is sample data |
| `tests/e2e/visual/landing-auth.visual.spec.ts` | the prototype adds a line saying every figure is sample data; the product has none |
| `tests/e2e/visual/palette.visual.spec.ts` | page address under each page label |
| `tests/e2e/visual/shell.visual.spec.ts` | the prototype's own sample-data note and admin shortcut, which the product does not have |
| `tests/e2e/signed-in/account.visual.spec.ts` | the title and lead carry the signed-in person's data, and the actions stay disabled until the API behind them exists |
| `tests/e2e/signed-in/home.visual.spec.ts` | the signed-in person, the date and the freshness note differ from the prototype's sample member |

Clips: a comparison is clipped to its named region or rectangle; `viewportOnly` is used for fixed and sticky shell parts. The exact clip rectangles per entry are listed in the specs' `region` options and are copied here after the run.

## 4. Icons redrawn as owned SVGs

- `src/components/icon/owned/redrawn-icons.tsx` holds 40 redrawn glyphs where a Lucide icon of the same name reads as a different drawing in the design (pause, play, newspaper, resize, cpu, key, sparkles, flag, moon, keyboard, server, home, chart, pin, lock, search, tag, at-sign, copy, smartphone, folder, grid, code, bell, sliders, bookmark, share, trash, star, filter, book-open, refresh, database, git-branch, mail, zap, list, terminal and two more; the file is the list of record).
- `src/components/icon/brand-marks.tsx` holds the GitHub mark (Octicons geometry) and the Google "G" from the design.

## 5. Routes that still show the unavailable state, and what brings them

The state comes from `useFeature` and the relations in `src/lib/api/features.ts`. A route shows it when the root resource lacks the relation.

| Feature (relation) | Routes using it | Brought by |
|---|---|---|
| feed (`feedItems`, published) | `/feed`, `/feed/:id`, landing and home previews | the feed contract work, sync of the contract (live once the backend runs) |
| signIn (`openidConfiguration`, published) | `/sign-in` provider buttons | the sign-in change |
| me (`me`, published) | account screens, session summary | the sign-in change |
| rankings (`rankings`, name expected) | `/rankings` | a later backend stage that publishes the relation |
| repositories (`repositories`, expected) | `/repos/:owner/:name`, `/compare` | later backend stage |
| digests (`digests`, expected) | `/digest`, `/digest/:date` | later backend stage |
| search (`search`, expected) | `/search` | later backend stage |
| collections, savedItems, notifications (expected) | `/collections*`, `/saved`, `/notifications`, `/import-stars` | later backend stage |
| apiKeys, aiKeys (expected) | `/account/api-keys`, `/account/ai` | later backend stage |
| admin (`adminUsers`, expected) and roles | the eight `/admin/*` screens | the backend publishing roles and the admin relations; until then the guard answers 403 |
| homeLayout, liveUpdates (expected) | home layout persistence, live indicator | later backend stage |

Which stage brings each relation must be confirmed against the backend roadmap before the report is final (open question below).

## 6. First-load size and Lighthouse (pending)

- First-load JavaScript (gzip) of `/`, `/feed` and `/home` from the build output: pending. `pnpm build` is heavy; asked to run it only with the lead's OK. A first load of `/` above 200 kB gzip, or any layout shift on first paint, is investigated or explained here.
- Lighthouse run of `/` (performance, accessibility, layout shift): pending a run in a gap.

## 7. Open points

- Which backend stage brings each expected relation (section 5).
- The three owner-dependent checks (journeys, signed-in visual, real sign-in) are pending the stand-in or the owner; see `owner-sign-in-checklist.md`.
