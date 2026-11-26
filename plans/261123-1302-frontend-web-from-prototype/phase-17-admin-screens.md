---
phase: 17
title: "Phase 17: Admin screens"
status: completed
priority: P3
effort: 3d
dependencies: [9, 10, 11]
group: E
repo: frontend
branch: feature/admin-screens
pr_title: "feat(admin): add the admin area screens"
---

# Phase 17: Admin screens

## Overview

Build the eight admin routes in the admin layout from phase 10, guarded by the `admin` role from the current user. Each product route shows the prototype's page header and frame with the unavailable state; the admin data features arrive in Stage 5. The populated design of all eight screens is built now as product components and added to the kit screens area (plan.md, [Kit screens area](plan.md#kit-screens-area)) with labelled fixtures, compared with the prototype's admin routes in the default suite.

Checkpoint for a worker short of context: after requirements 1 to 4 with their specs green it may stop with `DONE_WITH_CONCERNS`; a fresh worker adds requirement 5 on the same branch.

## Context

- Prototype: `screens/admin.js` route table (lines 4695-4712) and renderers (`renderOverview`, `renderSources`, `renderModeration`, `renderDigests`, `renderUsers`, `renderIngestion`, `renderApi`, `renderAudit`), `screens/admin.css`, admin nav `core.js:2265-2272`, moderation keys a, h, p, x, u.
- Access (decided in plan.md): admin role from the current user. The first contract (C4) has no roles, so every account gets 403 until Stage 5 adds roles; guests go to sign-in (phase 10). There is no allow-list and no development override in product code. The screens are still built now so the area is ready.
- Because nobody can open the routes yet, each admin screen's populated design is a kit entry compared with the prototype in the default suite. The `signed-in-visual` admin spec is written now and first runs when an admin account can exist (Stage 5).

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-tanstack`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `tests/e2e/visual/admin-screens.visual.spec.ts`, `tests/e2e/a11y/admin-screens.a11y.spec.ts`, `src/routes/_admin/admin.tsx`, `src/routes/_admin/admin.sources.tsx`, `src/routes/_admin/admin.moderation.tsx`, `src/routes/_admin/admin.users.tsx`, `src/routes/_admin/admin.digests.tsx`, `src/routes/_admin/admin.ingestion.tsx`, `src/routes/_admin/admin.api.tsx`, `src/routes/_admin/admin.audit.tsx`, `src/features/admin/**` (including `commands.ts` and `kit-screens/`), `src/i18n/messages/admin/**`, `tests/e2e/admin/**`, `tests/e2e/signed-in/admin.visual.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. Eight routes with the prototype's page headers, descriptions and toolbar frames (filters, tabs, search) rendered disabled with reasons, and a `FeatureScreen` whose `unavailable` is the `UnavailableState` (page size) naming the feature and whose `render` is the populated component (requirement 5); no sample rows and no simulated live ticks on any product route.
2. Moderation keys (a, h, p, x, u) are bound by the populated moderation component through `useScreenShortcut`, so they work in its kit entry and on the route once moderation has a source; while the route shows the unavailable state they are not bound and the help dialog does not list them.
3. Palette commands (admin pages) in `src/features/admin/commands.ts`, access `admin`, so only admins see them.
3a. Each route file renders a screen component from `src/features/admin/` (page header, toolbar, `FeatureScreen`) and nothing else. The kit entries render the same components with the `admin` layout frame; the guard is not involved, because the kit shows components and does not open admin routes.
4. Every admin response is marked uncacheable (`Cache-Control: private, no-store`) through the route's headers, so the service worker (phase 18) and any edge cache never store it.
5. **Populated screens and kit entries.** A view model per screen in `src/features/admin/model.ts`, the populated components, and one kit entry per screen (`admin`, `admin-sources`, `admin-moderation`, `admin-users`, `admin-digests`, `admin-ingestion`, `admin-api`, `admin-audit`) with fixtures reproducing the prototype's sample data:
   - Overview: stat row with deltas, the activity and ingestion charts, the attention list.
   - Sources: the source table with kind (colour policy), status, last fetch and health, filters, and the source sheet opened from a row.
   - Moderation: the queue with source dots, the selected item panel, the keys a, h, p, x, u and the fresh-row highlight shown as its settled state.
   - Users: the user table with roles, status and last seen, search and role filter, the user sheet.
   - Digests: digest runs by day with state and the digest preview.
   - Ingestion: lag, queue depth, consumer rate and error rate stats with their charts and the recent runs table (a static snapshot; nothing ticks).
   - API: usage chart, top clients table, error breakdown.
   - Audit: the audit log table with actor, action, target and time, and its filters.
   Handler props for every write; in the kit they change nothing.

Tests: guest redirected to sign-in with `return`; a signed-in member without the role gets the 403 screen (unit test on the guard with a session summary whose `roles` is empty; the end-to-end case joins the signed-in suite in phase 19); the `Cache-Control` header on admin routes; default-suite visual and axe for the eight kit entries through `compareKitScreen` against the prototype's admin routes (admin role set in the prototype; whole screen region, nothing clipped for data; geometry and style pairs for each page header, table row, stat, chart frame, sheet and control variant; dark, light, desktop, phone), axe on each entry and on the sheets opened from them in both themes; behaviour on the `admin-moderation` entry: the keys act on the selected item and move the selection, and they do nothing while focus is in a field; each route renders its populated component when a test registers a source and the recorded root carries the link; signed-in visual for all eight routes against the prototype with the admin role (dark, light, desktop, phone) plus axe, in `tests/e2e/signed-in/admin.visual.spec.ts`.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/admin-screens`; ports `E2E_PORT=4134 PROTOTYPE_PORT=4135`.
2. Routes with `FeatureScreen`, commands, headers, specs for requirements 1 to 4 (checkpoint).
3. View models, populated components, eight kit entries and fixtures; kit-screen specs.

## Todo

- [ ] Eight admin routes with honest frames
- [ ] Admin-only commands
- [ ] No-store headers
- [ ] Populated components and eight kit entries with labelled fixtures; visual, axe and moderation-key specs green
- [ ] Guard and header specs green; signed-in specs written

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/admin-screens`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(admin): add the admin area screens` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/admin-screens
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4134 PROTOTYPE_PORT=4135 pnpm playwright test
E2E_PORT=4134 PROTOTYPE_PORT=4135 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images of the eight kit entries in both themes attached.
- No doc change required.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| No account has the admin role before Stage 5 | `signed-in-visual` cannot reach admin screens | The kit entries check the populated screens now; the route-level visual check waits for roles and phase 20 lists it as pending with that reason |
| Disabled toolbars on the unavailable admin routes look busy | Project lead's feedback | On the product routes keep only the controls that frame the page (header, primary filter); the kit entries show the full toolbars |
