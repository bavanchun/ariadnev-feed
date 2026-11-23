# Prototype inventory: Depth v2

Source: `frontend/prototypes/depth-v2/` (untracked on 2026-11-23, 28,303 lines). Read on 2026-11-23 by the planner. Line numbers point into the prototype so workers can open the exact spot; they will drift only if the prototype changes, and phase 1 freezes it in git.

The prototype is a hash-routed vanilla JS app (`window.AVApp` in `core.js`). Screens register with `AVApp.register({ id, match, layout, access, titleKey, render })`. Everything below is what the product must reproduce in look and improve in interaction. Sample data (`data.js`, `data-extra.js`, the "realtime mock" and `AVApp.now()` anchored at 2026-11-23 08:30) never ships (CORE-10).

## 1. Files and what they hold

| File | Lines | Holds |
|---|---|---|
| `index.html` | 26 | Loads Google Fonts (Big Shoulders, JetBrains Mono, Plus Jakarta Sans), all CSS, then scripts; `#av-root` |
| `tokens.css` | 379 | The single token source: type, spacing, radius, blur, z-index, motion, layout, dark (default) and light colour sets, derived `color-mix` tokens, reduced-motion overrides |
| `components.css` | 1553 | Twelve sections: base and typography, layout helpers, buttons, form controls, selection controls, badges/avatars/kbd/code/live, cards/tiles/tables/lists/stats/banners/empty/skeleton/progress, layers (menus, popovers, dialogs, sheets, toasts, tooltips), navigation, app shell, palette and system screens and charts, view transitions and motion |
| `kit.css`, `kit.js` | 134, 1354 | The living UI kit route `#kit`: sections themes, colour, type, space (incl. shadows and hero light), motion, icons, components, charts |
| `bento-grid.js` | 620 | Bento engine: drag reorder, corner resize, add, remove, save; 12/8/4 columns; documented API in its header (lines 1-58) |
| `core.js` | 4154 | Router, session, store, theme, motion, shortcuts, i18n, formatting, DOM builders, UI kit builders, command palette, charts, colour policy, system screens; contract in its header (lines 1-206) |
| `screens/landing.js`, `.css` | 1357, 689 | `#welcome` marketing page |
| `screens/auth.js`, `.css` | 1358, 426 | Sign-in, sign-up, check-email, forgot-password, reset-password, onboarding |
| `screens/core.js`, `.css` | 3815, 1047 | Home (bento), rankings, repo, compare, feed, digest, digest-day, search |
| `screens/account.js`, `.css` | 4503, 595 | Saved, collections, collection, import-stars, account, preferences, API keys, AI, privacy, notifications |
| `screens/admin.js`, `.css` | 4715, 777 | Admin overview, sources, moderation, digests, users, ingestion, API, audit |
| `data.js`, `data-extra.js` | 388, 413 | Sample data. Reference only for shapes; never copied |

## 2. Routes

Planned route manifest: `core.js:1839-1872`. Product paths use real URLs instead of hash names. Access values come from the prototype; layout `bare` has no app chrome.

| Prototype | Product path | Layout | Access | Area (lane) | Icon | Data source in product |
|---|---|---|---|---|---|---|
| `welcome` | `/` | bare | any | landing | home | static copy |
| `sign-in` | `/sign-in` | bare | guest-only | auth | log-in | BFF auth (GitHub live after contract; Google and email unavailable) |
| `sign-up` | `/sign-up` | bare | guest-only | auth | user | GitHub sign-in creates the account; email unavailable |
| `check-email` | `/check-email` | bare | any | auth | mail | unavailable (no email sign-in in the backend plan) |
| `forgot-password` | `/forgot-password` | bare | guest-only | auth | lock | unavailable |
| `reset-password` | `/reset-password` | bare | any | auth | lock | unavailable |
| `onboarding` | `/onboarding` | bare | member | auth | sparkles | unavailable (no preferences resource yet) |
| `home` | `/home` | app | member | home | layout-dashboard | bento; tiles live when their source exists (latest news after contract) |
| `rankings` | `/rankings` | app | any | core | trending-up | unavailable (Stage 2) |
| `repo-<slug>` | `/repos/$owner/$name` | app | any | core | git-branch | unavailable (Stage 2) |
| `compare` | `/compare` | app | any | core | chart | unavailable (Stage 2) |
| `feed` | `/feed` | app | any | core | newspaper | feed items list (contract) |
| (feed item) | `/feed/$itemId` | app | any | core | newspaper | feed item detail (contract) |
| `digest` | `/digest` | app | any | core | book-open | unavailable (Stage 8) |
| `digest-<date>` | `/digest/$date` | app | any | core | book-open | unavailable (Stage 8) |
| `search` | `/search` | app | any | core | search | unavailable (Stage 6) |
| `saved` | `/saved` | app | member | account | bookmark | unavailable (Stage 5) |
| `collections` | `/collections` | app | member | account | folder | unavailable (Stage 5) |
| `collection-<id>` | `/collections/$collectionId` | app | member | account | folder | unavailable (Stage 5) |
| `import-stars` | `/import-stars` | app | member | account | github | unavailable (Stage 5) |
| `account` | `/account` | app | member | account | user | current user (contract) |
| `account-prefs` | `/account/preferences` | app | member | account | sliders | device preferences work now (theme, motion, locale, single-key shortcuts) |
| `account-keys` | `/account/api-keys` | app | member | account | key | unavailable (Stage 5) |
| `account-ai` | `/account/ai` | app | member | account | sparkles | unavailable (Stage 6) |
| `account-privacy` | `/account/privacy` | app | member | account | shield | unavailable (Stage 6 consent) |
| `notifications` | `/notifications` | app | member | account | bell | unavailable |
| `admin` | `/admin` | admin | admin | admin | shield | unavailable (Stage 5) |
| `admin-sources` | `/admin/sources` | admin | admin | admin | rss | unavailable |
| `admin-moderation` | `/admin/moderation` | admin | admin | admin | flag | unavailable |
| `admin-users` | `/admin/users` | admin | admin | admin | users | unavailable |
| `admin-digests` | `/admin/digests` | admin | admin | admin | calendar | unavailable |
| `admin-ingestion` | `/admin/ingestion` | admin | admin | admin | activity | unavailable |
| `admin-api` | `/admin/api` | admin | admin | admin | zap | unavailable |
| `admin-audit` | `/admin/audit` | admin | admin | admin | history | unavailable |
| `kit` | `/kit` | app | any | kit | grid | labelled documentation fixtures |
| system | not-found, forbidden, error | bare | any | shell | — | none |

Access rules (`core.js:24-27`): a member route opened as a guest goes to `/sign-in?return=<path>`; an admin route as a non-admin shows 403; unknown paths show 404; a render error shows the error screen with Retry. After sign-in on a guest-only screen, go to `return` or `/home`.

## 3. Navigation

- Primary nav (`core.js:2256-2262`): home (guests see welcome), rankings, feed, digest, search, saved (member), collections (member).
- Admin nav (`core.js:2265-2272`): eight admin entries.
- Account nav (`core.js:2275-2279`): account, preferences, API keys, AI, privacy.
- Shell: glass top bar (`--topbar-h` 56px), sidebar (`--sidebar-w` 248px) collapsible to a rail (`--rail-w` 68px), phone tab bar (`--tabbar-h` 60px), breadcrumbs, notifications bell, avatar menu, theme toggle (circular reveal from the button via View Transitions, `core.js:507-545`), locale switch.
- The prototype "control strip" (role switcher, `--proto-band`, `--z-proto`) is a prototype tool and is not built.

## 4. Command palette and shortcuts (`core.js:61-89`, `147-156`)

- Opens with Cmd/Ctrl+K or `/`. Empty query: Recent (last five routes or commands), main pages, core commands. Typed: pages, repos, news, commands. Flow-internal routes never listed; guest-only routes only to guests.
- `g` then `h/r/f/d/s` navigates; `?` lists shortcuts; single-key shortcuts can be turned off (default on); `pending()` blocks single-key handlers mid-sequence; screen keys (j/k/s, moderation a/h/p/x/u) obey both.
- Product: the "Prototype" palette group is dropped; repos and news results appear only once their contracts exist.

## 5. Component inventory (builders in `core.js`, styles in `components.css`)

Actions and inputs: button (variants primary, secondary, ghost, danger; sizes sm, md, lg; icon start and end; loading spinner), iconButton, select, switch, segmented, tabs, checkbox, radio, chip (toggle and removable; one selected style: cyan wash, cyan hairline and check glyph; `color` paints only the dot), field (label, hint, error, counter), text input, textarea, search input, kbd.

Overlays and feedback: dialog (sm, md, lg, xl; sheet variant; dismissible), confirm, menu (items with icon, kbd, danger tone, disabled, checked, href, separators, headings), popover, tooltip (also `data-tooltip`), toast (tones neutral, pos, neg, warn, info; action; polite region, assertive for neg; hosted inside the topmost open dialog), banner, copy-to-clipboard behaviour (`core.js:122-127`).

Display: badge, avatar (always neutral), stat, delta (true minus U+2212, lime up, rose down, neutral flat), countUp, empty state, skeleton (`lines:n`, `text`, `card`, `list:n`, `table:n`, `chart`, `tile`, `grid:n`), progress (determinate and indeterminate), spinner, liveIndicator (ripple on tick), breadcrumbs, pagination, codeBlock, card, tile (bento tile and fill tiles `--fill-n` with `--on-fill` ink), table, list, heroLight (the single radial light source), brandMark.

Charts (`core.js:174-184`): sparkline, area (multi-series, x labels, y ticks, crosshair with keyboard, tooltip), bars (horizontal and vertical), donut, heatmap, meter. Series colour order `[1, 3, 5, 0]`; series 4 drawn dashed; lime and rose never identify a series.

Focus behaviour (`core.js:110-121`): rebuilding a control keeps focus on its equivalent; closing a layer returns focus to the trigger or the screen h1, never `<body>`; after a route change focus moves to the new h1.

## 6. Colour policy (`core.js:189-203`)

One colour dimension per view. Languages and topics neutral (c-0). Sources: hn cyan (1), release and github violet (5), devto, rss and unknown neutral (0); always show the source name with the colour. Change: lime up, rose down, neutral flat. Avatars neutral. Lime (data-2) and rose (data-4) mean increase/decrease and success/danger only; amber (data-3) means warning. Classes `c-0`…`c-5` set `--cc`, `--cc-text`, `--cc-soft`, `--cc-line`, `--cc-tint`, `--cc-fill`.

## 7. Theming

Dark is the default on bare `:root`; light applies under `data-theme="light"`. The app always pins `data-theme` on `<html>` (stored choice, else dark) and has no system-preference block. `data-theme` on any wrapper scopes a theme (the kit shows both side by side). Derived tokens are recomputed on every themed element.

## 8. Motion

Tokens: `--dur-1` 120 ms (hover, press, small state), `--dur-2` 200 ms (menus, toggles, tooltips), `--dur-3` 320 ms (route change, dialogs, sheets), `--dur-4` 520 ms (theme reveal, count-up, chart entrance); `--ease-out`, `--ease-in-out` (circular reveal), `--ease-in`, `--ease-spring` (small toggles only). Rule: animate transform and opacity only; motion shows state and never decorates. Reduced motion: every duration collapses to 0.01 ms under `prefers-reduced-motion` or `data-motion="reduce"` (the in-app setting).

What animates in the prototype: background, colour and border transitions at `--dur-1` on hover; transform at `--dur-1`/`--dur-2` on press and toggles; spring on switch knobs; menus and tooltips fade and lift at `--dur-2`; route change via View Transitions (`av-main` old fades up 4 px at `--dur-2` ease-in, new rises 8 px at `--dur-3` ease-out, `components.css:1531-1536`); shared-element morph (`AVApp.morph`, `core.js:2044-2053`); theme circular reveal; count-up; chart entrance; live dot ripple; skeleton shimmer; indeterminate progress; admin fresh-row highlight; landing rank bump. Only four `:active` rules exist, which is the weak press feedback the owner wants improved.

## 9. Bento (`bento-grid.js:1-58`, widgets `data.js:176-184`, `screens/core.js:555-599`)

- Columns: 12 at 900 px and wider, 8 below, 4 below 560 px. Layouts stored in 12-column units. On 4 columns a tile is 2 or 4 wide; 2 only when `phoneMinW: 2`. Max height 6 rows; `--bento-row` 88 px minimum, `--bento-gap` 12 px; rows grow with content.
- Edit mode: move handle, resize corner, remove button, add from a hidden-tile list, reset, presets menu (`LOCAL_PRESETS`, `screens/core.js:574`), undo via `setLayout`. Engine buttons carry `data-focus-key` for focus restore. One-column mode lets tiles take content height and hides resize.
- Widgets: pulse (4x2), top-repos (8x4), rising (4x2), latest-news (6x4), releases (6x2), languages (4x2), digest (4x2), vietnamese (4x2), saved (4x3), live (4x4), each with `minW`/`minH`.

## 10. i18n and formatting

- Strings are added per module with `AVApp.i18n.add({ vi, en })`; missing keys render `[[key]]`. Base locale vi. Every string in the prototype has both languages; the product ports the copy into Paraglide catalogues.
- Formatting (`core.js:96-104`): vi-VN and en-US, timezone Asia/Ho_Chi_Minh; compact numbers written out ("38,4 nghìn" / "38.4 thousand"); negative figures use U+2212; relative time; date styles short, medium, long, day, month, time, datetime, weekday.

## 11. States per screen

Every screen in the prototype has loading (skeleton), empty (`ui.empty`, 26 uses across screens), error (system error with Retry) and populated states; lazy areas show a skeleton then the screen. Planned routes not yet registered show the title and "Đang mở trang…" / "Opening the page…" (`core.js:27-30`). The product adds one state the prototype lacks: **unavailable** (the feature's API does not exist yet), designed as a variant of the empty state, with an honest message and no sample content.

## 12. Deviations the product makes on purpose

| Prototype | Product | Why |
|---|---|---|
| Google Fonts CDN | Self-hosted Fontsource packages | No third-party request per visitor, offline PWA, CSP |
| Hash routes | Real paths, SSR | FE-01 |
| Theme and preferences in `localStorage` | Theme, motion and locale in cookies read during SSR; layouts and single-key setting in `localStorage` | No flash of the wrong theme on first paint |
| Page-number pagination | Cursor pagination (next/previous, load more) | API-05 |
| Sample session roles | Session from the BFF and current-user resource | FE-02, FE-03 |
| Simulated SSE | Live indicators render only where a real stream exists | CORE-10 |
| Custom icon paths | Lucide at stroke 1.75 plus owned brand marks | See library selection |
