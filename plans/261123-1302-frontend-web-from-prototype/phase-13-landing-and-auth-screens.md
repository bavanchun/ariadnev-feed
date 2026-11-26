---
phase: 13
title: "Phase 13: Landing and auth screens"
status: completed
priority: P1
effort: 2.5d
dependencies: [10, 11]
group: E
repo: frontend
branch: feature/landing-and-auth-screens
pr_title: "feat(auth): add the landing page and sign-in screens"
---

# Phase 13: Landing and auth screens

## Overview

Build the public landing page at `/` and the six auth-area screens in the bare layout, matching the prototype, with honest states for everything the backend does not offer yet. Build the populated design of all seven screens as product components and add each to the kit screens area (plan.md, [Kit screens area](plan.md#kit-screens-area)) with labelled fixtures, compared with its prototype screen. Move the existing status page to `/status`.

Checkpoint for a worker short of context: after requirements 1 to 8 with their specs green it may stop with `DONE_WITH_CONCERNS`; a fresh worker adds requirement 9 on the same branch.

## Context

- Prototype: `screens/landing.js` and `.css` (hero, how, feed, home, agents, privacy, close sections: `howSection` line 422, `feedSection` 457, `homeSection` 567, `agentsSection` 610, `privacySection` 714, `closeSection` 760; route registration 801); `screens/auth.js` and `.css` (renderers: sign-in 317, sign-up 403, check-email 520, forgot 564, reset 610, onboarding 758; registrations 994-999).
- Inventory route table: sign-in with GitHub becomes live in phase 19; Google and email sign-in, check-email, forgot and reset password, and onboarding preferences have no backend in this plan and show the unavailable state inside the auth card.
- Landing sections that show live data in the prototype (feed preview, rank bump, live indicators, the home bento preview) must not show sample data (CORE-10). The landing never shows the unavailable message: it is the public first page and must keep the prototype's composition (plan.md, "Landing previews"). Feed preview: when `useFeature("feed")` is available, show the latest five real items through a server function added in phase 19; until then show the section copy and a static, labelled illustration in the preview frame: real row frames with neutral placeholder bars where text would be, no shimmer, no invented titles. Rankings preview: the same illustration treatment until Stage 2. Home preview: an illustration built from phase 8's `Tile` frames in a static CSS grid with titles only and placeholder-bar bodies, labelled as an illustration; it imports nothing from phase 15, which runs in the same group. Agents section: code examples are documentation of planned interfaces and are labelled "planned" until Stage 7.
- Access: guest-only screens redirect members (phase 10 guards); `onboarding` is member-only.
- Phase 10 provides the kit screens scaffold (`*.screen.tsx` entries, `KitScreenFrame`, `FeatureScreen`, `useNow()`, `compareKitScreen`).

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-copywriting` (only to keep the ported copy's tone in both languages; the prototype copy is the source), `ak-ui-ux-pro-max`, `ak-tanstack`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/routes/index.tsx` (removed), `src/routes/status.tsx`, `tests/e2e/status-page.spec.ts`, `src/routes/_bare/index.tsx`, `src/routes/_bare/sign-in.tsx`, `src/routes/_bare/sign-up.tsx`, `src/routes/_bare/check-email.tsx`, `src/routes/_bare/forgot-password.tsx`, `src/routes/_bare/reset-password.tsx`, `src/routes/_bare/onboarding.tsx`, `src/features/landing/**`, `src/features/auth/**` (UI only; the BFF auth handlers are phase 19's `src/server/auth/**`; both including `kit-screens/`), `src/features/auth/commands.ts`, `src/i18n/messages/landing/**`, `src/i18n/messages/auth/**`, `tests/e2e/landing/**`, `tests/e2e/auth/**`, `tests/e2e/visual/landing-auth.visual.spec.ts`, `tests/e2e/visual/landing-auth-screens.visual.spec.ts`, `tests/e2e/a11y/landing-auth.a11y.spec.ts`, `tests/e2e/a11y/landing-auth-screens.a11y.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. Status page moves to `/status` unchanged in behaviour; its e2e test follows.
2. Landing `/` (bare layout, own landing header and footer as in the prototype): hero with the display face and hero light, primary CTA (guest: Sign in; member: Open dashboard), secondary CTA scrolling to "How it works" (smooth scroll only without reduced motion); sections in the prototype order with the prototype copy in both languages; section in-view reveal is not used (content is static on first paint); anchor navigation updates focus to the section heading.
3. Sign-in: the prototype card; "Continue with GitHub" is a form posting to `/auth/github` (phase 19) with the `return` value; until `useFeature("signIn")` (phase 11: OIDC configured and discovery reachable) is available, the button is disabled with an explanation. Google and email options render disabled with "not available yet" text, never hidden silently. Errors from a failed callback (`?error=` codes defined in phase 19) show a banner.
4. Sign-up: explains that GitHub sign-in creates the account; email sign-up unavailable.
5. Check-email, forgot-password, reset-password: the prototype card layout with `UnavailableState` content and a link back to sign-in.
6. Onboarding: member-only; `UnavailableState` explaining that topic, language and source choices arrive with personalisation, plus a Continue link to `/home`.
7. `return` handling uses phase 10's safe-return helper.
8. Palette commands for this area in `src/features/auth/commands.ts` (sign-up page for guests).
9. **Populated screens and kit entries.** Build the populated design of every screen here as product components with typed view models, and add one kit entry per screen (`landing`, `sign-in`, `sign-up`, `check-email`, `forgot-password`, `reset-password`, `onboarding`) with fixtures that reproduce the prototype's sample data:
   - Landing: the feed preview with its rows, the rankings preview with the rank bump, the home bento preview with its tile bodies, and the agents section's code samples, as the prototype shows them populated. These are landing components built from phases 8 and 9 (no import from phases 14 or 15, which run in parallel). On `/` each preview sits in a `FeatureScreen`: the labelled illustration is its `unavailable` branch, and the populated preview renders once the feature's link and source exist (phase 19 adds the `feed` source).
   - Sign-in and sign-up with every option enabled: GitHub, Google and the email form with its field states (empty, focused, error, submitting).
   - Check-email (sent confirmation with resend and its cooldown), forgot-password (email form and the sent state), reset-password (new password with the strength meter and match check), onboarding (the full stepper: topics, languages, sources, with selection states and progress).
   - Forms take `onSubmit` handlers; the product routes keep rendering the unavailable state for email, Google, reset and onboarding until their features have sources, so no product route submits anything that does not exist.

Tests: landing renders on the server in vi and en, CTA targets by session state, anchor scroll and focus; sign-in disabled state with OIDC unset; unavailable screens reachable and linked back; status page at `/status`. Visual: landing static sections (hero, how, privacy, close, footer; live-data regions clipped out with reasons, and the frame, heading and copy of each preview section compared even though its body is an illustration) and all auth cards, with geometry and style pairs for the hero heading, lead, both CTAs, each section heading and the auth card, dark and light, desktop and phone, vi (landing also en). a11y on all seven routes in both themes. Reduced motion (`@motion`).

Kit screens (`landing-auth-screens.visual.spec.ts`, `landing-auth-screens.a11y.spec.ts`): every entry through `compareKitScreen` against its prototype route, whole screen region, nothing clipped for data, geometry and style pairs for every distinct control and row variant (feed preview row, rank row, tile frame, code block, each auth field state, the strength meter, each onboarding step's chips), dark and light, desktop and phone, vi (landing also en); axe on each entry in both themes; behaviour on the entries: onboarding steps forward and back with focus on the step heading, the strength meter updates on input, field errors are announced.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/landing-and-auth-screens`; ports `E2E_PORT=4126 PROTOTYPE_PORT=4127`.
2. Move the status page; landing sections; auth screens; commands; specs (requirements 1 to 8; checkpoint).
3. Populated components, kit entries and fixtures; `FeatureScreen` around the landing previews; kit-screen specs.

## Todo

- [ ] Status page at `/status`
- [ ] Landing sections with honest data regions
- [ ] Sign-in and sign-up with disabled states until the contract lands
- [ ] Unavailable auth screens and onboarding
- [ ] Populated landing previews and auth forms as components, seven kit entries with labelled fixtures
- [ ] Kit-screen comparisons, axe and behaviour green
- [ ] Specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/landing-and-auth-screens`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(auth): add the landing page and sign-in screens` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/landing-and-auth-screens
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4126 PROTOTYPE_PORT=4127 pnpm playwright test
E2E_PORT=4126 PROTOTYPE_PORT=4127 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; images attached, including the side-by-side images of the seven kit entries in both themes.
- README mentions the status page path change in the PR notes for phase 20 (README is not owned here).

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Landing looks empty without live data | Project lead's feedback on the images | The labelled illustrations keep the prototype's layout and rhythm; real items appear after phase 19 |
