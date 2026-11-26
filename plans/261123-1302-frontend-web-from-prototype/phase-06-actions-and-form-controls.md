---
phase: 6
title: "Phase 6: Actions and form controls"
status: completed
priority: P1
effort: 1.5d
dependencies: [5]
group: C
repo: frontend
branch: feature/ui-actions-and-inputs
pr_title: "feat(ui): add action and form control components"
---

# Phase 6: Actions and form controls

## Overview

Build the owned action and input components on Base UI, styled only with tokens, with the press, hover and toggle feedback from the motion spec. Document each in a `/kit` section that compares one to one with the prototype kit.

## Context

- Prototype: `components.css` section 3 buttons (lines 169-274), section 4 form controls and fields (275-338), section 5 selection controls (339-553); builders in `core.js` (`button`, `iconButton`, `select`, `switch`, `segmented`, `tabs`, `chip`, `field`, `kbd` is phase 8); the chip rule (`core.js:185-189`); focus keys (`core.js:110-121`); kit components section (`kit.js` around line 585).
- [Motion spec](plan.md#motion-spec) rows: hover, press, switch, segmented and tabs indicator.
- Runs in parallel with phases 7, 8, 9, 11. Imports nothing from their folders.
- Phase 5 created `src/components/ui/actions/button-variants.ts`. This phase owns it from now on and builds `Button` and `IconButton` on it. Phase 7 imports `buttonVariants` at the same time, so this phase may add variants or sizes but must not rename or remove an exported one.
- Rules: FE-05 (all labels from messages; component defaults that need text, such as "Clear" on a search input, come from the `ui-inputs` area), FE-06, FE-07.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-styling`, `ak-ui-ux-pro-max` (accessibility review of each control), `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/components/ui/actions/**`, `src/components/ui/inputs/**`, `src/features/kit/sections/actions-*.tsx`, `src/features/kit/sections/inputs-*.tsx`, `src/features/kit/fixtures/actions-*.ts`, `src/features/kit/fixtures/inputs-*.ts`, `src/i18n/messages/ui-inputs/**`, `tests/e2e/visual/kit-actions.visual.spec.ts`, `tests/e2e/a11y/kit-actions.a11y.spec.ts`, `tests/e2e/components/actions-inputs.spec.ts`, new entries in `tests/e2e/visual/tolerances.ts` only for this phase's targets (append-only block marked with the phase's component group name).

No new packages.

## Requirements

Components (one folder each, `index.ts` exports, props typed, `className` merged with `cn`, `ref` forwarded, variants with `cva`):

1. `Button` (built on `buttonVariants`, never a second style definition): variants `primary`, `secondary`, `ghost`, `danger`; sizes `sm`, `md`, `lg` mapped to `--control-h-sm`, `--control-h`, `--control-h-lg`; `iconStart`, `iconEnd` (icon names); `loading` (shows `Spinner`, keeps width, sets `aria-busy`, blocks clicks); renders `<button>` or, through Base UI's `render` prop, a router `Link`.
2. `IconButton`: requires an accessible label prop; square sizes; same variants.
3. `Spinner`: 700 ms linear rotation, static under reduced motion; `role="status"` only when standalone.
4. `Chip`: toggle (`aria-pressed`) and removable variants; one selected style for every colour (cyan wash, cyan hairline, check glyph); `color` paints only the dot; `lang` attribute support.
5. `Switch` (Base UI Switch): knob slides with `--ease-spring` at `--dur-2`.
6. `Segmented` (Base UI ToggleGroup in single mode) and `Tabs` (Base UI Tabs): active indicator slides with Motion `layoutId` at `--dur-2`.
7. `Checkbox`, `CheckboxGroup`, `RadioGroup` (Base UI).
8. `Select` (Base UI Select): trigger styled like the prototype select, popup styled with the layer tokens (glass, `--shadow-3`, `--r-lg`), item check mark, keyboard typeahead.
9. `Field` (Base UI Field): label, hint, error (instant, announced), character counter; `Input`, `Textarea`, `SearchInput` (leading search icon, clear button, optional `kbd` hint slot).
10. Press feedback: buttons, icon buttons, chips and segmented items scale to 0.97 while pressed (`:active` and Base UI pressed state) with `--dur-1` ease-out; hover colour transitions at `--dur-1`; disabled states use `--fg-disabled` and no motion; focus ring from base styles, never animated.
11. Hit targets: at least `--hit-min` (40 px) on touch devices, using padding or an invisible extension, without changing the visual size.

Kit sections `actions-buttons`, `actions-chips`, `inputs-selection` (switch, checkbox, radio, segmented, tabs), `inputs-fields` (field, input, textarea, search, select): reproduce the prototype kit's arrangement and fixture content so the comparison regions match.

Tests:
- Visual: each section, dark and light, desktop and phone, against the prototype `#kit` sub-blocks; tolerance 0.005 for every target (icon boxes are masked by the harness, so icons never raise it). Geometry and style pairs for every control in every variant and size the section shows (root box and label text at least), and for the hover, focus-visible, disabled, selected and invalid states that the prototype kit shows.
- a11y: the sections in both themes.
- Functional (`actions-inputs.spec.ts`): keyboard operation of every control (Space and Enter on buttons, arrows in segmented, tabs and radio, typeahead in select, Escape closes select), `aria-pressed` on chips, loading button blocks a second click, focus returns to the select trigger after closing.
- Reduced motion: switching tabs and toggling a switch start no animation longer than 1 ms (tag `@motion`).
- Motion spec: `expectSpecMotion` on pressing a button, toggling a switch, and moving the segmented and tabs indicator (properties and durations as in the spec rows this phase owns).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-actions-and-inputs`; ports `E2E_PORT=4112 PROTOTYPE_PORT=4113`.
2. Read the prototype CSS sections and builders; list every state (default, hover, pressed, focus, disabled, selected, invalid, loading) per control before writing code.
3. Build components in the order button, icon button, spinner, chip, switch, segmented, tabs, checkbox, radio, select, field and inputs.
4. Kit sections and fixtures; visual, a11y, functional and motion specs; fix differences in markup and CSS, not tolerances.

## Todo

- [ ] State list per control from the prototype
- [ ] Components built with tokens only
- [ ] Press, hover, toggle and indicator motion per spec
- [ ] Kit sections matching the prototype kit
- [ ] Visual (ratio, cells, geometry pairs), a11y, functional, reduced-motion and motion-spec checks green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/ui-actions-and-inputs`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(ui): add action and form control components` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-actions-and-inputs
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4112 PROTOTYPE_PORT=4113 pnpm playwright test
E2E_PORT=4112 PROTOTYPE_PORT=4113 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; PR attaches the side-by-side images.
- No doc change required (the kit documents the components); if a component rule belongs in `docs/design-system.md`, list it in the PR for phase 20.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Base UI markup differs from the prototype DOM and breaks a layout detail | Diff around a control's internals | Style through Base UI's `render` and data attributes; never copy prototype DOM wholesale |
| Motion `layoutId` indicator jumps on SSR hydration | Indicator animates on first paint | Disable layout animation until after mount (`initial={false}`) |
| `tolerances.ts` edited by four parallel phases | Merge conflict | Each phase appends its own block; the git agent resolves by keeping all blocks |
