---
phase: 8
title: "Phase 8: Data display and states"
status: completed
priority: P1
effort: 1.5d
dependencies: [5]
group: C
repo: frontend
branch: feature/ui-data-display
pr_title: "feat(ui): add data display, status and empty state components"
---

# Phase 8: Data display and states

## Overview

Build the display components (badges, avatars, stats, deltas, cards, tiles, tables, lists, skeletons, progress, live indicator, breadcrumbs, cursor pagination, code blocks, brand mark, hero light) and the four screen states every route uses: loading, empty, error and the new **unavailable** state for features whose API does not exist yet.

## Context

- Prototype: `components.css` section 6 (badges, avatars, kbd, code, live, lines 554-676) and section 7 (cards, tiles, tables, lists, stats, banners, empty, skeleton, progress, lines 677-882); colour policy (`core.js:189-203`); skeleton presets (`core.js:136`); `countUp` (`core.js:1359`); brand mark (`ui.brandMark`, around `core.js:680-700`); hero light token `--light-color`.
- Inventory section 11 (states) and section 12 (cursor pagination replaces page numbers, API-05).
- [Motion spec](plan.md#motion-spec) rows: card and row press, appended items, count-up, live tick, waiting loops.
- Parallel with 6, 7, 9, 11.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-styling`, `ak-ui-ux-pro-max`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/components/ui/display/**`, `src/components/ui/states/**`, `src/styles/colour-policy.css` (imported by `app.css` through a single line this phase adds), `src/features/kit/sections/display-*.tsx`, `src/features/kit/fixtures/display-*.ts`, `src/i18n/messages/ui-display/**`, `tests/e2e/visual/kit-display.visual.spec.ts`, `tests/e2e/a11y/kit-display.a11y.spec.ts`, `tests/e2e/components/display.spec.ts`, its own block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

Display components:
1. `Badge` (tones and colour classes), `Kbd`, `Avatar` (Base UI Avatar; image with initials fallback; always neutral), `BrandMark` (owned SVG of the prototype's mark, token colours), `HeroLight` (the single radial light source).
2. `Stat` (label, value, optional delta, optional chart slot), `Delta` (lime up, rose down, neutral flat; true minus U+2212 through `src/lib/format`; arrow icon; text alternative "up 12%" / "tăng 12%"), `CountUp` (animates only when the value changes after mount, never on first paint; `--dur-4`; reduced motion shows the final value).
3. `Card` and `Tile` (surface tiers, fill variants `fill-0..5` with `--on-fill` ink, interactive variant with press scale 0.985 and `--overlay-press`), `List` and `ListRow` (interactive rows with the same press), `Table` (semantic table, sticky header, numeric columns right-aligned with tabular numbers, row hover, sortable header button visual with `aria-sort`, horizontal scroll container with a visible focus ring on phone).
4. `Skeleton` with the prototype presets `lines:n`, `text`, `card`, `list:n`, `table:n`, `chart`, `tile`, `grid:n`; shimmer 1.4 s; static under reduced motion; `aria-busy` on the container, hidden from assistive tech. `SkeletonSwap` wraps a region that goes from waiting to loaded on the client: the skeleton takes the content's final size, and the content fades in at `--dur-2` where the skeleton was, with no layout shift. Content that arrives in the server HTML never fades.
5. `Progress` (determinate and indeterminate, Base UI Progress), `LiveIndicator` (dot with one ripple per tick; label text; renders only when a real stream is passed in).
6. `Breadcrumbs` (`aria-current="page"` on the last item), `CursorPager` (Previous and Next links from HAL `prev` and `next`; a "Load more" button variant that appends; announces "N more items loaded" politely), `CodeBlock` (mono, line wrap toggle, an `actions` slot where screens place a copy button).
7. `AppearList`: wraps list items appended after first render with fade and 8 px rise at `--dur-3`, 30 ms stagger, at most six staggered; first server-rendered items never animate.
8. Colour policy: utilities `c-0`..`c-5` setting `--cc`, `--cc-text`, `--cc-soft`, `--cc-line`, `--cc-tint`, `--cc-fill`; `is-up`, `is-down`, `is-flat`; helpers `sourceColour(kind)` (hn 1, release and github 5, devto, rss and unknown 0), `changeColour(delta)`. Languages, topics and avatars are always 0.

States (`src/components/ui/states/`):
9. `EmptyState` (icon, title, text, primary and secondary actions; sizes for page and tile).
10. `UnavailableState`: same layout as the empty state with its own icon and copy pattern: what this screen will do, that it is not available yet, and no fake preview. Props: `feature` (key into `ui-display` messages that name the feature), optional `note`. Page and tile sizes.
11. `ErrorState`: maps a Problem Details object (`title`, `detail`, `status`) or a network error to a title and text; Retry action; a "service unreachable" variant.
12. `LoadingState`: chooses a skeleton preset per screen kind.

Kit sections `display-content` (badges, avatars, kbd, stats, deltas, cards, tiles, tables, lists, code, breadcrumbs, pager), `display-status` (skeletons, progress, live, empty, unavailable, error). Fixtures reproduce the prototype kit content; the unavailable demo states that it is a sample.

Tests: visual (dark, light, desktop, phone; prototype kit regions; geometry and style pairs for badge, stat, delta, card, tile, table header and cell, list row, empty state title and text; for unavailable, compare against the prototype's empty state region with a reason "unavailable reuses the empty layout"), a11y, functional (`display.spec.ts`: pager links, load-more announcement, table `aria-sort`, count-up does not run on first paint, delta text alternative in both locales, skeleton swap causes no layout shift), motion spec (`expectSpecMotion` on card press, appended items and the skeleton swap), reduced motion (`@motion`).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-data-display`; ports `E2E_PORT=4116 PROTOTYPE_PORT=4117`.
2. Colour policy utilities first, then display components, then states.
3. Kit sections and specs; fix markup before tolerances.

## Todo

- [ ] Colour policy utilities and helpers
- [ ] Display components
- [ ] Empty, unavailable, error and loading states
- [ ] Cursor pager and appear list
- [ ] Kit sections and all specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/ui-data-display`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(ui): add data display, status and empty state components` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-data-display
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4116 PROTOTYPE_PORT=4117 pnpm playwright test
E2E_PORT=4116 PROTOTYPE_PORT=4117 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images attached.
- The unavailable state's copy follows the design guardrails in plan.md (no promise of a date, no sample content, plain Vietnamese written as Vietnamese) and is listed in the PR for the project lead.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Unavailable state looks like an error and alarms users | Project lead's feedback on the images | Neutral tone and icon; wording reviewed in phase 20 |
| Table on phone loses columns | Horizontal scroll hides data | Keep scroll with a visible edge shadow as in the prototype; no column dropping |
| `app.css` import line conflicts with phase 9 | Merge conflict | Phase 9 adds no CSS import; charts style through tokens in their components |
