---
phase: 5
title: "Phase 5: UI kit route and fidelity harness"
status: completed
priority: P1
effort: 2.25d
dependencies: [4]
group: B
repo: frontend
branch: feature/ui-kit-and-fidelity-harness
pr_title: "feat(kit): add the UI kit route and prototype fidelity checks"
---

# Phase 5: UI kit route and fidelity harness

## Overview

Create the `/kit` documentation route with its foundation sections (themes, colour, type, space, motion, icons) and the test harness every later UI phase uses: a static server for the prototype, a same-run screenshot comparison with per-target tolerances, axe checks and the reduced-motion project. Also add the icon component, the shared button style recipe and the shared component-layer packages, so the four group C phases add no package and no second button style.

Checkpoint for a worker short of context: after step 4 (icon, button recipe, kit route and foundation sections) it may stop with `DONE_WITH_CONCERNS`; a fresh worker continues with the harness on the same branch.

## Context

- Prototype: `kit.js` (section builder lines 43-60, motion section 276-318, icons 320-330, section list 641-660), `kit.css`, `core.js` icon registry (lines 553-680), boot keys (lines 4080-4100: `av-v2-locale`, `av-v2-theme`, `av-v2-motion`, session keys), prototype control strip (`.proto`, lines 2313-2590).
- Plan sections: [Visual fidelity approach](plan.md#visual-fidelity-approach), [Coordination rules](plan.md#coordination-rules) (ports), [Motion spec](plan.md#motion-spec).
- Existing Playwright config: one `chromium` project, `webServer` = `pnpm build && pnpm preview` on 4173, `reuseExistingServer: false`, `testDir: ./tests/e2e`.
- Rules: FE-05, FE-06, FE-07, FE-08 (tests may serve the prototype as files; `src/` never imports it), TEST-02, CORE-10 (kit fixtures are documentation, labelled).

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker`, `ak-web-testing`, `ak-test`, `ak-frontend-design`, `ak-ui-styling`, `ak-tanstack`, `ak-code-review`, `ak-docs`.

## Packages

| Package | Pin | Licence | Section |
|---|---|---|---|
| `@base-ui/react` | 1.9.0 | MIT | dependencies |
| `class-variance-authority` | 0.7.1 | Apache-2.0 | dependencies |
| `lucide-react` | 1.77.0 | ISC | dependencies |
| `@axe-core/playwright` | 4.14.0 | MPL-2.0 | devDependencies |
| `pixelmatch` | 8.0.0 | ISC | devDependencies |
| `pngjs` | 7.0.0 | MIT | devDependencies |

Add a types package only if one of these lacks types, checked with `ak-docs-seeker`.

## Files

Owns: `.gitignore` (one line), `src/routes/kit.tsx`, `src/features/kit/**` (layout, section registry, fixtures folder, foundation sections), `src/components/icon/**`, `src/components/ui/actions/button-variants.ts` (created here, then owned by phase 6), `src/i18n/messages/kit/**`, `scripts/serve-prototype.mjs`, `playwright.config.ts`, `tests/e2e/support/**`, `tests/e2e/visual/tolerances.ts`, `tests/e2e/visual/kit-foundation.visual.spec.ts`, `tests/e2e/a11y/kit.a11y.spec.ts`, `tests/e2e/motion/**`, `docs/design-system.md`, `docs/vi/design-system.md`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**`.

## Requirements

### Icon component

1. `src/components/icon/icon.tsx`: `<Icon name size={18} title? className?>` rendering the Lucide component for `name` with `strokeWidth={1.75}`, `absoluteStrokeWidth` off, round caps and joins, `aria-hidden` unless `title` is given (then `role="img"` and `aria-label`). Names are the prototype's names; `icon-names.ts` maps each to a Lucide component. Nine prototype names have no Lucide twin and map as: `chart` to `ChartColumn`, `more` to `Ellipsis`, `sort` to `ArrowUpDown`, `drag` to `GripVertical`, `resize` to `MoveDiagonal2`, `refresh` to `RefreshCw`, `language` to `Languages`, `github` and `google` to owned brand marks in `brand-marks.tsx` drawn from GitHub's and Google's published brand assets (check their usage guidelines; the GitHub mark uses a 16 grid as in the prototype). The `dot` icon is an owned 24-grid circle. Unknown names fail the type check (union type), not at runtime. Every rendered icon carries `data-icon="<name>"` so the harness can mask icon boxes.
1a. **Icons that read differently.** Compare every mapped Lucide glyph with the prototype's own path side by side (the `icons` kit section shows both in the PR images). Where the Lucide glyph is a different drawing rather than the same drawing with small path differences, add an owned SVG in `src/components/icon/owned/` redrawn on the prototype's 24 grid and stroke, and map the name to it. List the redrawn names in the PR for the project lead.
1b. **Button style recipe.** `src/components/ui/actions/button-variants.ts` exports `buttonVariants` (`cva`): variants `primary`, `secondary`, `ghost`, `danger`; sizes `sm`, `md`, `lg` on `--control-h-sm`, `--control-h`, `--control-h-lg`; hover, focus-visible, disabled and the pressed state (scale 0.97 at `--dur-1`), ported from the prototype's button CSS (`components.css` lines 169-274) with tokens only. Phase 6 builds `Button` on it; phase 7, which runs beside phase 6, applies it to the buttons inside dialogs and menus. One recipe, so the two can never drift apart.

### Kit route

2. `/kit`: page heading, intro, a sticky section nav (like `kit-nav`), and a "Sample content" banner explaining that every value on the page is documentation fixture, not product data. `noindex` meta. Strings in the `kit` area.
3. Sections are files in `src/features/kit/sections/` each exporting `{ id, order, titleKey, descKey?, Section }`; the route collects them with `import.meta.glob("./sections/*.tsx", { eager: true })` and sorts by `order`, so later phases add a section by adding a file. Each section renders `<section id="kit-<id>" aria-labelledby>` like the prototype so the harness can clip the same region on both sides.
4. Foundation sections matching the prototype kit one to one: `themes` (dark and light panels side by side using `data-theme` scopes), `colour` (surfaces, lines, text tiers, brand, data palette with soft, line, tint and fill, semantic, the colour policy note), `type` (families and the scale with Vietnamese sample text from the prototype kit), `space` (spacing, radius, shadows, hero light), `motion` (durations and curves with the replay control and the reduced-motion banner), `icons` (every icon name with its label). Fixtures live in `src/features/kit/fixtures/` and reproduce the prototype kit's demo content.

### Harness

5. `scripts/serve-prototype.mjs`: Node built-ins only; serves `prototypes/depth-v2/` read-only on `PROTOTYPE_PORT`; refuses paths outside that folder; logs nothing else.
6. `playwright.config.ts`: ports from `E2E_PORT` (default 4173) and `PROTOTYPE_PORT` (default 4174); two `webServer` entries (product: `pnpm build && pnpm exec vite preview --port $E2E_PORT --strictPort`; prototype: `node scripts/serve-prototype.mjs`), both `reuseExistingServer: false`; projects `chromium` (functional, visual, a11y), `reduced-motion` (`reducedMotion: "reduce"`, runs `tests/e2e/motion/**` and every spec tagged `@motion`), and `signed-in-visual` (matches `tests/e2e/signed-in/**`, uses `storageState` from `E2E_MEMBER_STATE` or `E2E_ADMIN_STATE`, and is excluded from the default run with `grep`/`testIgnore` so `pnpm playwright test` never needs a session; run it with `--project=signed-in-visual`). Phase 19 adds the setup project that signs in through the backend's development sign-in and writes the member state; `E2E_ADMIN_STATE` stays unused until roles exist (Stage 5). Add `.auth/` to `.gitignore` as the suggested place for storage-state files outside version control.
7. `tests/e2e/support/prototype.ts`: opens a prototype route with theme, locale and motion set before load through `addInitScript` (keys `av-v2-theme`, `av-v2-locale`, `av-v2-motion`; member or admin role through the prototype's session keys when a screen needs it), routes `fonts.googleapis.com` and `fonts.gstatic.com` to a CSS and the same Fontsource `woff2` files the product serves, hides `.proto` with injected CSS, waits for fonts (`document.fonts.ready`) and for the route's h1.
8. `tests/e2e/support/compare.ts`: `compareWithPrototype({ page, productPath, prototypeHash, region, viewport, theme, locale, target })` screenshots both sides with `animations: "disabled"` and `caret: "hide"`, clips to the region (a selector present on both sides, or a rectangle), diffs with `pixelmatch` (`threshold: 0.1`, `includeAA: false`), attaches prototype, product and diff PNGs to the test report, and fails when (1) the overall mismatch ratio exceeds `tolerances[target]`, or (2) any 32 px cell of the region has more than 25 % mismatched pixels and is not masked (this catches a wrong control that is too small to move the overall ratio). Size mismatch fails with both sizes printed. Icon boxes are masked automatically on both sides (`[data-icon]` in the product, the prototype's icon element selector, read from `core.js`), with the reason "Lucide geometry"; a target can turn that off, and `kit-icons` does. Option `mask: { product: string[], prototype: string[] }` masks regions that hold data on one side only (for example bento tile bodies), with the same flat colour on both sides; every mask carries a reason string in the spec.
8a. `tests/e2e/support/geometry.ts`: `expectSameGeometry({ pairs })` takes element pairs (prototype selector, product selector) and asserts that the bounding boxes agree within 1 px relative to the compared region and that the computed `font-family`, `font-size`, `font-weight`, `line-height`, `letter-spacing`, `color`, `background-color`, `border-radius`, `padding` and `gap` are equal. It reports every differing property with both values. `compareWithPrototype` accepts `pairs` and runs it in the same test.
9. `tests/e2e/visual/tolerances.ts`: a typed record `target -> { maxRatio, reason }`. Start values: every target 0.005; only `kit-icons` 0.015 with reason "Lucide geometry differs from the prototype's hand-drawn paths". A header comment states that raising a value needs the project lead's approval in the PR, and that a section must not raise its value for icons because icon boxes are masked.
10. `tests/e2e/support/axe.ts`: runs axe with tags `wcag2a, wcag2aa, wcag21a, wcag21aa, wcag22aa` and fails on any violation; no rule disabled.
11. `tests/e2e/support/motion.ts`: helper asserting no animation longer than 1 ms is running (`document.getAnimations()`) and that no view transition started. A second helper, `expectSpecMotion(locator, action)`, runs with motion on: it performs the action, reads `getAnimations()` on the subtree while it runs, and fails when an animated property is outside `transform`, `opacity`, `clip-path`, colours, `box-shadow` and `border-color`, or when a duration is not one of the four duration tokens (the waiting loops are passed in as exceptions). UI phases use it to prove their rows of the motion spec.
12. Specs: `kit-foundation.visual.spec.ts` (each foundation section, dark and light, desktop and phone, locale vi; `type` and `themes` also in en; geometry pairs for the type scale rows, the colour swatches and the spacing samples); `kit.a11y.spec.ts` (whole `/kit`, both themes); `tests/e2e/motion/kit.motion.spec.ts` (reduced motion: replay does not animate; theme toggle does not start a view transition).

### Docs

13. `docs/design-system.md` (and `docs/vi/design-system.md`): where tokens live and the parity test; the component layer rules (Base UI underneath, owned components, tokens only, no stock Tailwind palette); the motion spec (copy the table from plan.md and keep it in sync); the fidelity process (the three checks, how to add a comparison and its geometry pairs, icon masking, how tolerances work, who approves raising them); the design guardrails from plan.md; how to add a kit section.
14. README, AGENTS and translations: new commands (`E2E_PORT`, `PROTOTYPE_PORT`, how to run only visual or a11y specs, where reports and diff images land).

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-kit-and-fidelity-harness`; this phase uses `E2E_PORT=4110 PROTOTYPE_PORT=4111`.
2. Re-check and add the packages; `pnpm check:packages`.
3. Icon component, mapping, owned redraws and brand marks; type test that every prototype icon name resolves. Then the button style recipe.
4. Kit route, registry, fixtures and the six foundation sections, styled with tokens.
5. Prototype server, Playwright config, support helpers (compare with the cell check and icon masking, geometry, axe, both motion helpers).
6. Visual, a11y and motion specs; tune markup (not tolerances) until the comparisons pass. Open the attached diff images and fix real differences in spacing, type or colour first.
7. Docs.

## Todo

- [ ] Packages pinned and checked
- [ ] Icon component with mapping, owned redraws and brand marks
- [ ] Button style recipe
- [ ] `/kit` with glob-registered sections and labelled fixtures
- [ ] Six foundation sections
- [ ] Prototype server, config with ports, compare (ratio, cells, icon masks), geometry, axe and motion helpers
- [ ] Visual, a11y and reduced-motion specs green
- [ ] Design system doc and README/AGENTS in both languages

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/ui-kit-and-fidelity-harness`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(kit): add the UI kit route and prototype fidelity checks` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/ui-kit-and-fidelity-harness
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4110 PROTOTYPE_PORT=4111 pnpm playwright test
E2E_PORT=4110 PROTOTYPE_PORT=4111 pnpm playwright test tests/e2e/visual tests/e2e/a11y
E2E_PORT=4110 PROTOTYPE_PORT=4111 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
lsof -i :4110 -i :4111 || echo "ports free"
```

## Done criteria (CORE-12)

- All commands pass locally and in CI (the `e2e` job runs the new specs without a workflow change).
- The PR attaches one side-by-side image per foundation section in dark and light for the project lead's first look, including the icon grid and the list of redrawn icons.
- A deliberate one-off check, then reverted: changing one button padding by 2 px makes the cell check or the geometry check fail. Record it in the PR; it proves the harness can see a small difference.
- Docs updated in both languages.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Font rendering still differs between sides | Text-only diffs across every section | Check that the prototype's font requests are routed (count routed requests in the test); fix the shim before touching tolerances |
| Sub-pixel layout differences from fractional widths | Thin diff lines at edges | Compare at integer device scale factor 1; clip to the section box rounded to whole pixels |
| CI Linux renders differently from macOS | Passes locally, fails in CI | Both sides render on the same machine; if CI still fails, `ak-debug` with the attached diffs before any change |
| Two web servers slow CI | e2e job time grows | Acceptable; report the time in the PR |
