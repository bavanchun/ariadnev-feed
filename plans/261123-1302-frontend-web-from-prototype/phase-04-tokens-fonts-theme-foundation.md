---
phase: 4
title: "Phase 4: Tokens, fonts, theme and locale foundation"
status: completed
priority: P1
effort: 2d
dependencies: [1, 3]
group: B
repo: frontend
branch: feature/design-tokens-and-theme
pr_title: "feat(design): add the Depth v2 tokens, fonts, theme and motion preferences"
---

# Phase 4: Tokens, fonts, theme and locale foundation

## Overview

Make the prototype's tokens the product's single token source, self-host its three font families, render the right theme and motion preference on the first server paint, split the message catalogues by area for parallel work, and add the formatting helpers every screen uses. Nothing visible beyond the status page yet; everything later builds on this. The phase also adds `renovate.json`, so the repo is ready before the owner installs the Renovate app.

Checkpoint for a worker short of context: after step 5 (tokens, Tailwind mapping and fonts with their tests green) it may stop with `DONE_WITH_CONCERNS`; a fresh worker continues from step 6 on the same branch.

## Context

- Prototype sources: `prototypes/depth-v2/tokens.css` (all 379 lines), `components.css` section 1 (base, browser surfaces, typography, lines 21-129), `core.js` theme (lines 507-545), motion (`AVApp.motion`), formatting contract (lines 96-104), boot (lines 4080-4100).
- Inventory: [reports/prototype-inventory.md](reports/prototype-inventory.md) sections 7, 8, 10, 12. Motion rules: [plan.md#motion-spec](plan.md#motion-spec).
- Rules: FE-01, FE-05, FE-06, FE-07, CORE-09, CORE-10, DEP-01.
- Existing: Tailwind 4.3.5 via `@tailwindcss/vite`, `src/styles/app.css` is `@import "tailwindcss";`, Paraglide 3.2.2 with strategy cookie, preferredLanguage, baseLocale; `project.inlang/settings.json` has a single `pathPattern`.
- Paraglide's message-format plugin accepts an array of `pathPattern`s and merges them on import (inlang docs, checked 2026-11-23); a duplicated key silently takes the last file's value, so a test must forbid duplicates.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (pins; Tailwind 4 `@theme` and `@theme inline` rules; Fontsource variable axes), `ak-ui-styling`, `ak-frontend-design`, `ak-tanstack` (reading cookies during SSR in the root route), `ak-web-testing`, `ak-code-review`, `ak-docs`.

## Packages

| Package | Pin | Licence |
|---|---|---|
| `@fontsource-variable/plus-jakarta-sans` | 5.3.0 | OFL-1.1 (approved; in the allow list after phases 2 and 3) |
| `@fontsource-variable/jetbrains-mono` | 5.3.0 | OFL-1.1 |
| `@fontsource-variable/big-shoulders` | 5.3.0 | OFL-1.1 |
| `motion` | 14.14.0 | MIT |
| `clsx` | 2.1.1 | MIT |
| `tailwind-merge` | 3.7.1 | MIT |

All in `dependencies`. All six pins existed on npm with these licences on 2026-11-23. Re-check each with `ak-docs-seeker` and `npm view`; take the newest version that passes pnpm's release-age gate and record differences in the PR.

## Files

Owns: `src/styles/**` (`tokens.css`, `fonts.css`, `theme.css` for the Tailwind mapping, `base.css`, `app.css`), `src/lib/theme/**`, `src/lib/motion/**`, `src/lib/cn.ts`, `src/lib/format/**`, `src/i18n/messages/**` (new structure; `common` area content), `project.inlang/settings.json`, `src/routes/__root.tsx`, `src/routes/index.tsx` (key renames only), `tests/unit/tokens.test.ts`, `tests/unit/motion-tokens.test.ts`, `tests/unit/no-raw-colours.test.ts`, `tests/unit/no-arbitrary-values.test.ts`, `renovate.json`, `tests/unit/messages.test.ts`, `tests/unit/format.test.ts`, `tests/unit/cn.test.ts`, `tests/e2e/theme.spec.ts`, `package.json`, `pnpm-lock.yaml`, `vite.config.ts` (only if the font files need an asset rule), `README.md`, `AGENTS.md`, `docs/vi/_root/README.md`, `docs/vi/_root/AGENTS.md`.

## Requirements

### Tokens

1. `src/styles/tokens.css` declares every custom property from the prototype with the same name, the same value and the same selector scope: theme-independent block on `:root`; gutter media queries; dark set on `:root, [data-theme="dark"]`; light set on `:root[data-theme="light"], [data-theme="light"]`; derived `color-mix` block on `:root, [data-theme]`; reduced-motion collapse under `@media (prefers-reduced-motion: reduce)` and `:root[data-motion="reduce"]`. Drop only the prototype-tool tokens `--z-proto` and `--proto-band`. Write the file in product style with its own comments; do not copy the prototype file.
2. `tests/unit/tokens.test.ts` parses both files (the prototype read as text from `prototypes/depth-v2/tokens.css`) into `{selector, property} -> value` maps and asserts equality, except the two dropped tokens. This is the FE-06 drift check.
3. `tests/unit/no-raw-colours.test.ts` scans `src/**/*.{ts,tsx,css}` except `src/styles/tokens.css`, `src/styles/fonts.css` and generated folders, and fails on hex colours, `rgb(`, `rgba(`, `hsl(`, `oklch(` and `color-mix(` literals.
3a. `tests/unit/no-arbitrary-values.test.ts` scans class strings in `src/**/*.{ts,tsx}` and `@apply` lines in `src/**/*.css` and fails on a Tailwind arbitrary value (`-[...]`) unless the bracket holds only a token reference or a `calc()` over token references, such as `w-[var(--sidebar-w)]`. A raw `p-[13px]` is how a design drifts from its tokens one class at a time; this test stops it.

### Tailwind mapping

4. `src/styles/theme.css` resets Tailwind's default theme (`@theme { --*: initial; }`) so no stock palette, radius or shadow scale exists, then maps the tokens into Tailwind namespaces with `@theme inline` so utilities read the live variables and theme scopes work: colours (`bg`, `surface-1..4`, `line-1..3`, `line-strong`, `fg`, `fg-2`, `fg-3`, `fg-disabled`, `brand*`, `on-brand`, `data-0..5` and their `-text`, `-soft`, `-line`, `tint-0..5`, `fill-0..5`, `on-fill`, `pos`, `neg`, `warn`, `info`, `danger*`, `focus`, `overlay-hover`, `overlay-press`, `glass-bg`, `glass-line`, `backdrop`), text sizes `kbd, xs, sm, md, base, lg, xl, 2xl..6xl` with their paired line heights, font weights, radii, shadows `1..4`, blur, durations `1..4`, easings, spacing base `--spacing: var(--sp-1)`, z-index layers. No Tailwind variable may reference itself; where a token name already sits in a Tailwind namespace (for example `--font-sans`), declare it once and let Tailwind read it without redeclaring.
5. `src/lib/cn.ts` exports `cn()` built from `clsx` and `extendTailwindMerge` configured for the custom scales; `tests/unit/cn.test.ts` proves `cn("text-sm", "text-md") === "text-md"` and the same for radius and shadow.

### Fonts

6. `src/styles/fonts.css` declares `@font-face` rules with the exact family names the tokens use (`"Plus Jakarta Sans"`, `"JetBrains Mono"`, `"Big Shoulders"`), pointing at the Fontsource variable `woff2` files for the latin, latin-ext and vietnamese subsets with their `unicode-range`s, weight ranges 400-800, 400-700 and 600-900, Big Shoulders with its `opsz` axis (10-72), `font-display: swap`. Preload the latin and vietnamese files of Plus Jakarta Sans from the root route head.
7. No request to Google Fonts or any other third party remains.

### Theme, motion and locale preferences

8. `src/lib/theme/`: theme stored in cookie `av-theme` (`dark` or `light`, default `dark`; `Path=/`, `SameSite=Lax`, one year, not `HttpOnly` so the client can change it). The root route reads the cookie during SSR and renders `<html data-theme>`; no theme flash on first paint. `setTheme(next, originElement?)` updates the attribute and the cookie and runs the circular reveal from the origin with the View Transitions API exactly as the prototype (`clip-path` circle, `--dur-4`, `--ease-in-out`), skipping it when motion is reduced or the API is missing.
9. `src/lib/motion/`: preference cookie `av-motion` (`auto` or `reduce`) rendered as `data-motion="reduce"` on `<html>` during SSR. `MotionProvider` wraps the app in `LazyMotion` (strict) and `MotionConfig` whose `reducedMotion` is `"always"` when the cookie says reduce and `"user"` otherwise. The feature set is `domMax`, loaded asynchronously (`features={() => import("./features").then((m) => m.default)}` with `features.ts` re-exporting `domMax`): the indicators in phase 6, the appended lists in phase 8 and the bento in phase 15 use layout animation and drag, which `domAnimation` does not contain, and with `domAnimation` those animations would silently not run. The async load keeps the feature code out of the first bundle; nothing animates on the first paint anyway. Confirm the two feature sets' contents in the Motion docs before writing this. `tokens.ts` exports durations in ms and easings as cubic-bezier arrays; `tests/unit/motion-tokens.test.ts` asserts they equal the CSS token values.
10. Locale: keep the Paraglide cookie strategy; add `lang` on `<html>` (exists) and `dir="ltr"`.

### Messages

11. Split catalogues into `src/i18n/messages/<area>/{locale}.json` for the areas `common, kit, ui-inputs, ui-overlays, ui-display, charts, palette, landing, auth, core, home, account, admin, pwa`, and list every pattern in `project.inlang/settings.json`. Empty areas hold `{}` (valid empty catalogues, filled by their phase).
12. Keys are snake_case and start with their area prefix (`common_`, `kit_`, `ui_inputs_`, ...). Rename the existing status keys to `common_*` and update `src/routes/index.tsx` and the e2e assertions only where key names appear (text stays the same).
13. `tests/unit/messages.test.ts`: every key exists in both locales, no key appears in two files, every key carries its file's prefix, no value is empty.

### Formatting

14. `src/lib/format/`: `number`, `compact` (vi "38,4 nghìn", en "38.4 thousand", scale written out), `percent({ digits, signed })`, `signed` (true minus U+2212 in both locales), `relative`, `date(style)` with styles `short, medium, long, day, month, time, datetime, weekday`, all with `timeZone: "Asia/Ho_Chi_Minh"` and the current Paraglide locale. `tests/unit/format.test.ts` covers each in both locales, including negatives and zero.

### Renovate configuration

14a. `renovate.json` with exactly `{"$schema": "https://docs.renovatebot.com/renovate-schema.json", "extends": ["local>bavanchun/ariadnev-feed//renovate/default.json"]}` (use the preset reference syntax the backend plan's phase 9 verified; ask the orchestrator for it if that phase has not merged). The file does nothing until the owner installs the Renovate app. It must be on `develop` before that install: a repo with the app and no configuration gets an onboarding PR on a `renovate/configure` branch, which the branch-name check rejects.

### Base styles

15. `src/styles/base.css`: page background and text, `::selection`, scrollbars, `:focus-visible` ring with `--focus` (2 px, offset 2 px, no animation), typography utilities matching the prototype's `t-*` classes (`t-display`, `t-h1`..`t-h4`, `t-lead`, `t-body`, `t-secondary`, `t-caption`, `t-mono`, `t-num` with tabular numbers) declared with `@utility`, and the hero light utility. Values only through tokens.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/design-tokens-and-theme` on `feature/design-tokens-and-theme`.
2. Re-check package versions; add the six packages with exact pins; run `pnpm check:packages`.
3. Write `tokens.css` and the parity test first; make it pass.
4. Write `theme.css`, `cn.ts` and its test; build and inspect the generated CSS for self-references.
5. Write `fonts.css`; confirm in the built output that only local font URLs exist (`grep -r "fonts.g" dist` returns nothing).
6. Theme and motion cookies, SSR attributes in `__root.tsx`, `MotionProvider` with the async `domMax` features, `setTheme` with the reveal. Prove layout animation works with a small unit or e2e check (an element with `layout` animates its position after the features load).
7. Message split, settings, key renames, messages test.
8. Formatting helpers and tests.
9. Base styles; restyle nothing else.
10. `tests/e2e/theme.spec.ts`: server HTML has `data-theme="dark"` by default and `light` with the cookie; `data-motion="reduce"` with the cookie; computed `--dur-3` is `0.01ms` under reduced motion; no request leaves `localhost` while loading `/`.
11. `renovate.json`; README and AGENTS (and translations): token source and parity test, the arbitrary-value rule, fonts, cookies `av-theme` and `av-motion`, message areas and the key prefix rule.

## Todo

- [ ] Packages pinned and checked
- [ ] Tokens, parity test, raw-colour and arbitrary-value tests
- [ ] `renovate.json` extending the workspace preset
- [ ] Tailwind mapping without default theme; `cn` with tests
- [ ] Self-hosted fonts with Vietnamese subsets
- [ ] Theme and motion cookies rendered on the server; reveal; motion provider with `domMax` loaded asynchronously
- [ ] Message areas, prefixes and tests
- [ ] Formatting helpers and tests
- [ ] Base styles and typography utilities
- [ ] e2e theme and network checks
- [ ] Docs in both languages

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/design-tokens-and-theme`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(design): add the Depth v2 tokens, fonts, theme and motion preferences` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/design-tokens-and-theme
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
grep -rE "fonts\.(googleapis|gstatic)\.com" dist && echo "third-party font found" || echo "fonts local"
pnpm playwright test
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI.
- Changing any value in `src/styles/tokens.css` makes `tokens.test.ts` fail (try once, revert).
- README, AGENTS and their Vietnamese translations updated; parity check green.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Tailwind `@theme inline` cannot map a token without a self-reference | Built CSS shows `--x: var(--x)` or a utility resolves to nothing | Use a distinct Tailwind-side name for that token (documented in `theme.css`), never a copied value |
| Fontsource files lack a subset or the `opsz` axis | Missing file in the package | Stop and report; do not mix in another font source |
| Paraglide fails on an empty area file | Compile error | Give each area one real key that names the area in both languages (`<area>_area_name`, used later by the kit and breadcrumbs); never placeholder text |
| Cookie read during SSR differs on Workers | Theme wrong under `vite preview` | Use TanStack Start's request cookie helper inside a server function or the root `beforeLoad`; `ak-debug` before changing approach |
