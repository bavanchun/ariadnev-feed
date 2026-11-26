---
phase: 18
title: "Phase 18: Installable PWA"
status: completed
priority: P2
effort: 1d
dependencies: [10, 11]
group: E
repo: frontend
branch: feature/installable-pwa
pr_title: "feat(pwa): make the web app installable with an offline fallback"
---

# Phase 18: Installable PWA

## Overview

Make the app installable: web manifest, app icons from the brand mark, a Serwist service worker that precaches the static build, serves a designed offline page when the network is gone, caches public digest pages for offline reading once digests exist, never caches private responses, and offers updates without surprising the reader.

## Context

- Roadmap Stage 3 exit: "The PWA is installable and can read a cached digest offline once one is available."
- Library report: `serwist` and `@serwist/vite` 9.5.15 (peer `vite >= 5`, so Vite 8.3.8 is in range); integration with TanStack Start's multi-environment build is unverified. Decided order (plan.md): try `@serwist/vite` first; if the worker or its precache manifest is missing from the client output, use `serwist` plus `@serwist/build` `injectManifest` in a post-build script; if that also fails, stop and report. No third route.
- Phase 8 `BrandMark` is the icon source; tokens `--bg` and `--brand` give the theme colours.
- SSR app: there is no static HTML shell to precache; navigations use network first with the offline page as fallback.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (Serwist on Vite 8 and TanStack Start; manifest fields), `ak-devops` (Workers asset headers), `ak-frontend-design`, `ak-web-testing`, `ak-security` (cache poisoning and private data), `ak-code-review`, `ak-docs`.

## Packages

| Package | Pin | Licence | Section |
|---|---|---|---|
| `serwist` | 9.5.15 | MIT | dependencies (bundled into the service worker) |
| `@serwist/vite` | 9.5.15 | MIT | devDependencies |

If the fallback is needed, `@serwist/build` at the same version replaces `@serwist/vite` (devDependencies). Lock file conflict rule applies (phase 15 also adds packages).

## Files

Owns: `src/pwa/**` (service worker source, registration, update and install prompts, offline page component), `src/routes/_bare/offline.tsx`, `public/manifest.webmanifest`, `public/icons/**`, `scripts/render-app-icons.mjs`, `vite.config.ts`, one mount line for the registration component in phase 10's providers file, `src/i18n/messages/pwa/**`, `tests/e2e/pwa/**`, `tests/e2e/visual/pwa.visual.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`, `package.json`, `pnpm-lock.yaml`, `README.md`, `AGENTS.md`, `docs/vi/_root/**`.

## Requirements

1. **Manifest**: `name` "AriadnevFeed", `short_name`, `description` (English; the manifest cannot switch language, so the Vietnamese name is not used), `start_url: "/"`, `scope: "/"`, `display: "standalone"`, `background_color` and `theme_color` from the dark tokens, icons 192, 512 and a maskable 512, `id`. Head: `<link rel="manifest">`, `theme-color` metas for dark and light, `apple-touch-icon`.
2. **Icons**: `scripts/render-app-icons.mjs` renders the brand mark SVG to the PNG sizes with Playwright (already a dev dependency) and writes `public/icons/`; the PNGs are committed and the script documented, so no new image tool is needed.
3. **Service worker**: precache hashed client assets and fonts; navigation requests network first with a 3 s timeout, falling back to the precached `/offline` page; runtime cache `digest-pages` for `/digest/*` navigations, network first, at most 14 entries, 14 days, storing only responses the server marks `X-AV-Cacheable: public` (the digest routes add this header when they serve real digests to a request without a session; a page rendered for a signed-in user carries `Cache-Control: private, no-store` from phase 11 and never this header; nothing else sets it yet); never cache responses with `Cache-Control: private` or `no-store`, never cache `/auth/*`, server functions, `/admin/*` or `/account/*`; skip waiting only when the user accepts the update.
   - Changed on 2026-11-26 in frontend PR #64: live-page navigations no longer have the 3 s timeout (the offline page answers only a network error), and `/sign-in`, `/auth/*` and the server-function paths (`/_serverFn`) are left to the server; the 3 s had no recorded reason and showed the offline page to an online user in the middle of sign-in. The `digest-pages` timeout stays.
4. **Registration and prompts**: register after load in production builds only; when a new worker waits, a toast "A new version is ready" with Reload; an "Install app" action in the session menu and the palette when `beforeinstallprompt` fires, and an instructions dialog on iOS Safari; nothing pops up unprompted.
5. **Offline page** (`/offline`, bare layout): the prototype's system screen style with an offline message, Retry and a list of cached digest pages when any exist (read from the cache, real entries only).
6. Going offline while browsing shows a polite toast once; coming back online shows nothing.

Tests: manifest served with the required fields and icons resolve; the service worker registers in the preview build; offline navigation to an uncached page shows `/offline`; a response without `X-AV-Cacheable: public` is not stored; a response with `Cache-Control: private, no-store` is not stored even if a test adds the header; `/auth/*` never hits the cache; update toast appears when a new worker is waiting (two builds or a version bump in the test); visual of `/offline` against the prototype error screen style (region), dark and light; a11y on `/offline`.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/installable-pwa`; ports `E2E_PORT=4136 PROTOTYPE_PORT=4137`.
2. Re-check versions; try `@serwist/vite` with the current build; if the worker or its precache manifest is missing from the client output, switch to the `injectManifest` fallback and record why.
3. Manifest, icons, worker, registration, prompts, offline page; specs; README and AGENTS (icon script, how to test offline) in both languages.

## Todo

- [ ] Packages pinned; integration route chosen with evidence
- [ ] Manifest and icons
- [ ] Service worker with safe caching rules
- [ ] Registration, update and install prompts
- [ ] Offline page
- [ ] Specs green; docs in both languages

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/installable-pwa`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(pwa): make the web app installable with an offline fallback` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/installable-pwa
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
ls dist/client | grep -E '^sw\.js$' && echo "service worker emitted"
E2E_PORT=4136 PROTOTYPE_PORT=4137 pnpm playwright test
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Adjust the `dist/client` path to the build's real client output folder and record it in the README.

## Done criteria (CORE-12)

- All commands pass locally and in CI; Chromium reports the app installable (record the DevTools Application panel check in the PR).
- README, AGENTS and translations updated.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Service worker serves stale HTML after deploy | Old UI after release | Network-first navigations; update toast; versioned precache |
| Private page cached by mistake | Test with a member page finds a cache entry | Allow-list by header only; `ak-security` review of the worker before hand-off |
| Workers asset headers block the worker scope | Registration error | Serve `sw.js` from the site root so its default scope is `/`; `ak-debug` if registration still fails |
