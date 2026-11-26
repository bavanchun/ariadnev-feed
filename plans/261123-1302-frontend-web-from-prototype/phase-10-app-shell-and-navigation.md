---
phase: 10
title: "Phase 10: App shell, navigation and route motion"
status: completed
priority: P1
effort: 2.75d
dependencies: [6, 7, 8, 11]
group: D
repo: frontend
branch: feature/app-shell-and-navigation
pr_title: "feat(shell): add the app shell, navigation, system screens and route transitions"
---

# Phase 10: App shell, navigation and route motion

## Overview

Build the frame every screen lives in: the route manifest for all prototype routes, the `app`, `bare` and `admin` layouts (glass top bar, sidebar with rail collapse, phone tab bar), access guards, system screens (404, 403, error), pending states, route transitions with View Transitions, shared-element morphs, focus and title management, the theme and locale controls, and the keyboard shortcut core that screens and the palette use.

## Context

- Prototype: route manifest `core.js:1839-1872`; nav lists `core.js:2256-2279`; router behaviour `core.js:2044-2240` (morph, view transitions, focus, titles, re-render focus); system screens `core.js:2644-2680`; shell CSS `components.css` sections 9-10 (lines 1090-1332) and 12 (view transitions, lines 1526-1553); shortcuts contract `core.js:74-89`; access rules `core.js:24-27`.
- Inventory sections 2, 3, 4. [Motion spec](plan.md#motion-spec) rows: route change, list to detail, theme toggle, sidebar collapse.
- Session: phase 11 provides `useSession()` and `getSessionSummary()`; until phase 19 creates sessions they return `null`, so the shell shows the guest state (Sign in button).
- Rules: FE-01, FE-05, FE-07; WCAG 2.2 (skip link, focus order, focus visible, target size).
- This is the largest frontend phase. Checkpoint for a worker short of context: after step 4 (manifest, layouts, shell parts, guards, system screens, with their specs green) it may stop with `DONE_WITH_CONCERNS`; a fresh worker continues with transitions, focus and shortcuts on the same branch.

## Skills

`ak-cook`, `ak-worktree`, `ak-tanstack` (layouts, `beforeLoad` guards, `notFoundComponent`, `errorComponent`, `pendingComponent`, view transitions), `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/app/**` (`route-manifest.ts`, `access.ts`, `layouts/`, `shell/` top bar, sidebar, rail, tab bar, page header, `system-screens/`, `transitions/` with `useMorph` and `Morph`, `focus/`, `palette-control.ts`, `shortcuts/`), `src/routes/__root.tsx`, `src/routes/_app.tsx`, `src/routes/_bare.tsx`, `src/routes/_admin.tsx`, `src/routes/kit.tsx` moved to `src/routes/_app/kit.tsx`, the `/kit/screens` route files (`src/routes/kit*screens*.tsx`, named as the TanStack file-route convention requires so they sit outside the layout groups), `src/features/kit/sections/shell-*.tsx`, `src/features/kit/sections/screens-index.tsx`, `tests/e2e/support/kit-screen.ts`, `tests/unit/kit-screens*.test.ts`, `tests/unit/feature-screen*.test.ts`, `tests/unit/kit-fixture-boundary.test.ts`, `src/i18n/messages/common/**`, `tests/e2e/shell/**`, `tests/e2e/visual/shell.visual.spec.ts`, `tests/e2e/a11y/shell.a11y.spec.ts`, its own block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. **Route manifest** (`src/app/route-manifest.ts`): every product path from the inventory's route table with `id`, `path`, `layout`, `access` (`any`, `guest-only`, `member`, `admin`), `titleKey`, `icon`, `area`, `navGroup`, `flowInternal`. Typed; a unit test asserts it lists every prototype route id and no path twice. Screen phases never edit it.
2. **Layouts**: `_app` (top bar, sidebar with rail, main, phone tab bar), `_bare` (no chrome, centred content area as the prototype's auth and landing), `_admin` (top bar plus admin sidebar). Main content has `view-transition-name: av-main`.
3. **Top bar**: glass (`--glass-bg`, `--blur-md`, `--glass-line`); its hairline and shadow fade in at `--dur-2` once content has scrolled under it (a scroll sentinel with `IntersectionObserver`, no scroll listener), brand mark linking home (guests to `/`, members to `/home`), palette trigger button with the `Cmd/Ctrl K` hint (opens through `palette-control.ts`, a tiny store phase 12 reads), theme toggle (calls `setTheme(next, button)` for the circular reveal), locale switch, notifications bell linking to `/notifications`, session area (guest: Sign in button to `/sign-in?return=<current>`; member: avatar menu with account links and Sign out, wired in phase 19).
4. **Sidebar and rail**: primary, member and admin nav from the manifest filtered by access; active item indicator slides with Motion `layoutId`; collapse to the 68 px rail with tooltips on items, preference in cookie `av-rail` read during SSR (no layout shift); keyboard reachable toggle.
5. **Phone tab bar**: the five primary items, safe-area padding, active state; hidden at 768 px and up as in the prototype.
6. **Access guards** in the layout routes' `beforeLoad`, using the manifest entry: member route without a session redirects to `/sign-in?return=<path>`; admin route for a non-admin shows 403; guest-only route for a member redirects to `return` or `/home`. `return` accepts only same-origin relative paths (open-redirect guard, unit tested).
7. **System screens** as in the prototype (layout `bare`, display face, actions back and home): not found via `notFoundComponent`, forbidden via a typed error, error via `errorComponent` with Retry (`router.invalidate()`) and a support code from the error if any. `pendingComponent` shows the route's skeleton after 300 ms (`pendingMs`) so fast navigations never flash.
8. **Route motion**: enable TanStack Router view transitions for client navigations; CSS for `::view-transition-old/new(av-main)` from the prototype with token durations; `Morph` and `useMorph(name)` set a `view-transition-name` on the source and target elements for the next navigation and clear it after; no transition on the first load, on reduced motion, or when the API is missing. Verify the router option first ([UNVERIFIED] in the library report); fallback: wrap `router.navigate` in `document.startViewTransition` inside `src/app/transitions/`.
8a. **Perceived speed**: the router preloads a route on link intent (`defaultPreload: "intent"` with a short preload stale time), so data and code are usually ready before the transition starts. Route code is split per route (the router plugin's automatic code splitting), so the bento, chart and palette code is not in the first bundle of `/`. Verify both option names with `ak-tanstack` first.
9. **Focus and titles**: after a client navigation, focus moves to the new page's `h1` (`tabIndex={-1}`) unless the user already moved focus; a polite live region announces the new title; `document.title` is `<page title> · AriadnevFeed` in the current locale; a "Skip to content" link is first in tab order.
10. **Shortcut core** (`src/app/shortcuts/`): one keydown listener in the capture phase; ignores events from inputs, textareas, selects and contenteditable; `Cmd/Ctrl+K` and `/` open the palette, `?` opens the help (phase 12 renders it), `g` then `h`, `r`, `f`, `d`, `s` navigates; `pending()` while a `g` sequence waits; the single-key setting (`localStorage` key `av-shortcuts-single`, default on) disables every single-character shortcut, `Cmd/Ctrl+K` always works; `useScreenShortcut(key, handler, { descriptionKey })` for screens, honouring the setting and `pending()`, and setting `aria-keyshortcuts` on the element it is given; a registry the help dialog reads.
11. **Page header** component (title, description, actions, breadcrumbs slot) used by every screen phase.
12. Kit section `shell-system` showing the three system screens in isolation for comparison.
13. **Kit screens scaffold** (plan.md, [Kit screens area](plan.md#kit-screens-area)): `src/app/kit-screens/` with the entry type `{ id, area, order, titleKey, prototypeHash, prototypeRole, layout, Screen }`, a registry over `import.meta.glob("/src/features/*/kit-screens/*.screen.tsx")` loaded lazily per entry, and `KitScreenFrame`, which renders an entry inside the presentation frame for its `layout` (the same top bar, sidebar or admin sidebar and main components as the layout routes, without guards; the screen root carries `data-screen-region`) with the "Sample content" banner outside that region. Routes `/kit/screens` (index grouped by area: title, prototype route, the stage that brings its data) and `/kit/screens/$screenId` (404 for an unknown id), both `noindex`. Kit section `screens-index` on `/kit` links to the index. One demonstration entry is not needed: the scaffold is proven by unit tests with a test-only entry, and phases 13 to 17 add the real ones.
14. **Clock**: `src/app/clock.ts` with `ClockProvider` and `useNow()`; the product uses the real time, `KitScreenFrame` pins it to the prototype's anchor 2026-11-23 08:30 Asia/Ho_Chi_Minh. Relative-time formatting in screens reads `useNow()`.
15. **FeatureScreen** (`src/app/feature-screen.tsx`): `<FeatureScreen feature params unavailable render>`. A source registry collects `src/features/*/sources/*.ts` with `import.meta.glob`; each source exports `{ feature, load }`, `load` being a server function that returns the screen's view model; the view type per feature is declared by module augmentation of a `FeatureViews` interface, so `render` is typed. When `useFeature(feature)` (phase 11) is available **and** a source is registered, it loads through TanStack Query with SSR and renders `render(view)` with the loading and error states from phase 8; when the feature is unavailable or unreachable, or no source is registered, it renders `unavailable` (a link without a source also logs a server warning once). No source exists in this phase.
16. **Fixture boundary**: `tests/unit/kit-fixture-boundary.test.ts` scans `src/` and fails when a file outside a `kit-screens/` folder or `src/features/kit/` imports from a `kit-screens/fixtures/` or `src/features/kit/fixtures/` path (CORE-10).
17. **Comparison helper** `tests/e2e/support/kit-screen.ts`: `compareKitScreen({ page, screenId, prototypeHash, role, viewport, theme, locale, target, pairs, mask })` opens the prototype route with its role through phase 5's prototype helper, freezes the prototype's simulated live updates (its realtime mock pauses while the document is hidden; use that or Playwright's clock, whichever proves deterministic) and clock at the anchor, opens `/kit/screens/<id>`, and runs `compareWithPrototype` on the screen region (`[data-screen-region]` in the product; the screen host inside `#av-main` in the prototype) with the three checks.

Tests:
- `tests/e2e/shell/`: guards (guest to member route redirects with `return`; `return` with an absolute URL is ignored), 404 for an unknown path, error screen with Retry, rail collapse persists across reload with no layout shift in server HTML, theme toggle and locale switch, skip link, focus on `h1` after navigation, title per route, shortcuts (`g f` navigates, single-key off disables it, typing `g` in an input does nothing).
- Visual: top bar, sidebar, rail and tab bar regions on `/kit` against the prototype `#kit` chrome (dark, light; desktop, tablet, phone); 404 full page against the prototype's unknown route; 403 and error cards via the kit section against the prototype screens (admin route opened with the member role set in the prototype).
- a11y: `/kit` with the shell, 404, both themes.
- Reduced motion (`@motion`): navigation starts no view transition and no animation longer than 1 ms.
- Motion spec: `expectSpecMotion` on the sidebar collapse, the active nav indicator and the top bar's scrolled state; geometry and style pairs for the top bar, sidebar item, rail item, tab bar item and page header against the prototype.
- Kit screens scaffold (unit, with a test-only entry and source registered in the test): the registry lists the entry and loads it lazily; `KitScreenFrame` pins `useNow()`; `FeatureScreen` renders `unavailable` without the root link, `unavailable` with the link but no source, and `render(view)` with both (a recorded root document flips it, as in phase 11's availability test). The fixture-boundary test fails on a planted import in a temporary file and passes on the tree. e2e: `/kit/screens` renders the index with zero entries and an unknown id gives 404.
- Bundle: after `pnpm build`, the client entry for `/` does not include the dnd-kit or d3 chunks (check the build manifest in a unit test or a small script and record the first-load size in the PR).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/app-shell-and-navigation`; ports `E2E_PORT=4120 PROTOTYPE_PORT=4121`.
2. Manifest and its test; layouts and route groups; move `/kit` under `_app`.
3. Top bar, sidebar, rail, tab bar; page header.
4. Guards, system screens, pending.
5. Transitions, morph, focus and titles.
6. Shortcut core and palette control store.
7. Kit screens scaffold, clock, `FeatureScreen` and source registry, fixture boundary, `compareKitScreen`.
8. Specs.

## Todo

- [ ] Manifest with all routes and its test
- [ ] Three layouts; kit moved under `_app`
- [ ] Top bar, sidebar with rail, tab bar, page header
- [ ] Guards with safe `return`
- [ ] System screens and pending state
- [ ] View transitions, morph, focus, titles, skip link
- [ ] Intent preloading and per-route code splitting
- [ ] Shortcut core and palette control
- [ ] Kit screens scaffold, `FeatureScreen`, source registry, clock, fixture boundary, `compareKitScreen`
- [ ] All specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/app-shell-and-navigation`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(shell): add the app shell, navigation, system screens and route transitions` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/app-shell-and-navigation
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4120 PROTOTYPE_PORT=4121 pnpm playwright test
E2E_PORT=4120 PROTOTYPE_PORT=4121 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images of the shell in three viewports attached.
- No README change unless a command changed; the `av-rail` cookie and shortcut setting are listed in the PR for phase 20's design-system doc.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Router view-transition option conflicts with pending components | Flash of the pending skeleton inside the transition | Keep `pendingMs` above the transition duration; `ak-debug` before changing the approach |
| Focus moves when the user is already typing | Focus jumps mid-input | Only move focus when `document.activeElement` is `body` or inside the old page |
| Guards run before the session summary resolves | Member route flashes then redirects | Resolve the summary in the root `beforeLoad` and pass it through router context |
