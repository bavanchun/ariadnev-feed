---
phase: 15
title: "Phase 15: Bento home dashboard"
status: completed
priority: P1
effort: 3d
dependencies: [9, 10, 11]
group: E
repo: frontend
branch: feature/bento-home-dashboard
pr_title: "feat(home): add the bento dashboard with drag, resize and saved layouts"
---

# Phase 15: Bento home dashboard

## Overview

Build `/home` (member) with a React bento grid equivalent to the prototype engine: drag to reorder, resize from the corner, add, remove, reset, presets and undo, by pointer, touch and keyboard, with screen-reader announcements, Motion layout animation for the reflow, and layouts saved on the device. Tiles whose data source does not exist show the tile-size unavailable state; the latest-news tile goes live in phase 19. Every tile's populated body is built now as a product component, and the whole populated dashboard is added to the kit screens area (plan.md, [Kit screens area](plan.md#kit-screens-area)) with labelled fixtures and compared with the prototype `#home`, tile bodies included.

Checkpoint for a worker short of context: after requirements 1 to 9 with their specs green it may stop with `DONE_WITH_CONCERNS`; a fresh worker adds requirement 10 on the same branch.

## Context

- Prototype: `bento-grid.js` (API and model in lines 1-58; `MAX_H` 6), widget catalogue `data.js:176-184` plus `saved` and `live` (`screens/core.js:555-556`), presets `LOCAL_PRESETS` (`screens/core.js:574-614`), home renderer `screens/core.js:987` (edit toolbar, presets menu around 1007, tile rendering 976), CSS `screens/core.css`.
- Inventory section 9 (column model 12/8/4 at 900 px and 560 px, layouts stored in 12-column units, `phoneMinW`, one-column fit, `--bento-row` 88 px, `--bento-gap` 12 px).
- [Motion spec](plan.md#motion-spec) bento rows. dnd-kit chosen over react-grid-layout because the prototype model is ordered spans, not x/y placement (library report).
- Saved layouts: no API exists, so layouts persist in `localStorage` (key `av-home-layout:v1`, scoped by user id once sessions exist). Contract handshake lists server-side layout storage as not expected now.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (pins; dnd-kit sortable grid strategies, keyboard coordinates getter, announcements), `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Packages

| Package | Pin | Licence |
|---|---|---|
| `@dnd-kit/core` | 6.3.1 | MIT |
| `@dnd-kit/sortable` | 10.0.0 | MIT |
| `@dnd-kit/utilities` | 3.2.2 | MIT |

`dependencies`; the lock file conflict rule applies (phase 18 also adds packages in this group).

## Files

Owns: `src/routes/_app/home.tsx`, `src/components/bento/**` (engine), `src/features/home/**` (catalogue, presets, tiles, tile bodies, toolbar, persistence, `commands.ts`, `kit-screens/`), `tests/e2e/visual/home-screen.visual.spec.ts`, `src/features/kit/sections/bento-*.tsx`, `src/features/kit/fixtures/bento-*.ts`, `src/i18n/messages/home/**`, `tests/unit/bento-*.test.ts`, `tests/e2e/home/**`, `tests/e2e/visual/home.visual.spec.ts`, `tests/e2e/a11y/home.a11y.spec.ts`, `tests/e2e/signed-in/home.visual.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`, `package.json`, `pnpm-lock.yaml`.

## Requirements

1. **Model** (pure, unit tested): layout `[{ id, w, h }]` in 12-column units; catalogue entries `{ id, w, h, minW, minH, phoneMinW? }`; `toColumns(layout, cols)` for 12, 8 and 4 columns (on 4 columns width 2 only with `phoneMinW: 2`, else 4); clamp to `minW`, `minH`, `MAX_H` 6; add, remove, move, resize, reset, apply preset; validation and migration of stored layouts (unknown ids dropped, missing ids hidden, bad sizes clamped); presets equal to `LOCAL_PRESETS`.
2. **Grid**: CSS grid with `grid-template-columns: repeat(cols, 1fr)`, `grid-auto-rows: minmax(var(--bento-row), auto)`, `gap: var(--bento-gap)`, columns from container width (ResizeObserver) at 900 and 560 px; one-column mode below 560 px when every tile is full width: tiles take content height and resize is hidden.
3. **Edit mode** toggle in the page header: shows move handles, resize corners, remove buttons (fade in at `--dur-2`); Done leaves edit mode; Escape leaves edit mode.
4. **Drag** (dnd-kit sortable, pointer, touch and keyboard sensors): lifted tile scales 1.02 with `--shadow-3`; reorder on drag over; neighbours reflow with Motion `layout` at `--dur-3`; drop settles; announcements in both locales ("Picked up tile Latest news. Position 3 of 8.", and so on).
5. **Resize**: corner handle by pointer (snaps to whole columns and rows) and keyboard (focused handle: arrows change span by one, Shift+arrows by two; announces the new size); span change animates through layout.
6. **Add and remove**: remove fades and scales to 0.96 at `--dur-2`, then reflow; a toast offers Undo (phase 7 toast). Add opens a popover listing hidden tiles. Reset and presets menu as in the prototype, each with Undo.
7. **Persistence**: save after every edit to `localStorage` (`av-home-layout:v1`; key gains `:<userId>` once phase 19 provides it); reading is guarded (private mode, bad JSON); the first server render uses the default layout and the stored layout applies after hydration without animation.
8. **Tiles**: catalogue ids `pulse`, `top-repos`, `rising`, `latest-news`, `releases`, `languages`, `digest`, `vietnamese`, `saved`, `live`; each tile has a title, an icon and a body in a `FeatureScreen` whose `unavailable` is the tile-size `UnavailableState` and whose `render` is the tile's populated body (requirement 10); `latest-news` uses the `feed` feature, whose source phase 19 adds, so it goes live without a tile change. Focus is restored to the equivalent control after edits (move, remove, resize buttons keyed by tile id).
9. Kit section `bento` showing the grid with labelled fixture tiles in the prototype's default layout, in view mode and edit mode, for the engine's visual comparison.
10. **Populated tile bodies and the `home` kit entry.** A view model per tile in `src/features/home/model.ts` and its populated body as the prototype draws it at every size it allows: pulse (stat with delta and sparkline), top repositories (ranked rows), rising (rows with deltas), latest news (feed rows), releases (release rows), languages (bars), digest (today's digest summary), Vietnamese (news in Vietnamese), saved (saved rows), live (the live list as a static snapshot; the ripple runs only where a real stream exists, so the entry shows it without ticking). Bodies adapt to their span (the prototype's compact and full variants) and to the phone column. The `home` kit entry renders the whole dashboard (page header, edit toolbar, the default layout, every tile populated) with fixtures reproducing the prototype's sample data, in view and edit mode.

Tests:
- Unit: the whole model, including column mapping, clamping, presets and migration.
- e2e: `/home` redirects guests to sign-in. In the kit bento: pointer drag reorders; keyboard pick up, move, drop reorders with announcements; keyboard resize; remove then Undo; reset and preset with Undo; reload keeps the layout; phone viewport uses 4 columns and one-column fit.
- Visual: kit `bento` in view and edit mode against the prototype `#home` grid (member role set in the prototype), tile bodies masked on both sides with the reason "the engine section shows frames only; bodies are compared in the home kit entry"; desktop, tablet and phone; dark and light.
- Kit screen (`home-screen.visual.spec.ts`): the `home` entry through `compareKitScreen` against the prototype `#home` with the member role, tile bodies compared (not masked), in view and edit mode, desktop, tablet and phone, dark and light; geometry and style pairs for each tile body variant at each span it has in the default layout and the presets; one comparison per preset layout on desktop.
- Signed-in visual (`tests/e2e/signed-in/home.visual.spec.ts`, runs only in the `signed-in-visual` project): `/home` against the prototype `#home`.
- a11y: kit bento and the `home` entry in both modes, both themes.
- Unit: each tile renders its unavailable body without the feature and its populated body when a test registers a source and the recorded root carries the link.
- Reduced motion (`@motion`): edits apply with no animation longer than 1 ms.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/bento-home-dashboard`; ports `E2E_PORT=4130 PROTOTYPE_PORT=4131`.
2. Re-check and add packages; `pnpm check:packages`.
3. Model and unit tests first; then grid, edit mode, drag, resize, add and remove, persistence, tiles; then the route and kit section; then specs (checkpoint).
4. Tile view models and populated bodies, the `home` kit entry and fixtures, its specs.

## Todo

- [ ] Packages pinned and checked
- [ ] Pure layout model with unit tests
- [ ] Grid with 12/8/4 columns and one-column fit
- [ ] Edit mode, drag, resize, add, remove, reset, presets, undo
- [ ] Announcements and focus restore
- [ ] Device persistence
- [ ] Tiles with unavailable states through `FeatureScreen`; latest-news on the `feed` feature
- [ ] Populated tile bodies at every span and the `home` kit entry with labelled fixtures, compared with bodies included
- [ ] Kit section; all specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/bento-home-dashboard`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(home): add the bento dashboard with drag, resize and saved layouts` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/bento-home-dashboard
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4130 PROTOTYPE_PORT=4131 pnpm playwright test
E2E_PORT=4130 PROTOTYPE_PORT=4131 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; a short screen recording (Playwright video) of drag, resize and keyboard editing attached to the PR, plus the side-by-side images.
- No README change; the storage key is listed for phase 20's design-system doc.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| dnd-kit sortable strategies assume equal-size items | Wrong drop targets with mixed spans | Reorder in `onDragOver` with the model's `move` and let Motion animate; use `closestCenter` collision; `ak-debug` with a recorded trace |
| dnd-kit transforms fight Motion layout | Jitter during drag | Apply dnd-kit transform only to the dragged tile; others animate through Motion layout |
| Keyboard grid navigation for sortable | Arrow keys move in list order only | Custom `coordinateGetter` for grid rows and columns, unit tested |
| `@dnd-kit/core` 6.x is old but stable | No release since 2024-12 | Recorded in the library report; revisit when `@dnd-kit/react` reaches 1.0 |
