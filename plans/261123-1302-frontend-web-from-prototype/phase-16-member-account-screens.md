---
phase: 16
title: "Phase 16: Member account screens"
status: completed
priority: P2
effort: 3d
dependencies: [9, 10, 11]
group: E
repo: frontend
branch: feature/member-account-screens
pr_title: "feat(account): add saved, collections, account and preference screens"
---

# Phase 16: Member account screens

## Overview

Build the ten member routes. Preferences work now because they are device settings (theme, motion, language, single-key shortcuts, bento layout reset). Account shows the profile once phase 19 provides the current user. Every other product route shows its page header, the prototype's layout frame and the unavailable state. The populated design of all ten screens is built now as product components and added to the kit screens area (plan.md, [Kit screens area](plan.md#kit-screens-area)) with labelled fixtures, compared with the prototype in the default suite, so these member-only screens are checked without a session.

Checkpoint for a worker short of context: after requirements 1 to 6 with their specs green it may stop with `DONE_WITH_CONCERNS`; a fresh worker adds requirement 7 on the same branch.

## Context

- Prototype: `screens/account.js` route table (lines 4454-4463) and renderers `renderSaved`, `renderCollections`, `renderCollection`, `renderImport`, `renderAccount`, `renderPrefs`, `renderKeys`, `renderAi`, `renderPrivacy`, `renderNotifications`; `screens/account.css`; account nav `core.js:2275-2279`.
- Inventory route table: saved, collections, import stars and API keys arrive in Stage 5; AI keys and privacy consent in Stage 6 (ADR 0020, SEC-02, SEC-05); notifications have no stage yet.
- Privacy screen copy must state the ADR 0020 position honestly: behavioural data is collected only after explicit opt-in, which is not offered yet, so nothing is collected.
- Member-only: guests are redirected by phase 10's guard, so these routes are visible only after phase 19. Route-level visual comparison runs in the `signed-in-visual` project; the kit entries compare the populated designs in the default suite.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-tanstack`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/routes/_app/saved.tsx`, `src/routes/_app/collections.tsx`, `src/routes/_app/collections.$collectionId.tsx`, `src/routes/_app/import-stars.tsx`, `src/routes/_app/account.tsx`, `src/routes/_app/account.preferences.tsx`, `src/routes/_app/account.api-keys.tsx`, `src/routes/_app/account.ai.tsx`, `src/routes/_app/account.privacy.tsx`, `src/routes/_app/notifications.tsx`, `src/features/account/**` (including `commands.ts`, the account sub-navigation and `kit-screens/`), `src/i18n/messages/account/**`, `tests/e2e/account/**`, `tests/e2e/signed-in/account.visual.spec.ts`, `tests/e2e/visual/account-screens.visual.spec.ts`, `tests/e2e/a11y/account-screens.a11y.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. Account area layout: page header plus the account sub-navigation (account, preferences, API keys, AI, privacy) as tabs on desktop and a select on phone, as in the prototype.
2. Preferences (`/account/preferences`): theme segmented (dark, light; uses `setTheme` with the reveal from the control), reduced motion switch (cookie `av-motion`), language segmented (Paraglide `setLocale`), single-key shortcuts switch (phase 10 setting), "Reset dashboard layout" with confirm and Undo toast (clears `av-home-layout:*` on this device). Changes apply immediately and announce politely; no Save button. Copy says these are stored on this device.
3. Account (`/account`): profile card frame (avatar, display name, GitHub login; roles once the backend provides them) filled by phase 19 from the current user; until then the route is unreachable (guard), so no fallback content is needed. Sign-out button posts to `/auth/sign-out` (phase 19).
4. Saved, collections, collection detail (`$collectionId` validated), import stars, API keys, AI keys, privacy, notifications: page header, the prototype's toolbar where it frames the screen (disabled controls with reasons), and a `FeatureScreen` whose `unavailable` is the `UnavailableState` naming the feature and whose `render` is the populated component (requirement 7). No sample rows on any product route.
5. Palette commands for preferences (toggle motion, reset layout) in `src/features/account/commands.ts`.

6. The `account-preferences` kit entry renders the same `PreferencesPanel` inside the account layout, so its behaviour can be tested without a session.
7. **Populated screens and kit entries.** A view model per screen in `src/features/account/model.ts`, the populated components, and one kit entry per screen (`saved`, `collections`, `collection`, `import-stars`, `account`, `account-preferences`, `account-api-keys`, `account-ai`, `account-privacy`, `notifications`) with fixtures reproducing the prototype's sample data:
   - Saved: saved items list with filters and remove; collections: the collection grid with counts and the create dialog; collection: header with description and its items with reorder and remove.
   - Import stars: the import flow (connect, select repositories with select-all and counts, progress, done) as the prototype steps through it.
   - Account: the profile card with avatar, display name, GitHub login and the account summary the prototype shows.
   - API keys: the key table with scopes, last used and revoke, the create dialog and the one-time reveal with copy.
   - AI: provider key entries with their validation states and the model choice.
   - Privacy: the consent controls, data export and delete-account sections, with copy that states the ADR 0020 position.
   - Notifications: the list grouped by day with read and unread states and mark-all-read.
   Handler props for every write; in the kit they change nothing.

Tests: guests are redirected from every route with the `return` value; on the `account-preferences` kit entry, theme, motion, language and shortcut changes apply at once and persist across reload, and the layout reset clears the stored layout with Undo; each route renders its populated component when a test registers a source and the recorded root carries the link. Kit screens (`account-screens.visual.spec.ts`, `account-screens.a11y.spec.ts`): every entry through `compareKitScreen` against its prototype route with the member role, whole screen region, geometry and style pairs for each distinct row, card, field and dialog trigger, dark and light, desktop and phone; axe on every entry and on the dialogs opened from them (create collection, create key, revoke confirm) in both themes; behaviour: the import flow steps forward and back with focus on the step heading, the key reveal copies and then hides. Signed-in visual (`tests/e2e/signed-in/account.visual.spec.ts`, `signed-in-visual` project only): all ten routes against the prototype with the member role set, dark and light, desktop and phone, plus axe on each.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/member-account-screens`; ports `E2E_PORT=4132 PROTOTYPE_PORT=4133`.
2. Account layout and sub-navigation; preferences; profile frame; unavailable screens through `FeatureScreen`; commands; specs for requirements 1 to 6 (checkpoint).
3. View models, populated components, ten kit entries and fixtures; kit-screen specs.

## Todo

- [ ] Account layout and sub-navigation
- [ ] Working device preferences
- [ ] Profile frame ready for phase 19
- [ ] Unavailable screens with honest copy (privacy per ADR 0020)
- [ ] Populated components and ten kit entries with labelled fixtures
- [ ] Kit-screen comparisons, axe and behaviour green
- [ ] Guard, functional and signed-in specs written; default suite green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/member-account-screens`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(account): add saved, collections, account and preference screens` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/member-account-screens
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4132 PROTOTYPE_PORT=4133 pnpm playwright test
E2E_PORT=4132 PROTOTYPE_PORT=4133 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

The `signed-in-visual` specs are written here and first run in phase 19, which adds the setup project that signs in through the backend's development sign-in.

## Done criteria (CORE-12)

- All commands pass locally and in CI; side-by-side images of the ten kit entries in both themes attached.
- Privacy copy reviewed against ADR 0020 and quoted in the PR for the project lead.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Member routes cannot be checked visually before sign-in exists | No route images in the PR | The kit entries check the populated designs now; phase 19 runs `signed-in-visual` with the development sign-in and phase 20 attaches the report |
| Preferences duplicated between top bar, palette and this screen | Two code paths disagree | All three call the same functions from `src/lib/theme`, `src/lib/motion` and `src/app/shortcuts` |
