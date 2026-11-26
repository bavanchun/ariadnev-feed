---
phase: 7
title: "Phase 7: Overlays and feedback"
status: completed
priority: P1
effort: 1.5d
dependencies: [5]
group: C
repo: frontend
branch: feature/ui-overlays-and-feedback
pr_title: "feat(ui): add dialog, sheet, menu, popover, tooltip and toast components"
---

# Phase 7: Overlays and feedback

## Overview

Build the layer components on Base UI with the prototype's glass look, the focus rules (return to the trigger, else the screen heading, never `<body>`), toast hosting inside the topmost dialog, and the enter and exit motion from the spec.

## Context

- Prototype: `components.css` section 8 layers (lines 883-1089) and the layer parts of section 12; `core.js` contract for `toast`, `keepFocus`, `copy`, `dialog`, `confirm`, `menu`, `popover`, `tooltip` (lines 105-140); kit demos in `kit.js` components section.
- [Motion spec](plan.md#motion-spec) rows: menu, popover, tooltip, dialog, sheet, toast, copy.
- Base UI animates with `data-starting-style` and `data-ending-style`; use CSS transitions on those attributes with token durations (no Motion needed here).
- Parallel with 6, 8, 9, 11. Imports nothing from their folders, with one exception: buttons inside layers are plain `<button>`s styled with `buttonVariants` from `src/components/ui/actions/button-variants.ts` (created in phase 5). This phase never defines its own button style and never edits that file.
- Rules: FE-05, FE-07; WCAG 2.2 focus not obscured, dialog semantics.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-styling`, `ak-ui-ux-pro-max`, `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/components/ui/overlays/**`, `src/components/ui/feedback/**`, `src/features/kit/sections/overlays-*.tsx`, `src/features/kit/fixtures/overlays-*.ts`, `src/i18n/messages/ui-overlays/**`, `tests/e2e/visual/kit-overlays.visual.spec.ts`, `tests/e2e/a11y/kit-overlays.a11y.spec.ts`, `tests/e2e/components/overlays.spec.ts`, its own block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. `LayerHost`: context that tracks open modal layers; menus, popovers, tooltips and toasts portal into the topmost open dialog or sheet (Base UI `Portal` `container`), so they stay clickable and announced while a modal is open.
2. `Dialog`: sizes `sm`, `md`, `lg`, `xl`; title, description, body, actions; dismissible flag; `--backdrop` and `--blur-*` on the backdrop; panel opacity and scale 0.98 to 1 at `--dur-3` in, `--dur-2` out. `useConfirm()` returns `Promise<boolean>` with tone `danger` support.
3. `Sheet`: Base UI Drawer; bottom sheet below 768 px, side sheet above when requested; swipe to dismiss; same tokens.
4. `Menu`: items with icon, `kbd` hint, danger tone, disabled, checked, link items, separators, group headings; typeahead; submenus not needed.
5. `Popover` and `Tooltip`: Tooltip also wired to a `data-tooltip`-like `tooltip` prop helper for icon buttons; shared delay group; never the only way to reach information.
6. `Toast`: Base UI Toast manager; tones `neutral`, `pos`, `neg`, `warn`, `info`; optional action; default duration from the prototype; `neg` uses high priority (assertive), others polite; stack with reflow; swipe dismiss; pause on hover and focus. `toast()` imperative API through a provider.
7. `Banner`: inline tones with icon, title, text and optional action; not a live region unless asked.
8. `useCopy()` and `CopyButton`: writes to the clipboard; on success the icon swaps to a check with a small spring and reverts after 1.6 s, plus a polite toast; on failure a warning toast and the source text is selected (or shown selectable in the toast), exactly as `core.js:122-127` describes.
9. Focus: every layer returns focus to its trigger; if the trigger is gone, to the current screen's `h1` (`finalFocus` function); never `<body>`.
10. Exit animations run before unmount; under reduced motion layers appear and disappear instantly.

Kit sections `overlays-layers` (dialog, sheet, menu, popover, tooltip open in place for screenshots with a `defaultOpen` fixture flag) and `overlays-feedback` (toast stack, banners, copy). Comparisons clip each open layer against the prototype kit's open demos.

Tests: visual (dark, light, desktop, phone; geometry and style pairs for each open layer's panel, title, body text and action buttons), motion spec (`expectSpecMotion` on opening and closing a dialog, a menu and a toast), a11y with layers open, functional (`overlays.spec.ts`: Escape and backdrop close, focus trap, focus return including the removed-trigger case, toast inside an open dialog is clickable, assertive region used for `neg`, copy fallback when clipboard permission is denied), reduced motion (`@motion`).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-overlays-and-feedback`; ports `E2E_PORT=4114 PROTOTYPE_PORT=4115`.
2. `LayerHost`, then Dialog and Sheet, then Menu, Popover, Tooltip, then Toast, Banner and copy.
3. Kit sections, specs; fix markup before tolerances.

## Todo

- [ ] Layer host and portal container rule
- [ ] Dialog, confirm, sheet
- [ ] Menu, popover, tooltip
- [ ] Toasts, banners, copy
- [ ] Focus return rules
- [ ] Kit sections and all specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/ui-overlays-and-feedback`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(ui): add dialog, sheet, menu, popover, tooltip and toast components` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-overlays-and-feedback
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4114 PROTOTYPE_PORT=4115 pnpm playwright test
E2E_PORT=4114 PROTOTYPE_PORT=4115 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images attached.
- No doc change required beyond notes for phase 20.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Glass blur renders differently in headless Chromium | Diff inside blurred areas only | Compare with blur on both sides (same engine); if still noisy, report to the project lead with the images before any tolerance change |
| Portal into the dialog breaks Base UI focus trap | Toast action unreachable by keyboard | `ak-debug`; Base UI documents nested portals; never disable the focus trap |
| Clipboard API blocked in tests | Permission errors | Grant `clipboard-read`/`clipboard-write` in the success test; deny in the fallback test |
