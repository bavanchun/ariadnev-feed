---
phase: 9
title: "Phase 9: Charts"
status: completed
priority: P2
effort: 1.5d
dependencies: [5]
group: C
repo: frontend
branch: feature/ui-charts
pr_title: "feat(ui): add sparkline, area, bar, donut, heatmap and meter charts"
---

# Phase 9: Charts

## Overview

Rebuild the prototype's six chart types as owned React SVG components, with d3 for scales and paths, the prototype's colour order and dashed neutral series, keyboard crosshair, theme awareness, an entrance that runs once in view, and an accessible text alternative.

## Context

- Prototype: chart contract `core.js:174-184`, implementation around `core.js:3240-3600` (sparkline, area with crosshair, bars, donut, heatmap, meter), chart styles in `components.css` section 11 (lines 1333-1525), kit charts section (`kit.js` around line 629).
- Colour rules: series order `[1, 3, 5, 0]`, series 0 dashed, lime and rose never identify a series; grid `--chart-grid`, axis `--chart-axis`.
- [Motion spec](plan.md#motion-spec): chart entrance `--dur-4` ease-out once in view; crosshair without easing.
- Parallel with 6, 7, 8, 11. Charts need no component from those phases; the tooltip is the chart's own positioned element.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (pins), `ak-frontend-design`, `ak-ui-ux-pro-max` (chart accessibility), `ak-web-testing`, `ak-code-review`.

## Packages

| Package | Pin | Licence | Section |
|---|---|---|---|
| `d3-shape` | 3.2.1 | ISC | dependencies |
| `d3-scale` | 4.0.3 | ISC | dependencies |
| `@types/d3-shape` | 3.2.0 | MIT | devDependencies |
| `@types/d3-scale` | 4.0.9 | MIT | devDependencies |

Check their transitive packages (`d3-path`, `d3-array`, `d3-interpolate`, `d3-format`, `d3-time`, `d3-time-format`, `internmap`, `d3-color`) with `pnpm check:packages`. Phase 11 also changes the lock file in this group; whichever merges second regenerates it.

## Files

Owns: `src/components/charts/**`, `src/features/kit/sections/charts-*.tsx`, `src/features/kit/fixtures/charts-*.ts`, `src/i18n/messages/charts/**`, `tests/unit/charts.test.ts`, `tests/e2e/visual/kit-charts.visual.spec.ts`, `tests/e2e/a11y/kit-charts.a11y.spec.ts`, `tests/e2e/components/charts.spec.ts`, its own block in `tests/e2e/visual/tolerances.ts`, `package.json`, `pnpm-lock.yaml`.

## Requirements

1. Shared: `useChartSize` (ResizeObserver, integer pixels), `seriesColour(index)` following `[1, 3, 5, 0]` with dash for the neutral series, axis and grid parts, number formatting through `src/lib/format`.
2. `Sparkline` (values, width, height, colour, optional fill, label), `AreaChart` (series, x labels, y ticks, `formatY`, `formatValue`, tooltip rows, crosshair, `zeroBased`, fill), `BarChart` (horizontal and vertical, max, format), `Donut` (segments, thickness, centre label), `Heatmap` (start date, values, colour, format; cells reachable by arrow keys), `Meter` (value, max, thresholds, label).
3. Crosshair: pointer and keyboard (focusable plot, Left and Right move the index, Home and End jump), tooltip follows without easing and stays inside the plot.
4. Accessibility: each chart has `role="img"` with a summary label and a visually hidden table of its data (both locales); focusable parts announce the current point.
5. Entrance: lines draw by stroke offset, bars grow from the baseline, donut sweeps, at `--dur-4`, once when the chart first enters the viewport, never on the first server paint above the fold; reduced motion shows the final state.
6. Theme: colours only through tokens, so charts re-theme inside `data-theme` scopes without re-render.
7. SSR: charts render a static SVG on the server at the default size and adjust after hydration without a layout jump (fixed aspect box).

Kit section `charts` with fixtures equal to the prototype kit's chart data.

Tests: unit (`charts.test.ts`: scales, path generation, colour order, dashed neutral series, threshold mapping, heatmap date layout in Asia/Ho_Chi_Minh), visual (dark, light, desktop, phone; start tolerance 0.01 with reason "anti-aliased SVG strokes"), a11y, functional (`charts.spec.ts`: keyboard crosshair moves and announces, tooltip stays in bounds at the plot edges), reduced motion (`@motion`).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-charts`; ports `E2E_PORT=4118 PROTOTYPE_PORT=4119`.
2. Re-check and add packages; `pnpm check:packages`.
3. Shared helpers and unit tests, then each chart, then the kit section and specs.

## Todo

- [ ] Packages pinned and checked
- [ ] Shared chart helpers with unit tests
- [ ] Six chart components
- [ ] Keyboard crosshair and text alternatives
- [ ] Entrance once in view; reduced motion static
- [ ] Kit section and all specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/ui-charts`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(ui): add sparkline, area, bar, donut, heatmap and meter charts` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-charts
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4118 PROTOTYPE_PORT=4119 pnpm playwright test
E2E_PORT=4118 PROTOTYPE_PORT=4119 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images attached.
- No doc change required.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Curve interpolation differs from the prototype's hand-written paths | Line shape diffs | Read the prototype's path code and pick the matching d3 curve (`curveMonotoneX` or linear); do not raise tolerance first |
| Hydration mismatch from measured sizes | React hydration warning | Render the server size, measure after mount, transition without animation |
