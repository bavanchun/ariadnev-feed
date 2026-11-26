---
phase: 12
title: "Phase 12: Command palette and shortcuts help"
status: completed
priority: P2
effort: 1d
dependencies: [10]
group: E
repo: frontend
branch: feature/command-palette-and-shortcuts
pr_title: "feat(shell): add the command palette and keyboard shortcuts help"
---

# Phase 12: Command palette and shortcuts help

## Overview

Build the command palette (Base UI Dialog with an inline, always-open Autocomplete) and the `?` shortcuts help dialog on top of the shortcut core and palette control from phase 10.

## Context

- Prototype: palette contract `core.js:147-156`; palette CSS `components.css` section 11 (lines 1333 onward); shortcuts contract `core.js:74-89`.
- Base UI 1.9.0 documents `Autocomplete.Root inline open` with `autoHighlight="always"` for a list rendered inside a dialog, and `Autocomplete.Group` for grouped items (Context7, 2026-11-23).
- Phase 10 provides `src/app/palette-control.ts` (open state), `src/app/shortcuts/` (registry, `Cmd/Ctrl+K`, `/`, `?`, `g` sequences, single-key setting) and the route manifest.
- Screen phases in this group may add `src/features/<area>/commands.ts`; this phase collects them with `import.meta.glob("../*/commands.ts", { eager: true })`.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/features/palette/**`, `src/features/shortcuts-help/**`, `src/i18n/messages/palette/**`, `tests/e2e/palette/**`, `tests/e2e/visual/palette.visual.spec.ts`, `tests/e2e/a11y/palette.a11y.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`. Mounting: the palette and help dialogs render from `src/features/palette/palette-root.tsx`; this phase adds the single line that mounts it in phase 10's providers file (`src/app/layouts/app-providers.tsx` or the file phase 10 names for overlays). No other file under `src/app/` changes.

No new packages.

## Requirements

1. Command model: `{ id, labelKey, keywords (both languages), icon, group, access, run(ctx) }`; core commands here: toggle theme, switch language, toggle reduced motion, toggle single-key shortcuts, open shortcuts help, sign in or sign out (sign out wired in phase 19), go to each page.
2. Groups and order: empty query shows Recent (last five pages or commands, `localStorage` key `av-palette-recent`), Pages (from the manifest, filtered by access, flow-internal routes never listed, guest-only routes only for guests), Commands. Typed query filters all groups with accent-insensitive matching for Vietnamese (`normalize("NFD")` and diacritic removal). Repos and news results are added only when their features are available (phase 19 or later).
3. Keyboard: arrow keys move, Enter runs, Escape closes, focus returns to the trigger or the page `h1`; `Cmd/Ctrl+K` toggles; the list keeps one highlighted item.
4. Look: glass layer, `--z-palette`, input row with search icon and `Esc` kbd, group headings, item icon, label, shortcut hint, empty result state; open and close motion from the dialog rows of the motion spec.
5. Shortcuts help (`?`): dialog listing global and current-screen shortcuts from the registry with their descriptions; shows the single-key switch.

Tests: open with `Cmd/Ctrl+K`, `/` and the top bar button; guest does not see member pages; Vietnamese query without diacritics finds a Vietnamese label; Enter navigates and records Recent; `?` help lists `g f`; single-key off hides single-key hints; visual against the prototype palette (open on `#kit` with an empty query) in dark and light, desktop and phone; a11y with the palette open; reduced motion (`@motion`).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/command-palette-and-shortcuts`; ports `E2E_PORT=4124 PROTOTYPE_PORT=4125`.
2. Command model and collection; palette UI; help dialog; specs.

## Todo

- [ ] Command model and glob collection
- [ ] Palette with groups, Recent and accent-insensitive search
- [ ] Shortcuts help dialog
- [ ] Specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/command-palette-and-shortcuts`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(shell): add the command palette and keyboard shortcuts help` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/command-palette-and-shortcuts
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4124 PROTOTYPE_PORT=4125 pnpm playwright test
E2E_PORT=4124 PROTOTYPE_PORT=4125 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; palette images attached.
- No doc change required.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Inline Autocomplete inside Dialog traps focus twice | Tab leaves the palette or Escape needs two presses | Follow the Base UI dialog example exactly; `ak-debug` before workarounds |
| A screen phase's `commands.ts` lands after this phase | Missing commands | Expected; glob picks them up when they merge |
