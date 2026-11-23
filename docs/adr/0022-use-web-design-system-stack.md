# 0022 Use the web design system stack

## Status

Accepted on 2026-11-23, approved by the project lead under the owner's delegated authority.

## Context

The owner designed the interactive prototype `frontend/prototypes/depth-v2/` and selected it as the design direction. Its look (layout, spacing, alignment, typography, colour, tokens) is approved, so the product must match it. Its interaction design was only a study, so the product raises it with purposeful motion and feedback. The web application needs a component layer, motion, icons, data fetching, charts, fonts, a service worker, an OIDC client and test tooling that serve that goal under the licence tiers of ADR 0004 and the toolchain of ADR 0015.

## Decision

1. **Design direction and tokens.** Depth v2 is the selected direction. The values in its `tokens.css` are the single token source (FE-06). They are carried into `src/styles/tokens.css` and exposed to Tailwind 4 through `@theme`. A parity test guards drift.
2. **Component layer.** Base UI primitives plus owned components in `src/components/ui/`, styled only with tokens (shadcn-style ownership, no generated shadcn theme, no pre-styled component library). The rest of the stack is in the table below.
3. **Motion.** Motion shows state and never decorates. Only `transform` and `opacity` move; colour, border and shadow may cross-fade. CSS transitions handle hover, press and simple state. Motion handles layout, presence and gestures. The View Transitions API handles route changes and the theme reveal. Durations and easings come only from the tokens (`--dur-1` 120 ms, `--dur-2` 200 ms, `--dur-3` 320 ms, `--dur-4` 520 ms; `--ease-out`, `--ease-in`, `--ease-in-out`, `--ease-spring`). Never animated: the first server-rendered paint, focus rings, error and validation messages, width, height, top or left directly, scroll position, parallax and decorative loops. Under `prefers-reduced-motion: reduce` or the in-app setting every duration collapses to 0.01 ms, view transitions are skipped and loops show a static state (FE-07).
4. **Fidelity.** Product screens are compared with the prototype in the same Playwright run with per-target tolerances. Each target passes three checks: the overall mismatch ratio, every 32 px cell, and geometry and style pairs. Raising a tolerance needs the approval of the project lead, who holds the owner's delegated authority in this stage (TEST-02).
5. **Biome scope (exception to a check, CORE-13).** `prototypes/` stays outside Biome's lint and format scope, like generated code, because it is a frozen reference that must not be edited. The import boundary (FE-08) stays enforced. Approved by the project lead under the owner's delegated authority, 2026-11-23.
6. **`/kit`.** The design system documentation route ships in every build with `noindex` and a "sample content" banner, with labelled fixtures, because the fidelity suite runs against the production build.
7. **Icons.** Lucide at stroke 1.75 plus owned brand marks. Icon boxes are masked in section comparisons; a glyph that reads differently from the prototype's is redrawn as an owned SVG on the prototype's geometry.

Versions and licences were checked against the npm registry on 2026-11-23. Implementation work takes the newest release that passes the repository's release-age gate and records any difference from this table.

| Need | Package | Version | Licence | Rejected alternative |
|---|---|---|---|---|
| Accessible primitives, command palette (Autocomplete), toasts, drawers | `@base-ui/react` | 1.9.0 | MIT | `radix-ui` with `cmdk`, `vaul` and `sonner`: two overlay stacks |
| Variant classes | `class-variance-authority` | 0.7.1 | Apache-2.0 | Hand-written variant maps |
| Class joining | `clsx` | 2.1.1 | MIT | Template strings |
| Class conflict merge | `tailwind-merge` | 3.7.1 | MIT | No merge |
| Motion | `motion` | 14.14.0 | MIT | GSAP: its licence is not OSI and is in neither tier |
| Route and theme transitions | View Transitions API | browser | none | Motion for route transitions |
| Icons | `lucide-react` | 1.77.0 | ISC | Phosphor, Tabler |
| Server state | `@tanstack/react-query` | 5.108.2 | MIT | Router loaders only |
| Router and Query SSR | `@tanstack/react-router-ssr-query` | 1.167.3 | MIT | Manual dehydrate and hydrate |
| Bento drag | `@dnd-kit/core`, `@dnd-kit/sortable`, `@dnd-kit/utilities` | 6.3.1, 10.0.0, 3.2.2 | MIT | `react-grid-layout`: a different layout model and weak keyboard access |
| Charts | `d3-shape`, `d3-scale` under owned SVG components | 3.2.1, 4.0.3 | ISC | Recharts, visx |
| Fonts | `@fontsource-variable/plus-jakarta-sans`, `@fontsource-variable/jetbrains-mono`, `@fontsource-variable/big-shoulders` | 5.3.0 each | OFL-1.1 (ADR 0024) | Google Fonts CDN |
| Service worker | `serwist`, `@serwist/vite` | 9.5.15 each | MIT | `vite-plugin-pwa` |
| OIDC client for the BFF | `oauth4webapi` | 3.8.9 | MIT | `arctic` |
| Accessibility tests | `@axe-core/playwright` | 4.14.0 | MPL-2.0 | Lighthouse CI |
| Visual comparison | `pixelmatch`, `pngjs` | 8.0.0, 7.0.0 | ISC, MIT | Playwright `toHaveScreenshot` with committed per-OS baselines |

## Consequences

The product has one component family, one token source and one motion vocabulary, so a screen that matches the prototype stays matching. Owned components cost maintenance that a pre-styled library would carry. The fidelity suite needs the prototype served beside the product, which adds a test-only static server. Excluding `prototypes/` from Biome means the prototype is never reformatted; it must be reviewed by diff, not by lint. Two choices remain unverified until implemented: `@serwist/vite` with TanStack Start's multi-environment build, and the Router view-transition option under SSR hydration. Each has a recorded fallback in the plan that implements it.

## Rejected alternatives

- Radix with cmdk, Vaul and Sonner. It needs three more libraries for the palette, drawer and toasts, so two overlay stacks.
- GSAP. Its licence is not OSI approved and is in neither tier.
- Phosphor and Tabler. Different glyph geometry from the prototype's Lucide names and stroke.
- `react-grid-layout`. Its x/y placement with compaction differs from the prototype's ordered spans.
- Recharts and visx. Their default look and DOM are hard to bring to the prototype's bespoke SVG charts.
- The Google Fonts CDN. A third-party request on every visit; it breaks the offline PWA.
- `vite-plugin-pwa`. It is built on Workbox, whose maintenance has slowed.
- Committed per-OS screenshot baselines. They compare the product with itself, not with the prototype.

## Sources

- [ADR 0004 Apply two licence tiers](0004-apply-two-licence-tiers.md)
- [ADR 0014 Use TanStack Start on Workers as a BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0015 Use the frontend toolchain](0015-use-frontend-toolchain.md)
- [ADR 0024 Allow OFL-1.1 for font packages](0024-allow-ofl-for-font-packages.md)
- [Frontend rules](../rules/frontend.md)
