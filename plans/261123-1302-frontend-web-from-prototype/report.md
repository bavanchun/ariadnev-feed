# Report: frontend web from the Depth v2 prototype

As first written, the plan had 20 phases in 7 groups, about 28 days of work, closing Stage 1B and the Stage 3 web shell. Full detail is in [plan.md](plan.md), with the [library selection](reports/library-selection.md) and the [prototype inventory](reports/prototype-inventory.md).

| # | Phase | Group | Key deliverable |
|---|---|---|---|
| 1 | Prototype intake | A | `prototypes/depth-v2` committed unchanged; Biome scope approved by the owner |
| 2 | Design system decisions and font licence (workspace) | A | ADR 0022 (stack), ADR 0023 (BFF session store), OFL-1.1 in the library tier |
| 3 | Policy bundle sync | B | Frontend `.policy/` and pinned SHA brought up to date (GIT-06) |
| 4 | Tokens, fonts, theme and locale foundation | B | `tokens.css` parity test, self-hosted fonts, theme and motion set by cookie during SSR, message files per area |
| 5 | UI kit route and fidelity harness | B | `/kit`, Lucide icon map, same-run screenshot comparison with the prototype, axe, reduced-motion project |
| 6-9 | Actions and inputs, overlays and feedback, data display and states, charts | C | Owned Base UI components, the unavailable state, d3-based SVG charts |
| 11 | BFF data layer and session store | C | Server-only API client, availability read from the root links, Durable Object sessions, CSRF |
| 10 | App shell, navigation and route motion | D | Manifest of all 35 routes, layouts, guards, system screens, View Transitions, shortcut core |
| 12-18 | Palette, landing and auth, public core, bento home, account, admin, PWA | E | Every prototype route; bento drag, resize and saved layouts; installable PWA |
| 19 | Contract integration | F | GitHub sign-in through the BFF, current user, live feed, web-to-API journey |
| 20 | Fidelity review, docs and stage closure | G | Owner-reviewed side-by-side report; docs in English and Vietnamese; roadmap updated |

**Libraries (exact pins, licence):**
- **Components and styling:** `@base-ui/react` 1.9.0 (MIT), `class-variance-authority` 0.7.1 (Apache-2.0), `clsx` 2.1.1 and `tailwind-merge` 3.7.1 (MIT).
- **Motion and icons:** `motion` 14.14.0 (MIT) plus the View Transitions API; `lucide-react` 1.77.0 (ISC).
- **Data and interaction:** `@tanstack/react-query` 5.108.x (5.108.2 passes the age gate today) with `@tanstack/react-router-ssr-query` 1.167.3 (MIT); `@dnd-kit/core` 6.3.1, `@dnd-kit/sortable` 10.0.0 and `@dnd-kit/utilities` 3.2.2 (MIT); `d3-shape` 3.2.1 and `d3-scale` 4.0.3 (ISC).
- **Fonts, PWA and sign-in:** Fontsource variable fonts 5.3.0 (OFL-1.1, approved 2026-11-23); `serwist` and `@serwist/vite` 9.5.15 (MIT); `oauth4webapi` 3.8.9 (MIT).
- **Tests:** `@axe-core/playwright` 4.14.0 (MPL-2.0), `pixelmatch` 8.0.0 (ISC), `pngjs` 7.0.0 (MIT).
- **Rejected:** Radix with cmdk, Vaul and Sonner; GSAP (licence); react-grid-layout; Recharts; the Google Fonts CDN; vite-plugin-pwa.

## After the review of 2026-11-23

The senior review changed the plan; [plan.md](plan.md) is the authority. In short:

- Decisions are recorded instead of open: OFL-1.1 approved (ADR 0024), `prototypes/**` outside Biome, Durable Objects for sessions (14 days idle, 30 days absolute, D1 as the fallback), the development sign-in delivered by the backend plan, admin area 403 for everyone until roles exist with its frames checked through the kit, Lucide with masked icon boxes, `/kit` shipped with `noindex`.
- A release phase was added: phase 21 cuts frontend `v0.2.0`. The plan is now 21 phases, about 29.5 days.
- The fidelity harness is stricter: each comparison checks the overall ratio, every 32 px cell, and the geometry and computed style of paired elements. A motion-spec check runs with motion on.
- Motion's layout animation needs the `domMax` feature set; phase 4 loads it asynchronously.
- Buttons in dialogs and menus use one shared style recipe from phase 5, so phases 6 and 7 cannot drift apart.
- The BFF keeps the PKCE verifier and nonce on the server, validates the feed continuation value before use, sets frame, sniffing and referrer headers, and never lets a signed-in page be cached.
- `renovate.json` moves to phase 4, so it is in place before the owner installs the app.

Owner-only actions left: the GitHub OAuth App (a backend plan prerequisite), the Renovate install, and one real GitHub sign-in recorded in phase 20. No phase stalls on them.

**Open risks:**
- The signed-in journey and the signed-in visual project run locally only, because CI has no backend.
- Two integrations are unverified and have a recorded fallback each: `@serwist/vite` with TanStack Start, and Durable Objects under `vite preview`.
- Twenty-five routes ship the unavailable state; their populated designs are built in later stages.
- No nonce-based Content-Security-Policy until Stage 9.

Status: DONE
Summary: The plan has 21 phase files, the library selection and the prototype inventory, with the review's fixes applied; it passes `ak plan validate`. The contract handshake matches the backend plan (`/v1/feed/items`, `/v1/me`, OIDC under `/v1/connect/*`, development sign-in).
Concerns/Blockers: None before phase 19, which needs the backend contract on backend `develop`. The owner's real sign-in gates only the release.
