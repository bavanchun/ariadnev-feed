# Library selection for the web frontend

Checked on 2026-11-23 against the npm registry (`npm view <pkg> version license time peerDependencies`), Context7 (Base UI 1.9.0 docs, inlang message-format docs) and the package tarballs where noted. The installed stack is React 19.3.1, TanStack Start 1.169.7, Router 1.170.46, Vite 8.3.8, Tailwind 4.3.5, TypeScript 7.0.2, pnpm 12.21.0.

Rules applied: CORE-01 and DEP-01 (packages reachable from `dependencies` need a library-tier licence; dev tools need a standalone-tier licence), CORE-09 (exact pins, read current docs first), and the existing pnpm minimum release age (README: Orval 8.49.0 was refused while under a day old). Each worker re-checks the version with `ak-docs-seeker` before pinning, records any difference in the PR, and takes the newest release that passes the age gate. A version below is the pin to use unless that check finds a newer one.

## Chosen

| Need | Package | Version | Licence | Tier | Why (one line) | Rejected alternative |
|---|---|---|---|---|---|---|
| Accessible primitives | `@base-ui/react` | 1.9.0 | MIT | library | One maintained headless family that already has Dialog, Drawer, Menu, Popover, Tooltip, Toast, Select, Tabs, Switch, Autocomplete and more, styled entirely by our tokens | `radix-ui` 1.8.1: needs cmdk, Vaul and Sonner on top for palette, drawer and toasts, so two overlay stacks |
| Variant classes | `class-variance-authority` | 0.7.1 | Apache-2.0 | library | Typed variants for the owned shadcn-style component layer | Hand-written variant maps: drift across components |
| Class joining | `clsx` | 2.1.1 | MIT | library | Conditional classes; already a dependency of cva | Template strings: unreadable with many states |
| Class conflict merge | `tailwind-merge` | 3.7.1 | MIT | library | Lets callers override a component's classes safely; configured for our custom token scales | No merge: caller overrides silently lose to component classes |
| Motion | `motion` (import `motion/react`) | 14.14.0 | MIT | library | Layout animations for bento reflow and lists, `AnimatePresence` for exits, gestures for press feedback, `MotionConfig reducedMotion="user"`; `LazyMotion` with `domMax` loaded asynchronously keeps the first bundle small (layout animation and drag are in `domMax`, not in `domAnimation`) | GSAP 3.15.1: "Standard no charge" licence is not OSI and not in either tier; CSS only: no layout or exit animation |
| Route and theme transitions | View Transitions API (browser) | — | — | — | Route cross-fade and the theme circular reveal exactly as the prototype does them, through TanStack Router's view-transition option; no dependency | Motion for route transitions: exit animations across SSR route trees are fragile |
| Icons | `lucide-react` | 1.77.0 | ISC | library | Prototype icon names are Lucide names and its stroke style (24 grid, round caps and joins) matches at `strokeWidth` 1.75; 2,393 icons, tree-shaken | Phosphor 2.1.10 (last release 2025-05, different geometry); Tabler 3.52.0 (geometric, reads heavier at small sizes) |
| Brand marks | Owned SVG components | — | — | — | Lucide 1.x has no GitHub or Google marks; draw them from each company's published brand guidelines | `simple-icons` (CC0): one icon set for two marks is waste |
| Server state | `@tanstack/react-query` | 5.108.2 (5.108.3 was published 2026-11-22 20:09 UTC and is under the age gate at plan time) | MIT | library | Caching, `useInfiniteQuery` for cursor pages, SSR dehydration; the TanStack standard | Router loaders only: no cache across routes, no infinite queries |
| Router and Query SSR | `@tanstack/react-router-ssr-query` | 1.167.3 | MIT | library | Streams dehydrated queries through TanStack Start; peer `@tanstack/react-router >= 1.170.33` is satisfied by 1.170.46 | Manual dehydrate and hydrate: duplicated framework glue |
| Bento drag | `@dnd-kit/core`, `@dnd-kit/sortable`, `@dnd-kit/utilities` | 6.3.1, 10.0.0, 3.2.2 | MIT | library | Keyboard and screen-reader sorting with announcements, works with our ordered-span CSS grid model; Motion animates the reflow | `react-grid-layout` 2.3.0: x/y placement with compaction is a different model from the prototype's ordered spans, and its keyboard access is weak; `@dnd-kit/react` 0.5.3: pre-1.0 |
| Command palette | Base UI `Autocomplete` (inline, always open) in `Dialog` | (in `@base-ui/react`) | MIT | library | Base UI 1.9.0 documents inline Autocomplete with `autoHighlight="always"` for a list rendered in a dialog, plus grouped items | `cmdk` 1.1.1: pulls Radix Dialog, a second primitive family |
| Toasts | Base UI `Toast` | (in `@base-ui/react`) | MIT | library | Headless, priority for assertive announcements, can be hosted inside the topmost dialog as the prototype requires | `sonner` 2.0.8: its own visual language and a separate overlay stack |
| Sheets and drawers | Base UI `Drawer` | (in `@base-ui/react`) | MIT | library | Same primitive family as Dialog | `vaul` 1.1.2: no release since 2024-12, Radix based |
| Charts | `d3-shape`, `d3-scale` with owned SVG components | 3.2.1, 4.0.3 | ISC | library | The prototype's charts are bespoke SVG (crosshair with keyboard, dashed neutral series, colour order); d3 gives the maths, we own the look | Recharts 3.11.0: default look and DOM are hard to bring to the prototype; visx 4.0.0: many packages and the rendering is still ours |
| Fonts | `@fontsource-variable/plus-jakarta-sans`, `@fontsource-variable/jetbrains-mono`, `@fontsource-variable/big-shoulders` | 5.3.0 each | OFL-1.1 | library (approved 2026-11-23, ADR 0024) | Self-hosted variable fonts with Vietnamese subsets (checked in the tarballs); same families and axes as the prototype | Google Fonts CDN: a third-party request on every visit, breaks offline PWA and a strict CSP |
| Service worker | `serwist`, `@serwist/vite` | 9.5.15, 9.5.15 | MIT | library (`serwist`), standalone (`@serwist/vite`, dev) | Maintained successor of Workbox with precache and runtime strategies | `vite-plugin-pwa` 2.0.0: built on Workbox, whose maintenance has slowed |
| OAuth client (BFF) | `oauth4webapi` | 3.8.9 | MIT | library | Spec-complete OAuth 2 and OIDC client on Web Crypto: discovery, PKCE S256, ID token validation, refresh; runs on Workers without `nodejs_compat` | `arctic` 3.7.0: provider-oriented and thinner on OIDC validation |
| Accessibility tests | `@axe-core/playwright` | 4.14.0 | MPL-2.0 | standalone (dev) | axe rules inside the existing Playwright runs | Lighthouse CI: slower, coarse |
| Visual comparison | `pixelmatch`, `pngjs` | 8.0.0, 7.0.0 | ISC, MIT | standalone (dev) | Compares the product screenshot with the prototype screenshot taken in the same run, so no OS-specific baselines are committed | Playwright `toHaveScreenshot`: needs committed baselines per OS and compares product with itself, not with the prototype |

Not added, on purpose:

- A form library. The only working forms before the contract lands are device preferences, which apply on change. TanStack Form 1.33.5 (MIT) is the candidate when the first HAL-FORMS write template arrives; it is decided in that later plan.
- A date library. `Intl` covers the prototype's formats (vi-VN, en-US, Asia/Ho_Chi_Minh, compact numbers, relative time). Base UI's optional `date-fns` peer is not needed because no date picker is used.
- An animation library besides Motion, a second icon set, or a CSS-in-JS library.

## Licence notes

1. **OFL-1.1 is not in the library tier** (`.policy/licences-allowed.txt`). Fonts are shipped to the browser, so putting the packages in `devDependencies` to fall under the standalone tier would hide a real distribution. The project lead approved `OFL-1.1` for the library tier under the owner's delegated authority on 2026-11-23; phase 2 adds it with a comment limiting the reason to font packages and records it in ADR 0024, then follows GIT-06.
2. `@axe-core/playwright` is MPL-2.0, already in both tiers.
3. `class-variance-authority` is Apache-2.0, in both tiers.
4. Transitive licences are checked by `pnpm check:packages` in each phase that adds a package; an unknown or denied identifier stops the phase (AGENT-03).

## Review check, 2026-11-23

The senior review checked every pin in the table against the npm registry: each version exists and carries the licence stated here. `@tanstack/react-query` 5.108.3 (2026-11-22) and `lucide-react` 1.78.0 (2026-11-23) are newer and were inside the release-age gate that day. Peer ranges fit the installed stack (`@serwist/vite` needs `vite >= 5`; `@tanstack/react-router-ssr-query` needs router `>= 1.170.33` and query `>= 5.102.0`; Base UI's `date-fns` peers are optional). `@dnd-kit/core` 6.3.1 dates from 2024-12-05; `@dnd-kit/react` is at 0.5.3 (2026-10-31) and still before 1.0, so the choice stands, with the bento engine kept behind a pure layout model.

## Verification still owed by workers

| Claim | Phase | How |
|---|---|---|
| `@serwist/vite` works with TanStack Start's multi-environment Vite build on Workers [UNVERIFIED] | 18 | Build and check that `sw.js` and its precache manifest land in the client output; fallback: `serwist` plus `@serwist/build` `injectManifest` in a post-build script |
| TanStack Router's view-transition option drives the route cross-fade under SSR hydration [UNVERIFIED] | 10 | `ak-tanstack` and Context7; fallback: call `document.startViewTransition` around `router.navigate` in a navigation wrapper |
| Durable Objects bind and run under `vite preview` with `@cloudflare/vite-plugin` 1.70.1 [UNVERIFIED] | 11 | Start preview, create and read a session; fallback recorded in ADR 0023 options |
| `tailwind-merge` 3.7.1 needs `extendTailwindMerge` for the custom `text-*`, `rounded-*` and `shadow-*` scales | 4 | Unit test that `cn("text-sm", "text-md")` keeps `text-md` |
