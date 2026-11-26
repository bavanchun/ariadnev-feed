---
title: "Frontend web from the Depth v2 prototype"
description: "Build the real AriadnevFeed web app on the approved Depth v2 prototype: a token-exact design system, accessible product components, purposeful motion, every prototype route, the populated design of every prototype screen checked in the kit, the SSR web shell through the BFF, an installable PWA, the bento dashboard, and frontend release v0.2.0."
status: in-progress
priority: P1
effort: 36.75d
branch: develop
tags: [frontend, design-system, bff, pwa, docs]
blockedBy: []
blocks: []
created: 2026-11-23
---

# Frontend web from the Depth v2 prototype

## Overview

The owner designed the interactive HTML prototype `frontend/prototypes/depth-v2/` and selected it as the design direction. Its look (layout, spacing, alignment, typography, colour, tokens) is approved and tuned, so the product must match it and never look worse or more generic. Its interaction design was only a study, so the product raises it: purposeful animation, press and hover feedback, transitions and micro-interactions that are smooth but not busy.

This plan closes roadmap Stage 1B (design system in code from the selected prototype) and delivers the Stage 3 web shell: SSR through the BFF in both locales, an installable PWA, a bento dashboard with drag, resize and saved layouts, product screens for every prototype route, and a web-to-API end-to-end journey once the backend contract lands.

Inputs read for this plan: the prototype (inventory in [reports/prototype-inventory.md](reports/prototype-inventory.md)), the frontend repo at `develop` 0db2e13 (v0.1.0), the rulebook (`00-core.md`, `frontend.md`, `api-contract.md`, `testing.md`, `security.md`, `dependencies-and-licences.md`, `documentation.md`, `git-workflow.md`, `agent-workflow.md`), ADRs 0010, 0011, 0014, 0015, 0019, 0020 and the roadmap. Library choices, versions and licences: [reports/library-selection.md](reports/library-selection.md).

## Decisions from the project lead

Recorded as given; phases follow them.

1. **Data.** No prototype sample data ships (CORE-10). Screens read through the generated OpenAPI client behind the BFF. The parallel backend plan delivers feed items list and detail (HAL-FORMS, cursor pagination), a current-user resource and GitHub sign-in through OpenIddict (authorization code with PKCE for the BFF). Frontend phases never block on the backend: a feature without an API renders a designed, honest unavailable state and goes live when its contract lands through `api:sync` (see [Contract handshake](#contract-handshake)). The UI kit route `/kit` and its screens area `/kit/screens` may use clearly labelled fixtures, because they are documentation, not product data (see [Kit screens area](#kit-screens-area)).
2. **Libraries.** Researched and chosen with current version and licence, one-line reason and the rejected alternative each: [reports/library-selection.md](reports/library-selection.md). Summary: Base UI primitives with an owned shadcn-style layer styled by the prototype tokens, Motion plus the View Transitions API, Lucide icons at stroke 1.75, TanStack Query, dnd-kit for the bento, Base UI Autocomplete for the palette, Base UI Toast and Drawer, d3-shape and d3-scale under owned SVG charts, self-hosted Fontsource fonts, Serwist, oauth4webapi, axe-core and pixelmatch.
3. **Fidelity.** `tokens.css` values become the single token source (Tailwind 4 `@theme` over CSS variables) without drift, guarded by a parity test. Playwright compares each product screen with the same prototype screen at the same viewport in light and dark with a reviewed tolerance; axe and reduced-motion checks run on every route. Motion follows the [motion spec](#motion-spec).
4. **Execution.** An Opus orchestrator dispatches one Claude Sonnet worker per phase (`ak-cook`). Workers leave changes uncommitted on the phase branch and never commit, push, open a PR or merge. A separate Codex git agent commits (Conventional Commits, no AI mentions, no plan IDs, CORE-03 and CORE-08), opens the PR into `develop`, waits for CI and squash-merges. Each phase names its branch and PR title in its front matter. See [Execution roles](#execution-roles).
5. **Validation.** Every phase ends with exact commands and the CORE-12 done criteria (local checks green, CI green, affected docs updated in English and Vietnamese).

### Decisions recorded on 2026-11-23

The owner delegated full authority for this stage to the project lead. Where a rule asks for the owner's agreement (CORE-05, CORE-13, CORE-16, an ADR approval, a tolerance change), the PR body quotes the matching line below followed by "approved by the project lead under the owner's delegated authority, 2026-11-23".

| Topic | Decision | Reason in one line |
|---|---|---|
| Font licence | `OFL-1.1` is approved for the library tier, for font files. The policy change still goes through phase 2 with its own ADR (0024). | Fonts ship to the browser, so the library tier is the honest place for them. |
| Policy follow-on | The GIT-06 edits that the licence change forces (the `POLICY_BUNDLE_SHA256` constant in the workspace `policy.yml`, the pinned policy SHA in the frontend `ci.yml`) are covered by the same approval (CORE-16). | They are mechanical consequences of the approved change. |
| Biome scope | `prototypes/**` is excluded from Biome's lint and format scope. The import ban from `src/` stays (FE-08). | A prototype is never product code and must stay byte-identical. |
| ADRs | The project lead approves ADRs 0022, 0023 and 0024 in the phase 2 PR. | Delegated authority. |
| Session store | Durable Objects, SQLite-backed, one object per session. Fallback if the phase 11 spike fails: D1 with a version column and compare-and-swap. Never Workers KV and never tokens in a cookie. | Refresh-token rotation needs strongly consistent, serialised writes. |
| Session lifetime | Idle limit 14 days, absolute limit 30 days. | The idle limit equals the refresh token's lifetime; the absolute limit bounds a stolen cookie. |
| Development sign-in (C7) | Delivered by the backend plan's phase 6 as the GitHub stand-in behind `aspire run -- --github-stand-in`. The BFF flow does not change. The signed-in journey and the signed-in visual project use it; no owner session is needed. | SEC-04 and FE-03 name end-to-end tests that need a real session in automation. |
| Admin area before roles exist | Every account gets 403 until the backend contract carries roles (Stage 5). No allow-list, no development override in product code. The populated admin screens are compared with the prototype through kit screen entries in the default suite. | A guard that can be bypassed for tests is not a guard; the kit keeps the frames checked. |
| Durable Objects under `vite preview` (unverified) | Phase 11 starts with a spike that creates and reads a session object under `vite preview`. If it fails after `ak-debug`, use the D1 fallback and amend ADR 0023. | Find out in the first hour, not at integration. |
| Serwist with TanStack Start (unverified) | Phase 18 tries `@serwist/vite` first; if the worker or its precache manifest is missing from the client output, it uses `serwist` with `@serwist/build` `injectManifest` in a post-build step; if that also fails it stops and reports. | One time-boxed attempt, one known fallback, no improvised third route. |
| Icons | Lucide stays. Section comparisons mask icon boxes on both sides, so their tolerance stays at 0.5 %. Only the `kit-icons` target may use 1.5 %. An icon whose Lucide glyph reads differently from the prototype's is redrawn as an owned SVG on the prototype's geometry; phase 5 lists them. | A raised tolerance on every section would hide real differences. |
| `/kit` | Ships in every build with `noindex` and the "sample content" banner. | The fidelity suite runs against the production build, so the route must exist in it. |
| Fidelity review | The project lead reviews the side-by-side report and approves any tolerance change. The owner is invited to look, and nothing waits for that. | Delegated authority; the owner designed the prototype, so their look is welcome but not a gate. |
| Landing previews | A landing section whose feature is not live shows a labelled, static illustration built from real component frames, never the unavailable message. | The public first page must keep the prototype's composition. |
| Populated screens | Every prototype screen's populated design is built now as product components and shown in the kit screens area with labelled fixtures, compared with its prototype screen by the same three checks in dark and light. Product routes keep the designed unavailable state until their API exists and switch to the populated components through `FeatureScreen` once the root link and the feature's source exist. See [Kit screens area](#kit-screens-area). | Without it, 25 of 35 screens would ship with their designs neither built nor checked. |
| Release | After phase 20, cut frontend `v0.2.0` through `release/0.2.0` into `main` with a merge commit and merge `main` back into `develop` with a merge commit. The owner's agreement to that merge is pre-granted for this stage; the release PR quotes it. Phase 21 does this. | Project lead decision. |

## Scope

| In this plan | Out of this plan |
|---|---|
| Prototype committed to the frontend repo as a reference | Changing the prototype |
| Token, font, theme, locale and motion foundation | Backend endpoints (parallel backend plan) |
| Owned component layer, charts, UI kit route `/kit` | Rankings, digest, search, collections, API keys, AI and admin data features (Stages 2, 4-8) |
| App shell, navigation, command palette, shortcuts, system screens | Production deploy, DNS, VPS (Stage 9) |
| All 35 prototype routes with loading, empty, error and unavailable states; the populated design of every prototype screen built and compared in the kit screens area | Push notifications, email |
| BFF data layer, Durable Object session store, GitHub sign-in, current user, feed list and detail | Personalisation and behavioural data (ADR 0020, Stage 6) |
| Bento dashboard with drag, resize, presets and saved layouts | Server-side storage of bento layouts (no API yet; saved on the device) |
| Installable PWA with offline fallback and cached digest pages | A form library (decided when the first write template lands) |
| Visual comparison with the prototype, axe, reduced-motion checks | |
| ADR 0022, ADR 0023, ADR 0024 (OFL-1.1 policy change), docs in both languages | |
| Frontend release `v0.2.0` after the stage closure | |

## Phases

Groups run in order A to H. Phases inside a group run in parallel; their file ownership is disjoint (see [File ownership](#file-ownership)).

| # | Phase | Repo | Group | Depends on | Branch | Effort | Status |
|---|---|---|---|---|---|---|---|
| 1 | [Prototype intake](phase-01-prototype-intake.md) | frontend | A | — | `chore/depth-v2-prototype` | 0.5d | Done (frontend #23) |
| 2 | [Design system decisions and font licence](phase-02-design-system-decisions.md) | workspace | A | — | `chore/web-design-system-decisions` | 1d | Done (workspace #25, #27) |
| 3 | [Policy bundle sync](phase-03-policy-bundle-sync.md) | frontend | B | 2 | `chore/policy-bundle-font-licence` | 0.25d | Done (frontend #24, #25) |
| 4 | [Tokens, fonts, theme and locale foundation](phase-04-tokens-fonts-theme-foundation.md) | frontend | B | 1, 3 | `feature/design-tokens-and-theme` | 2d | Done (#26) |
| 5 | [UI kit route and fidelity harness](phase-05-ui-kit-and-fidelity-harness.md) | frontend | B | 4 | `feature/ui-kit-and-fidelity-harness` | 2.25d | Done (#27) |
| 6 | [Actions and form controls](phase-06-actions-and-form-controls.md) | frontend | C | 5 | `feature/ui-actions-and-inputs` | 1.5d | Done (#29) |
| 7 | [Overlays and feedback](phase-07-overlays-and-feedback.md) | frontend | C | 5 | `feature/ui-overlays-and-feedback` | 1.5d | Done (#36) |
| 8 | [Data display and states](phase-08-data-display-and-states.md) | frontend | C | 5 | `feature/ui-data-display` | 1.5d | Done (#31) |
| 9 | [Charts](phase-09-charts.md) | frontend | C | 5 | `feature/ui-charts` | 1.5d | Done (#30) |
| 10 | [App shell, navigation and route motion](phase-10-app-shell-and-navigation.md) | frontend | D | 6, 7, 8, 11 | `feature/app-shell-and-navigation` | 2.75d | Done (#39) |
| 11 | [BFF data layer and session store](phase-11-bff-data-layer-and-session.md) | frontend | C | 4 | `feature/bff-data-and-session` | 1.5d | Done (#28, #33) |
| 12 | [Command palette and shortcuts](phase-12-command-palette-and-shortcuts.md) | frontend | E | 10 | `feature/command-palette-and-shortcuts` | 1d | Done (#43) |
| 13 | [Landing and auth screens](phase-13-landing-and-auth-screens.md) | frontend | E | 10, 11 | `feature/landing-and-auth-screens` | 2.5d | Done (#44) |
| 14 | [Public core screens](phase-14-public-core-screens.md) | frontend | E | 9, 10, 11 | `feature/public-core-screens` | 3.5d | Done (#45) |
| 15 | [Bento home dashboard](phase-15-bento-home-dashboard.md) | frontend | E | 9, 10, 11 | `feature/bento-home-dashboard` | 3d | Done (#46) |
| 16 | [Member account screens](phase-16-member-account-screens.md) | frontend | E | 9, 10, 11 | `feature/member-account-screens` | 3d | Done (#55) |
| 17 | [Admin screens](phase-17-admin-screens.md) | frontend | E | 9, 10, 11 | `feature/admin-screens` | 3d | Done (#56, #58) |
| 18 | [Installable PWA](phase-18-installable-pwa.md) | frontend | E | 10, 11 | `feature/installable-pwa` | 1d | Done (#50) |
| 19 | [Contract integration: sign-in, current user, feed](phase-19-contract-integration.md) | frontend | F | 12-18 and the backend contract | `feature/github-sign-in-and-feed` | 2d | Done (#62) |
| 20 | [Fidelity review, docs and stage closure](phase-20-fidelity-review-and-stage-closure.md) | frontend, workspace | G | 19 (or 18 when the backend is late) | `docs/web-design-system-guide`, `docs/web-shell-stage-closure` | 1d | In progress (frontend #64, #69 merged; fidelity counts, docs and owner sign-in pending) |
| 21 | [Release v0.2.0](phase-21-release-v0-2-0.md) | frontend | H | 20 | `release/0.2.0` | 0.5d | In progress (`release/0.2.0` cut at `dd6f3c5`; release PR frontend #70 open, not merged) |

Groups: **A** = 1, 2. **B** = 3, then 4, then 5 (sequential). **C** = 6, 7, 8, 9, 11. **D** = 10. **E** = 12, 13, 14, 15, 16, 17, 18. **F** = 19 (starts when the backend contract is merged on backend `develop`; groups A-E never wait for it). **G** = 20. **H** = 21 (after 20 has recorded the Stage 3 evidence).

When the backend is late, phase 20 may run after group E with every contract-dependent item in its report marked "pending contract"; Stage 3 then stays open until phase 19 merges, and phase 21 waits for it.

## Execution roles

| Role | Who | Does | Never does |
|---|---|---|---|
| Orchestrator | Opus | Dispatches one worker per phase with the phase file and this plan; checks each hand-off against the phase's done criteria; tells the git agent when a change set is ready; relays blockers to the project lead | Edits product files; commits |
| Worker | Claude Sonnet, one per phase | Executes the phase file in its own worktree; runs the validation; ends with the status block, the validation output, the changed-file list and a PR body draft | Commits, pushes, opens a PR, merges, edits files the phase does not own |
| Git agent | Codex | Creates the phase branch, commits (Conventional Commits, English, no AI mention), opens the PR with the phase's `pr_title` into `develop`, waits for CI, squash-merges; phase 21 uses merge commits as it says | Changes file content beyond rebase conflict resolution and regenerating `pnpm-lock.yaml` and `src/routeTree.gen.ts` |
| Project lead | Holds the owner's delegated authority | Answers questions; approves ADRs, tolerance changes and the fidelity report | |
| Owner | | Only the actions under [Prerequisites](#prerequisites) | |

- Workers run in Claude Code, so the agent guard fires. When it asks about a workflow edit that this plan already records as approved (phases 2 and 3), the worker stops and relays the question; the orchestrator answers it with the recorded decision. When the guard denies, nobody looks for another route to the same action.
- The Codex git agent has no guard (AGENT-05). The rules still bind it: no hook bypass, no push to `main` or `develop`, no hand edit of `.policy/`.
- Phases of 2 days or more (4, 5, 10, 13, 14, 15, 16, 17, 19) may be too large for one worker session; phases 13 to 17 name their checkpoint (routes and unavailable states first, then the populated screens). A worker that runs low on context stops at a step boundary and reports `DONE_WITH_CONCERNS` with the steps completed; the orchestrator starts a fresh worker on the same branch. One PR per phase either way.
- A phase that reaches an owner-only prerequisite finishes and tests everything else first, then reports the blocker; it never stalls waiting.

## Coordination rules

- **Worktrees.** The frontend clone at `/Users/vchun/Codes/My-projects/AriadnevFeed/frontend` stays on `develop`. Each frontend phase works in its own worktree created with `ak-worktree`: `git -C /Users/vchun/Codes/My-projects/AriadnevFeed/frontend worktree add /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/<branch-kebab> -b <branch> origin/develop`. Workspace phases (2, 20) use `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed/<branch-kebab>`. `api:sync` in a worktree needs `BACKEND_DIR=/Users/vchun/Codes/My-projects/AriadnevFeed/backend`.
- **Ports.** From phase 5 on, Playwright reads `E2E_PORT` (default 4173) and `PROTOTYPE_PORT` (default 4174). Phase NN uses `E2E_PORT=4100+2*NN` and `PROTOTYPE_PORT=4101+2*NN`, and `pnpm dev --port 3000+NN`. On "address in use", find the owner with `lsof -i :PORT`; stop it only if this phase started it, otherwise report. Each worker stops every server it started before it reports.
- **Branch base.** Every phase branches from the latest `origin/develop` after its dependencies merged.
- **Generated files.** `src/routeTree.gen.ts` and `pnpm-lock.yaml` are never merged by hand. On a conflict the git agent rebases, then regenerates (`pnpm install` for the lock, `pnpm build` for the route tree) and commits the result.
- **Messages.** Phase 4 splits the catalogues into one file per area (`src/i18n/messages/<area>/{locale}.json`) and lists every area in `project.inlang/settings.json`. Each phase writes only its own area files. A unit test fails on a key defined in two files.
- **Registries.** Kit sections, kit screen entries, feature sources, palette commands and nav entries are collected with `import.meta.glob` or owned by one phase, so parallel phases never edit a shared list. Owners are in the table below.
- **Dependencies.** Only phases 4, 5, 9, 11, 15 and 18 add packages, each exactly the ones listed in its file. Every pin in this plan was checked against the npm registry on 2026-11-23 (version exists, licence as stated); workers still re-check before pinning (CORE-09). Phases 9 and 11 run in parallel in group C; the second to merge regenerates the lock file. A phase that needs anything else stops and reports (AGENT-03, AGENT-04).
- **Docs.** `README.md`, `AGENTS.md` and their translations under `docs/vi/_root/` are edited only by phases 4, 5, 11, 18, 19 and 20, which never run at the same time. `docs/design-system.md` and its translation belong to phase 5 and phase 20.
- **Hand-off.** A worker ends with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft (including any version differences and the quoted approvals). It never commits, pushes, opens a PR or merges.
- **Stop rules.** A failing check is fixed or reported, never skipped or loosened (CORE-13, TEST-02). Raising a visual tolerance needs the project lead's approval written in the PR.
- **Shared workspace files with the backend plan.** Both plans edit `docs/rules/dependencies-and-licences.md` (this plan's phase 2, the backend plan's phase 9), and `docs/rules/enforcement-matrix.md`, `docs/rules/security.md`, `docs/architecture/overview.md` and `docs/roadmap/roadmap.md` (this plan's phase 20, the backend plan's phase 10), each with a Vietnamese copy that carries `source_sha256`. The git agent merges workspace PRs one at a time; the later PR rebases, re-applies its edit to the merged text and refreshes every affected `source_sha256` before CI runs.
- **ADR numbers are reserved across both plans.** This plan uses 0022 (web design system stack), 0023 (BFF session store) and 0024 (OFL-1.1 for font packages). The backend plan uses 0025, 0026 and 0027.
- **Backend and infra policy re-sync.** After phase 2 merges, the orchestrator gives the merged workspace SHA (`POLICY_SHA`) to the backend plan's orchestrator; the backend plan's phase 11 re-syncs those two repos. This plan touches neither.

## File ownership

Paths are in the frontend repo unless marked `workspace:`.

| Phase | Owns |
|---|---|
| 1 | `prototypes/depth-v2/**`, `prototypes/README.md`, `biome.json` |
| 2 | `workspace: docs/adr/0022-*`, `docs/adr/0023-*`, `docs/adr/0024-*`, their `docs/vi/adr/` copies, `policy/licences-allowed.txt`, `.policy/**`, `.github/workflows/policy.yml`, `docs/rules/00-core.md` (the CORE-01 row), `docs/rules/dependencies-and-licences.md` (licence list paragraph), and the `docs/vi/rules/` copies of both |
| 3 | `.policy/**`, the pinned SHA in `.github/workflows/ci.yml` |
| 4 | `src/styles/**`, `src/lib/theme/**`, `src/lib/motion/**`, `src/lib/cn.ts`, `src/lib/format/**`, `src/i18n/messages/**` (structure and `common` area), `project.inlang/settings.json`, `src/routes/__root.tsx`, `src/routes/index.tsx` (message key renames only), `tests/unit/tokens*.test.ts`, `tests/unit/messages*.test.ts`, `tests/unit/format*.test.ts`, `tests/unit/no-raw-colours.test.ts`, `tests/unit/no-arbitrary-values.test.ts`, `renovate.json`, `package.json`, `pnpm-lock.yaml`, `vite.config.ts`, `README.md`, `AGENTS.md`, `docs/vi/_root/**` |
| 5 | `.gitignore` (one line), `src/routes/kit.tsx`, `src/features/kit/**` (route shell, fixtures and foundation sections), `src/components/icon/**`, `src/components/ui/actions/button-variants.ts` (created here; owned by phase 6 afterwards), `tests/e2e/support/**`, `tests/e2e/visual/kit-foundation.visual.spec.ts`, `tests/e2e/a11y/kit.a11y.spec.ts`, `tests/e2e/motion/**`, `scripts/serve-prototype.mjs`, `playwright.config.ts`, `docs/design-system.md`, `docs/vi/design-system.md`, `src/i18n/messages/kit/**`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**` |
| 6 | `src/components/ui/actions/**`, `src/components/ui/inputs/**`, `src/features/kit/sections/actions-*.tsx`, `src/features/kit/sections/inputs-*.tsx`, `tests/e2e/visual/kit-actions.visual.spec.ts`, `src/i18n/messages/ui-inputs/**` |
| 7 | `src/components/ui/overlays/**`, `src/components/ui/feedback/**`, `src/features/kit/sections/overlays-*.tsx`, `tests/e2e/visual/kit-overlays.visual.spec.ts`, `src/i18n/messages/ui-overlays/**` |
| 8 | `src/components/ui/display/**`, `src/components/ui/states/**`, `src/styles/colour-policy.css` and its one import line in `src/styles/app.css`, `src/features/kit/sections/display-*.tsx`, `tests/e2e/visual/kit-display.visual.spec.ts`, `src/i18n/messages/ui-display/**` |
| 9 | `src/components/charts/**`, `src/features/kit/sections/charts-*.tsx`, `tests/e2e/visual/kit-charts.visual.spec.ts`, `tests/unit/charts*.test.ts`, `src/i18n/messages/charts/**`, `package.json`, `pnpm-lock.yaml` |
| 10 | `src/app/**` (route manifest, layouts, shell, nav, system screens, transitions, `kit-screens/` registry and frame, `feature-screen.tsx`, `clock.ts`), the `/kit/screens` route files (`src/routes/kit*screens*.tsx`), `src/features/kit/sections/screens-index.tsx`, `tests/e2e/support/kit-screen.ts`, `tests/unit/kit-screens*.test.ts`, `tests/unit/feature-screen*.test.ts`, `tests/unit/kit-fixture-boundary.test.ts`, `src/routes/__root.tsx`, `src/routes/kit.tsx` (moved to `src/routes/_app/kit.tsx`), `src/routes/_app.tsx`, `src/routes/_bare.tsx`, `src/routes/_admin.tsx`, `src/i18n/messages/common/**`, `tests/e2e/shell/**`, `tests/e2e/visual/shell.visual.spec.ts` |
| 11 | `src/server/**`, `src/server.ts`, `src/lib/api/*.ts` (not `generated/`), `src/lib/api/generated/**` (regenerated only, after the `orval.config.ts` mutator change), `orval.config.ts`, `src/lib/query/**`, `src/router.tsx`, `wrangler.jsonc`, `.dev.vars.example`, `worker-configuration.d.ts` if generated, `tests/unit/bff*.test.ts`, `tests/e2e/bff/**`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**` |
| 12 | `src/features/palette/**`, `src/features/shortcuts-help/**`, `src/i18n/messages/palette/**`, `tests/e2e/palette/**`, one mount line in phase 10's providers file |
| 13 | `src/routes/index.tsx` (removed), `src/routes/status.tsx`, `tests/e2e/status-page.spec.ts`, `src/routes/_bare/index.tsx`, `src/routes/_bare/sign-*.tsx`, `src/routes/_bare/check-email.tsx`, `src/routes/_bare/forgot-password.tsx`, `src/routes/_bare/reset-password.tsx`, `src/routes/_bare/onboarding.tsx`, `src/features/landing/**`, `src/features/auth/**` (both including `kit-screens/`), `src/i18n/messages/landing/**`, `src/i18n/messages/auth/**`, `tests/e2e/landing/**`, `tests/e2e/auth/**`, `tests/e2e/visual/landing-auth.visual.spec.ts`, `tests/e2e/visual/landing-auth-screens.visual.spec.ts`, `tests/e2e/a11y/landing-auth*.a11y.spec.ts` |
| 14 | `src/routes/_app/rankings.tsx`, `src/routes/_app/repos.*`, `src/routes/_app/compare.tsx`, `src/routes/_app/feed*.tsx`, `src/routes/_app/digest*.tsx`, `src/routes/_app/search.tsx`, `src/features/{rankings,repos,feed,digest,search}/**` (including `kit-screens/`), `src/i18n/messages/core/**`, `tests/e2e/core/**`, `tests/e2e/visual/core.visual.spec.ts`, `tests/e2e/visual/core-screens.visual.spec.ts`, `tests/e2e/a11y/core*.a11y.spec.ts` |
| 15 | `src/routes/_app/home.tsx`, `src/features/home/**` (including `kit-screens/`), `tests/e2e/visual/home-screen.visual.spec.ts`, `src/components/bento/**`, `src/features/kit/sections/bento-*.tsx`, `src/features/kit/fixtures/bento-*.ts`, `src/i18n/messages/home/**`, `tests/unit/bento-*.test.ts`, `tests/e2e/home/**`, `tests/e2e/visual/home.visual.spec.ts`, `tests/e2e/a11y/home.a11y.spec.ts`, `tests/e2e/signed-in/home.visual.spec.ts`, `package.json`, `pnpm-lock.yaml` |
| 16 | `src/routes/_app/saved.tsx`, `src/routes/_app/collections*.tsx`, `src/routes/_app/import-stars.tsx`, `src/routes/_app/account*.tsx`, `src/routes/_app/notifications.tsx`, `src/features/account/**` (including `kit-screens/`), `src/i18n/messages/account/**`, `tests/e2e/account/**`, `tests/e2e/visual/account-screens.visual.spec.ts`, `tests/e2e/a11y/account-screens.a11y.spec.ts`, `tests/e2e/signed-in/account.visual.spec.ts` |
| 17 | `src/routes/_admin/**`, `src/features/admin/**` (including `kit-screens/`), `src/i18n/messages/admin/**`, `tests/e2e/admin/**`, `tests/e2e/visual/admin-screens.visual.spec.ts`, `tests/e2e/a11y/admin-screens.a11y.spec.ts`, `tests/e2e/signed-in/admin.visual.spec.ts` |
| 18 | `src/pwa/**`, `src/routes/_bare/offline.tsx`, `public/manifest.webmanifest`, `public/icons/**`, `scripts/render-app-icons.mjs`, `vite.config.ts`, one mount line in phase 10's providers file, `src/i18n/messages/pwa/**`, `tests/e2e/pwa/**`, `tests/e2e/visual/pwa.visual.spec.ts`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**` |
| 19 | `openapi/**`, `src/lib/api/generated/**` (regenerated only), `src/lib/api/*.ts` (only where regenerated type names require it), `src/server/auth/**`, `src/server/public-cache.ts`, `playwright.config.ts` (the sign-in setup project), `tests/e2e/support/sign-in.setup.ts`, `src/features/feed/**`, the feed route files, `src/features/landing/feed-preview*`, `src/features/home/tiles/latest-news*`, `src/features/home/persistence*`, `src/features/account/account-profile*`, `src/app/shell/session-area*`, `tests/e2e/journey/**`, `tests/e2e/auth-flow/**`, `README.md`, `AGENTS.md`, `docs/vi/_root/**` |
| 20 | `docs/design-system.md`, `docs/vi/design-system.md`, `tests/e2e/visual/tolerances.ts` (only changes the project lead approved), `README.md`, `AGENTS.md`, `docs/vi/_root/**`; `workspace: docs/roadmap/roadmap.md`, `docs/architecture/overview.md`, `docs/rules/frontend.md`, `docs/rules/security.md` (the SEC-04 row), `docs/rules/enforcement-matrix.md`, their `docs/vi/` translations, `plans/261123-1302-frontend-web-from-prototype/**` |
| 21 | `CHANGELOG.md` on `release/0.2.0` (generated by git-cliff), the tag `v0.2.0`, `workspace: plans/261123-1302-frontend-web-from-prototype/reports/release-0.2.0.md` |

Phase 7 runs beside phase 6 and needs buttons inside dialogs and menus. It imports `buttonVariants` from `src/components/ui/actions/button-variants.ts`, which phase 5 creates, and never defines a second button style. Phase 6 may add to that file but must not rename or remove an exported variant or size.

Every UI phase appends its own block to `tests/e2e/visual/tolerances.ts` and adds its own spec files under `tests/e2e/visual/`, `tests/e2e/a11y/` and `tests/e2e/components/`; the git agent keeps all blocks on a conflict.

Phase 10 also owns the keyboard shortcut core (`src/app/shortcuts/`: registry, `g` sequences, the single-key setting, `useScreenShortcut`) so screen phases can use it while phase 12 builds the palette and the help dialog. Screen phases may add `src/features/<area>/commands.ts`; phase 12 collects those files with `import.meta.glob`.

Phase 10 also builds the kit screens scaffold (registry, frame, `/kit/screens` routes, `FeatureScreen`, the source registry, `useNow()` and `compareKitScreen`) so phases 13 to 17 only add entries, fixtures, sources-to-be and specs inside their own folders.

Phase 10 creates the empty route groups `_app`, `_bare`, `_admin` and the complete route manifest (`src/app/route-manifest.ts`, every product path from the inventory with title key, icon, access, layout and area). Screen phases add route files under their group and never edit the manifest. Phase 19 edits files that phases 13, 14, 15 and 16 created; it runs after them.

## Contract handshake

What the frontend consumes, aligned on 2026-11-23 with the parallel backend plan's own handshake ([backend plan](../261123-1302-backend-first-slice-and-github-sign-in/plan.md#contract-handshake), feed and identity land in its phases 6 and 8). Everything is taken through `pnpm api:sync` and the generated client and called only from server code (FE-02). If the merged contract differs, phase 19 adapts to it and records the difference; the frontend never edits `openapi/v1.json` or the generated client (FE-04, API-09).

| # | Expectation | Detail the frontend relies on | Frontend phases |
|---|---|---|---|
| C1 | Root resource `GET /v1` advertises features by link | Component `RootResource` (named `Resource` in today's seed; the generated type name changes at the phase 19 sync). `_links.self`, `_links.feedItems` (templated `/v1/feed/items{?cursor,limit}`), `_links.me`, `_links.openidConfiguration`. Feature availability comes from these relations, not from flags | 11 (availability), 13, 14, 15, 16, 19 |
| C2 | Feed items collection | `GET /v1/feed/items?cursor&limit` in `application/prs.hal-forms+json` or `application/hal+json`; `FeedItemCollection` with `_links.self`, `_links.next` only when more items exist, `_embedded.items[]`, `pageSize`; `limit` 1-50, default 20; newest first by `listedAt`; the frontend only follows `_links.next.href` (API-05); no filters in this stage | 14, 15 (latest-news tile), 13 (landing preview), 19 |
| C3 | Feed item | `GET /v1/feed/items/{id}`; `FeedItem`: `id` (UUID v7), `title`, `excerpt` (nullable), `language` (`vi` or `en`), `publishedAt` (nullable), `listedAt`, `_links.self`, `_links.original` (`text/html`), `_links.collection`, `_embedded.source` (`FeedSource`: `id`, `name`, `siteUrl`, `_links.site`); strong `ETag`, `Cache-Control: public, max-age=60`, `304` on `If-None-Match` (API-06) | 14, 19 |
| C4 | Current user | `GET /v1/me` with a bearer access token (scope `api`); `CurrentUser`: `id`, `displayName`, `githubLogin`, `avatarUrl` (nullable), `_links.self`; `Cache-Control: private, no-store`. **No roles in this stage**, so the admin area stays forbidden for everyone until Stage 5 adds them | 10 (session area), 16 (account), 17 (admin guard), 19 |
| C5 | OpenID Connect through OpenIddict | Issuer `{api-origin}/v1/` (local `http://localhost:18081/v1/`); discovery `/v1/.well-known/openid-configuration`; `/v1/connect/authorize`, `/token`, `/userinfo`, `/revoke`, `/endsession`; client `ariadnev-feed-web`, confidential, `client_secret_basic`, PKCE S256, `response_type=code`, `response_mode=query`; redirect URIs `http://localhost:3000/auth/callback` and `https://feed.ariadnev.com/auth/callback`; post-logout `http://localhost:3000/` and `https://feed.ariadnev.com/`; scopes `openid profile offline_access api`; ID token claims `sub`, `name`, `preferred_username`, `picture`; access and ID tokens 15 min; refresh token 14 days, rotated on every use, reuse revokes the chain, so the BFF serialises refreshes per session; the BFF revokes the refresh token on sign-out; end session needs a valid `id_token_hint` and accepts one past its 15-minute lifetime, so the BFF keeps the newest ID token in the session; the backend asks GitHub for no scope. Client secret held in the vault as `ARIADNEV_WEB_CLIENT_SECRET`, given to the Worker as the secret `OIDC_CLIENT_SECRET` | 11 (session plumbing), 13 (sign-in availability), 19 |
| C6 | Errors | RFC 9457 Problem Details: `400` bad cursor or limit, `401` with `WWW-Authenticate: Bearer`, `403` missing scope, `404`, `406` unsupported `Accept` | 11, 19 |
| C7 | Development sign-in (decided, delivered by the backend plan's phase 6) | `aspire run -- --github-stand-in` starts a GitHub stand-in that signs in one fixed development user without a screen; the API refuses that setting outside Development. The BFF sees no difference: same endpoints, client and tokens. The signed-in journey and the `signed-in-visual` project sign in through it; nothing in this repo knows the stand-in exists | 19, 20 |

Differences from what the prototype shows, handled in the frontend: items have no source kind (the colour policy falls back to neutral 0), no topics, and the list has no language or source filter (the filter controls render disabled with a reason). The backend plan also asks this repo to add a `renovate.json` extending the workspace preset its phase 9 creates. Phase 4 adds it early: Renovate does nothing until the owner installs its app, and a repo that has the app but no configuration gets an onboarding PR on a `renovate/configure` branch, which the branch-name check rejects.

Local browsers: the session cookie is `Secure` with the `__Host-` prefix. Chromium and Firefox accept it on `http://localhost`; Safari does not, so local sign-in and the Playwright runs use Chromium.

Not expected now: rankings, repositories, digests, search, collections, saved items, API keys, AI keys, notifications, roles, admin resources, bento layout storage and SSE. Their product routes ship the unavailable state; their populated components are built and checked in the kit screens area now, and a later plan adds each feature's source.

## Motion spec

Principle from the prototype: motion shows state and never decorates. Movement uses `transform` and `opacity`; colour, border and shadow may cross-fade. CSS transitions handle hover, press and simple state; Motion handles layout, presence (exit) and gestures; the View Transitions API handles route changes and the theme reveal. Durations and easings come only from the tokens (`--dur-1` 120 ms, `--dur-2` 200 ms, `--dur-3` 320 ms, `--dur-4` 520 ms; `--ease-out`, `--ease-in`, `--ease-in-out`, `--ease-spring`). Motion code reads them through `src/lib/motion/tokens.ts`, which phase 4 generates from the same CSS variables.

| What | Animates | Duration and easing | Owner phase |
|---|---|---|---|
| Hover on any interactive surface | background, border or text colour | `--dur-1` ease-out | 6, 8 |
| Press on buttons, icon buttons, chips, segmented items | scale 0.97 while pressed | `--dur-1` ease-out | 6 |
| Press on cards, list rows, bento tiles | scale 0.985 and `--overlay-press` | `--dur-1` ease-out | 8, 15 |
| Switch knob | translateX | `--dur-2` ease-spring | 6 |
| Segmented and tabs indicator | shared layout (`layoutId`) slide | `--dur-2` ease-out | 6 |
| Menu, popover, tooltip open | opacity and 4 px rise from the anchor side | in `--dur-2` ease-out, out `--dur-1` ease-in | 7 |
| Dialog | backdrop opacity; panel opacity and scale 0.98 to 1 | in `--dur-3` ease-out, out `--dur-2` ease-in | 7 |
| Sheet and drawer | translateY from the edge; follows the finger on swipe | `--dur-3` ease-out | 7 |
| Toast | enter 8 px rise and fade; stack reflow; swipe dismiss | in `--dur-3`, reflow `--dur-2`, out `--dur-2` | 7 |
| Copy action | icon swaps to check with a small spring; reverts after 1.6 s | `--dur-2` ease-spring | 7 |
| Route change | old view fades and lifts 4 px, new view fades in from 8 px below (`av-main`) | out `--dur-2` ease-in, in `--dur-3` ease-out | 10 |
| List to detail (feed item, repo card) | shared-element morph of the title and card via `view-transition-name` | `--dur-3` ease-out | 10 provides, 14 uses |
| Theme toggle | circular clip-path reveal from the toggle | `--dur-4` ease-in-out | 4 provides, 10 wires |
| Sidebar collapse to rail | width change by transform of the label column and opacity | `--dur-3` ease-out | 10 |
| Items appended by "load more" | fade and 8 px rise, 30 ms stagger, at most 6 items staggered | `--dur-3` ease-out | 8 provides, 14 uses |
| Stat value changed live | count-up | `--dur-4` ease-out | 8 |
| Chart entrance (first time in view) | line draw by stroke offset, bars grow from the baseline, donut sweep | `--dur-4` ease-out | 9 |
| Chart crosshair | follows the pointer or arrow keys | none | 9 |
| Bento edit mode | handles and remove buttons fade in | `--dur-2` ease-out | 15 |
| Bento drag | lifted tile scale 1.02 with `--shadow-3`; neighbours reflow with layout animation; drop settles | lift `--dur-1`, reflow and settle `--dur-3` ease-out | 15 |
| Bento resize and remove | span change through layout animation; removed tile fades and scales to 0.96 | `--dur-3`, `--dur-2` | 15 |
| Live indicator tick | one ripple | `--dur-4` ease-out | 8 |
| Waiting | skeleton shimmer 1.4 s, spinner 700 ms, indeterminate bar 1.3 s | loops, only while waiting | 8 |
| Skeleton to content | content fades in where the skeleton was; the skeleton has the content's final size, so nothing shifts | `--dur-2` ease-out | 8 |
| Top bar over scrolled content | hairline (`--glass-line`) and shadow fade in once content sits under the bar | `--dur-2` ease-out | 10 |

Never animated: anything on the first server-rendered paint (content arrives in the HTML and stays still); focus rings (instant); error and validation messages (instant, announced); width, height, top or left directly (layout changes go through Motion's transform-based layout animation); page scroll position (no scroll hijacking; `scroll-behavior: smooth` only for in-page anchors and never under reduced motion); parallax, cursor-following effects, gradient shifts, decorative loops, and hover movement of surfaces larger than a card.

Reduced motion (FE-07): under `prefers-reduced-motion: reduce` or the in-app setting (`data-motion="reduce"` on `<html>`, stored in a cookie), every duration token collapses to 0.01 ms, `MotionConfig reducedMotion` switches to always-reduce through the app's motion provider, view transitions are skipped, loops stop and show a static state, and state changes become instant. The reduced-motion Playwright project (phase 5) checks this on every route.

The spec is also checked while motion is on. Phase 5 provides `expectSpecMotion(locator)`, which reads `getAnimations()` during an interaction and fails when an animation moves a property outside `transform`, `opacity`, `clip-path`, colours, `box-shadow` and `border-color`, or runs for a time that is not one of the four duration tokens (loops under "Waiting" excepted). Every UI phase calls it for the rows it owns. Perceived speed counts as motion quality too: phase 10 turns on intent preloading for links, so a route is usually ready before the transition starts.

## Visual fidelity approach

Built in phase 5, extended by every UI phase, reviewed in phase 20.

- **Same run, same machine.** A test-only static server (`scripts/serve-prototype.mjs`, Node built-ins only) serves `prototypes/depth-v2/` on `PROTOTYPE_PORT`. Each comparison screenshots the prototype and the product in the same Playwright run and diffs them with `pixelmatch`, so no OS-specific baseline is committed.
- **Same fonts.** In the prototype page, Playwright routes the Google Fonts requests to the same Fontsource files the product serves, so both sides render identical glyphs and the tests need no network.
- **Same conditions.** Viewports desktop 1440x900, tablet 834x1112 (bento and shell only), phone 390x844; themes dark and light; locale vi on every target and en on the kit and landing. The prototype's theme, locale and motion keys are set before load with `addInitScript`; its prototype control strip is hidden with injected CSS; animations are disabled for screenshots.
- **Three checks per target, not one.** A whole-section mismatch ratio alone lets a wrong button pass, because one small region is a tiny share of a large screenshot. Each comparison therefore checks (1) the overall ratio against the target's tolerance, (2) every 32 px cell of the region: a cell with more than 25 % mismatched pixels fails the target unless it is masked, and (3) geometry and style: for a list of element pairs (prototype selector, product selector) the bounding boxes agree within 1 px and the computed `font-family`, `font-size`, `font-weight`, `line-height`, `letter-spacing`, `color`, `background-color`, `border-radius`, `padding` and `gap` are equal. Each UI phase lists pairs for every component variant its kit section shows.
- **What is compared.** (a) Each `/kit` section with the same `#kit` section of the prototype; kit fixtures reproduce the prototype kit's demo content and are labelled "sample content". (b) Screens whose content is static: landing (live-data regions clipped out), auth screens, system screens. (c) The shell (top bar, sidebar, rail, tab bar, breadcrumbs, page header) on every app and admin route. (d) Empty and unavailable states against the prototype's empty states where one exists. (e) The populated design of every prototype screen, through its entry in the [kit screens area](#kit-screens-area), against the same prototype route with its role set: the whole screen region, nothing clipped for data. On product routes, data regions that the product cannot fill without real data are excluded by clipping, never by fake data; the kit screens area is where those regions are checked.
- **Tolerances.** `tests/e2e/visual/tolerances.ts` holds one entry per target: maximum mismatch ratio and the reason. Starting value: 0.5 % for every target. Icon boxes are masked on both sides in every section, so Lucide's path differences never raise a section's tolerance; only the `kit-icons` target starts at 1.5 %. Chart targets start at 1 % for anti-aliased strokes. Raising a value needs the project lead's approval in the PR (TEST-02).
- **Accessibility.** `@axe-core/playwright` on every route, every kit section and every kit screen entry in both themes, WCAG 2.2 A and AA tags, zero violations; no rule is disabled.
- **Reduced motion.** A Playwright project with `reducedMotion: "reduce"` asserts that after navigation, opening a dialog and toggling a switch, `document.getAnimations()` has nothing running longer than 1 ms, and that view transitions are not started.
- **Member screens.** They need a signed-in session, which exists only after phase 19. Their comparisons live in a separate Playwright project `signed-in-visual`. From phase 19 on it depends on a setup project that signs in through the backend's development sign-in (C7) against a local backend and writes the storage state to the git-ignored `.auth/` folder; `E2E_MEMBER_STATE` may point at another state file instead. It is a separate suite, not a skipped case, because CI has no backend; phases 19 and 20 run it locally and attach the report. Until then, phases 15 and 16 check those screens functionally (guards, redirects) and through their kit screen entries, which compare the populated designs in the default suite.
- **Admin screens.** Nobody can open them until roles exist (Stage 5). Phase 17 renders each admin screen's populated design as a kit screen entry, and the default suite compares those with the prototype's admin routes. The `signed-in-visual` admin spec is written now and first runs when an admin account can exist.
- All other comparisons live under `tests/e2e/`, so the existing `e2e` CI job runs them with no workflow change.

## Kit screens area

Decided by the project lead on 2026-11-23. Every prototype screen's populated design is built in this stage as product components, even where its API does not exist yet, so a later stage only connects data. Phase 10 builds the scaffold; phases 13 to 17 add the entries for their screens.

- **Routes.** `/kit/screens` lists every entry grouped by area, with its prototype route and the stage that brings its data; `/kit/screens/$screenId` renders one entry. Both ship in every build with `noindex` and the "Sample content" banner, like `/kit`, and `/kit` links to them from a `screens` section.
- **Entries.** A screen phase adds `src/features/<area>/kit-screens/<screen>.screen.tsx` exporting `{ id, area, order, titleKey, prototypeHash, prototypeRole, layout, Screen }`. The registry collects them with a lazy `import.meta.glob`, so no list is shared and no screen's code enters another route's bundle. `layout` (`app`, `bare`, `admin`) picks the presentation frame, the same layout components the product routes use without their guards, so the screen has the width it has on its product route.
- **Fixtures.** An entry renders the same populated component the product route renders, fed by fixtures in `src/features/<area>/kit-screens/fixtures/` that reproduce the prototype's sample data for that screen value for value; that is what lets the pixels match. Each fixture file opens with a comment saying it is documentation for `/kit`. A unit test fails when a file outside a `kit-screens/` folder or `src/features/kit/` imports a fixture (CORE-10). The frame pins the clock to the prototype's anchor (2026-11-23 08:30, Asia/Ho_Chi_Minh) through `useNow()`, so relative times read the same on both sides.
- **Comparison.** `compareKitScreen` (phase 10, built on phase 5's helpers) opens `/kit/screens/<id>` and the prototype route with its role, freezes the prototype's simulated live updates and clock, and compares the screen region (`[data-screen-region]` in the product, the screen host inside `#av-main` in the prototype; the banner sits outside it) with the three checks: overall ratio, 32 px cells, and geometry and style pairs for the page header and every distinct control, row, card and chart frame on the screen. Dark and light, desktop and phone (home also tablet), locale vi (landing also en). Each entry is its own target in `tolerances.ts` at 0.5 %, or 1 % where the screen holds a chart. Only icon boxes and regions with a recorded reason are masked. axe runs on every entry in both themes.
- **Interaction.** Entries behave like the prototype screen (tabs, segmented controls, sorting, keyboard keys, dialogs and sheets opened from the screen), so behaviour, motion-spec and reduced-motion checks run against them. An action that would write data calls the component's handler prop; in the kit that handler changes nothing, and the banner says so.
- **Live routes.** A product route renders `<FeatureScreen feature unavailable render>` (phase 10). It shows the populated component when the root resource advertises the feature's link **and** the feature has a registered source: `src/features/<area>/sources/<feature>.ts`, one server function plus the mapper from the DTO to the screen's view model, collected with `import.meta.glob`. Otherwise it shows the designed unavailable state; a link without a source also logs a server warning. In this stage only `feed` and `me` get sources (phase 19). A later stage turns a screen on by adding its source after `api:sync`; the route and the components stay as they are.
- **View models.** Each populated component takes a typed view model defined in `src/features/<area>/model.ts`, never a generated DTO, so the contract can arrive later without touching the component.

## Design guardrails

The prototype's look is approved. The product may add interaction quality and nothing else. These rules bind every UI phase and `ak-code-review` checks them.

- No new visual idea: no colour, gradient, shadow, radius, font size, spacing value, icon or illustration that the prototype does not have. A need for one is reported to the project lead, not invented.
- Values come from tokens. No colour literal outside `tokens.css` (raw-colour test) and no Tailwind arbitrary value unless it reads a token, such as `w-[var(--sidebar-w)]` (arbitrary-value test, phase 4). Tailwind's stock palette, radii and shadows do not exist in this build.
- Copy comes from the prototype's catalogues in both languages. New copy is needed only for the unavailable, error and offline states; it is plain, specific to the feature, promises no date, and the Vietnamese is written as Vietnamese, not translated word for word. No filler text, no emoji, no exclamation marks the prototype does not use.
- Twenty-five product routes show the unavailable state in this stage. Each keeps the prototype's page header and frame and names its own feature, so the screens do not read as one repeated card. Their populated designs are built and compared in the kit screens area, so the unavailable state is never the only built version of a screen.
- Motion follows the [motion spec](#motion-spec). Anything not in the table does not move.
- Components are owned and built on Base UI; no pre-styled component library and no generated shadcn theme enters the repo.

## Prerequisites

A phase that reaches an owner-only action without it finishes and tests everything else first, then reports the blocker.

### Owner-only actions

| # | Action | Used by | What proceeds without it |
|---|---|---|---|
| 1 | Create the GitHub OAuth App and store `GITHUB_OAUTH_CLIENT_ID` and `GITHUB_OAUTH_CLIENT_SECRET` in the vault (a backend plan prerequisite). | The one real GitHub sign-in recorded in phase 20 | Phase 19 and the whole signed-in suite run on the development sign-in |
| 2 | Install the Renovate GitHub App on this repo, after `renovate.json` is on `develop` (phase 4) and the workspace preset has merged (backend plan, phase 9). | Renovate PRs | Everything; phase 20 records "configured, awaiting install" |
| 3 | Sign in once with a real GitHub account through the BFF on the local stack. | Phase 20 evidence | Phase 20 reports the stage as "evidence complete except the owner's sign-in"; phase 21 waits for it |

### Handled by the project lead (not owner actions)

| Item | How |
|---|---|
| `OFL-1.1`, the Biome scope, ADRs 0022 to 0024, the GIT-06 workflow edits | Approved; see [Decisions recorded on 2026-11-23](#decisions-recorded-on-2026-11-23). PR bodies quote the line. |
| `ARIADNEV_WEB_CLIENT_SECRET` | The project lead generates it into the vault. Before phase 19 the orchestrator sets it as the Worker secret `OIDC_CLIENT_SECRET` and in local `.dev.vars` through `ak-vault`; values are never pasted into chat or committed. |
| Fidelity report and tolerance changes | Reviewed and approved by the project lead in phase 20; the owner is invited to look. |
| Merge of `release/0.2.0` into `main` | Agreement pre-granted for this stage; quoted in the release PR (phase 21). |

## Skills for workers

Every phase lists its skills. Common rules: `ak-docs-seeker` before pinning any package; `ak-debug` before fixing a failure whose cause is not proven; `ak-cook` drives the phase; `ak-frontend-design`, `ak-ui-styling` and `ak-ui-ux-pro-max` for component and screen work; `ak-tanstack` for routes, server functions and SSR; `ak-web-testing` for Playwright and Vitest; `ak-code-review` before hand-off; `ak-docs` for docs. The git agent uses `ak-git` and `ak-github`.

## Success criteria

- [ ] `src/styles/tokens.css` holds every prototype token with equal values; the parity test, the raw-colour test and the arbitrary-value test pass; no colour literal exists outside it.
- [ ] Every prototype route exists at its product path, renders on the server in both locales, and shows its loading, empty, error and (where the API is missing) unavailable state.
- [ ] Every prototype screen has a kit screen entry that renders its populated design from real product components and labelled fixtures, and each entry passes the three checks against its prototype route in dark and light, with axe clean; every product route switches to that component through `FeatureScreen` when its feature link and source exist, which a unit test proves.
- [ ] Every comparison in `tests/e2e/visual/` passes all three checks (overall ratio within its reviewed tolerance, no failing cell, geometry and style pairs equal) in dark and light.
- [ ] The motion-spec check passes for every row of the motion spec.
- [ ] axe reports zero violations on every route and kit section in both themes.
- [ ] The reduced-motion project passes on every route.
- [ ] The bento dashboard drags, resizes, adds, removes, resets, applies presets and keeps the layout across reloads, by pointer, touch and keyboard, with screen-reader announcements.
- [ ] The PWA installs (valid manifest, registered service worker) and shows the designed offline page without network.
- [ ] After the backend contract lands: GitHub sign-in through the BFF works, the session cookie has `__Host-`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, the browser never calls the backend and never sees a token, and the feed list-to-detail journey passes end to end.
- [ ] `pnpm biome ci`, `pnpm typecheck`, `pnpm vitest run`, `pnpm build`, `pnpm playwright test`, `pnpm check:packages` pass locally and in CI for every PR.
- [ ] The signed-in journey (sign in through the development sign-in, avatar menu, account, sign out) and the FE-02, FE-03 and SEC-04 checks pass against the local backend.
- [ ] Docs updated in English and Vietnamese; ADRs 0022, 0023 and 0024 accepted; roadmap marks Stage 1B done and Stage 3 web shell done.
- [ ] Frontend `v0.2.0` is tagged on `main`, `main` is merged back into `develop` with a merge commit, and the release PR quotes the pre-granted agreement.

## Extension trace

The shared boundary is "feature availability from the root resource plus the unavailable state". The next real variant is rankings (Stage 2): the backend adds a `rankings` link to `GET /v1` and a collection resource. What stays: the availability helper (`src/lib/api/availability.ts`), the `UnavailableState` component, the route and screen skeleton from phase 14, the BFF server-function pattern. What changes: `api:sync` and one source file (server function plus mapper to the rankings view model); the populated rankings components already exist and are checked in the kit screens area. Phase 11 proves the claim with a unit test that flips availability by adding and removing a link in a recorded root document, and phase 19 proves it for real with `feedItems`.

## Residual risks

| Risk | Mitigation |
|---|---|
| Icon geometry differs from the prototype's hand-drawn paths | Icon boxes masked in section comparisons; the icon grid has its own target; glyphs that read differently are redrawn as owned SVGs in phase 5 |
| Backend contract differs from the handshake | Phase 19 adapts to the merged contract; availability links make partial delivery safe; the backend plan reports any deviation before it merges |
| The signed-in journey and `signed-in-visual` run only locally (CI has no backend) | Run and attached in phases 19 and 20; a CI lane with the backend is a later decision |
| Seven parallel lanes in group E | Disjoint ownership, per-area messages, generated-file rule, sequential squash merges by the git agent |
| Durable Objects do not run under `vite preview` | Spike first in phase 11; D1 fallback with compare-and-swap; ADR 0023 amended if used |
| The populated designs of 25 screens are checked only in the kit, with fixtures, until their APIs exist | Fixtures reproduce the prototype's own sample data and the routes render the same components; a later stage adds only a source, and its route then gets the comparison against live data |
| Kit screen entries add a large amount of UI in phases 13 to 17 | Each of those phases names a checkpoint: routes and unavailable states first, then the populated screens; the orchestrator starts a second worker on the same branch when needed |
| No Content-Security-Policy with script nonces in this stage | Phase 11 sets the frame, sniffing and referrer headers; a nonce-based policy for SSR is scheduled with production readiness (Stage 9) |
| `@dnd-kit/core` 6.3.1 has had no release since 2024-12 | It is still the most used option with built-in keyboard and screen-reader support, and the bento engine hides it behind a pure layout model; revisit when `@dnd-kit/react` (0.5.3, 2026-10-31) reaches 1.0 |
| GIT-04 says an agent never merges into `main`; the release decision has the git agent merge `release/0.2.0` | The release PR quotes the pre-granted agreement; if the project lead prefers the literal rule, the owner presses merge on that one PR |
| Safari refuses `Secure` cookies on `http://localhost` | Local sign-in and tests use Chromium; production is HTTPS |

## Open questions

None for the owner. Session store, development sign-in, admin access, the two unverified integrations, icons and `/kit` are decided under [Decisions recorded on 2026-11-23](#decisions-recorded-on-2026-11-23).
