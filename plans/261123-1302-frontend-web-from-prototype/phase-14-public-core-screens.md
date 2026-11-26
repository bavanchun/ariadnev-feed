---
phase: 14
title: "Phase 14: Public core screens"
status: completed
priority: P1
effort: 3.5d
dependencies: [9, 10, 11]
group: E
repo: frontend
branch: feature/public-core-screens
pr_title: "feat(feed): add rankings, repository, compare, feed, digest and search screens"
---

# Phase 14: Public core screens

## Overview

Build the eight public app routes (rankings, repository, compare, feed list, feed item detail, digest, digest day, search) in the app layout. Each renders on the server with its page header, toolbars and loading, error and unavailable states. The populated design of all eight screens is built now as typed product components and added to the kit screens area (plan.md, [Kit screens area](plan.md#kit-screens-area)) with labelled fixtures, compared with the prototype; each route switches to its populated component through `FeatureScreen` when its feature arrives. Phase 19 adds the `feed` source.

Checkpoint for a worker short of context: after requirements 1 to 7 with their specs green it may stop with `DONE_WITH_CONCERNS`; a fresh worker adds requirement 8 on the same branch.

## Context

- Prototype: `screens/core.js` renderers (rankings 1488, repo 2045, compare 2220, feed 2429, digest 2761, search 2919; registrations 3080-3086) and `screens/core.css`; feed keyboard keys j, k, s; morph from list to detail.
- Inventory route table: rankings, repository and compare arrive in Stage 2, digest in Stage 8, search in Stage 6; feed list and detail arrive with the contract (C2, C3).
- Phase 8 states and pager, phase 9 charts (on product routes a chart renders only with real data; in the kit entries the charts render from fixtures), phase 10 page header, morph, `useScreenShortcut`, `FeatureScreen`, `useNow()` and `compareKitScreen`, phase 11 `useFeature`.

## Skills

`ak-cook`, `ak-worktree`, `ak-frontend-design`, `ak-ui-ux-pro-max`, `ak-tanstack` (route params, search params validation with Zod, loaders), `ak-react-best-practices`, `ak-web-testing`, `ak-code-review`.

## Files

Owns: `src/routes/_app/rankings.tsx`, `src/routes/_app/repos.$owner.$name.tsx`, `src/routes/_app/compare.tsx`, `src/routes/_app/feed.tsx`, `src/routes/_app/feed.$itemId.tsx`, `src/routes/_app/digest.tsx`, `src/routes/_app/digest.$date.tsx`, `src/routes/_app/search.tsx`, `src/features/{rankings,repos,feed,digest,search}/**` (including `src/features/feed/commands.ts` and each area's `kit-screens/`), `src/i18n/messages/core/**`, `tests/e2e/core/**`, `tests/e2e/visual/core.visual.spec.ts`, `tests/e2e/visual/core-screens.visual.spec.ts`, `tests/e2e/a11y/core.a11y.spec.ts`, `tests/e2e/a11y/core-screens.a11y.spec.ts`, its block in `tests/e2e/visual/tolerances.ts`.

No new packages.

## Requirements

1. Route params and search params validated with Zod (`$date` must be `YYYY-MM-DD`; `$owner` and `$name` GitHub-safe; feed search params `language`, `source`, `cursor`); invalid values show 404, not a crash.
2. Rankings, repository, compare, digest, digest day, search: page header and the prototype's toolbar layout (period segmented control, filters, search field) rendered disabled where they drive missing data, plus `UnavailableState` (page size) naming the feature. The search field on `/search` stays usable and keeps the query in the URL so the route is ready for Stage 6.
3. Feed view model (`src/features/feed/model.ts`): `FeedItemView { id, title, originalUrl, source { name, siteUrl, kind? }, language, publishedAt, listedAt, excerpt, topics? }` (`kind` and `topics` are optional because the first contract has neither; without `kind` the source dot uses neutral colour 0 and topics are not shown) and `FeedPageView { items, nextCursor, prevCursor }` (`prevCursor` is always null with the first contract, which has only `next`; the pager then shows "Load more" alone). `originalUrl` is typed as an http or https URL; the mapping in phase 19 drops any other scheme, so a link can never carry script. Components: `FeedList` (rows as in the prototype: source dot and name with the colour policy, language badge, relative time, title, excerpt clamp, topics as neutral chips, open-original icon link with `rel="noopener noreferrer"` and an accessible name), `FeedFilters` (language and source segmented; disabled with a reason because the first contract has no filters; enabled later when the collection's template advertises them), `FeedItemDetail` (title, source, language, published date, excerpt, "Open original" button, back link), `FeedEmpty`.
4. Feed list and detail routes render `<FeatureScreen feature="feed">` with `UnavailableState` (page size) as `unavailable` and `FeedList` or `FeedItemDetail` as `render`. No source exists until phase 19 adds `src/features/feed/sources/`, so until then they show the unavailable state and call no API; this phase adds no stub data hook and no placeholder data (CORE-10). Load more will append with `AppearList`.
5. Feed keyboard: `j` and `k` move the active row (roving focus), Enter opens the detail, `o` opens the original; through `useScreenShortcut`, so the single-key setting applies; `s` (save) is not bound because saving is unavailable.
6. List to detail morph: the row title and card use `Morph` with the item id; the detail heading takes the same name.
7. The other six routes also render `FeatureScreen` with their unavailable state as `unavailable` and their populated component (requirement 8) as `render`, so each switches when its feature's link and source exist.
8. **Populated screens and kit entries.** A view model per screen in its area's `model.ts`, the populated components, and one kit entry per screen (`rankings`, `repo`, `compare`, `feed`, `feed-item`, `digest`, `digest-day`, `search`) with fixtures reproducing the prototype's sample data for that screen:
   - Rankings: period segmented control and filters enabled, the ranked table with rank, rank change, repository, language (neutral), stars, period delta with true minus, the per-row sparkline, sorting and row hover and press; the phone layout as the prototype draws it.
   - Repository: header with owner, name, description, links and stats; star history area chart with crosshair; releases list; languages bars; related repositories.
   - Compare: repository picker chips (add and remove), the multi-series chart in the series colour order, the metrics table with best-value marks.
   - Feed and feed item: `FeedList` with source dots, language badges, relative times, excerpts and topics, filters enabled, j/k/Enter/o keys and the morph to `FeedItemDetail`.
   - Digest and digest day: the digest index by day and one day's digest with its sections and items.
   - Search: query field, result groups (repositories, news, digests) with counts, highlighted matches, the empty-result state.
   The product never renders these with fixtures; the kit entries do.

Tests: each route renders on the server in vi and en; invalid params give 404; unavailable states; each route renders its populated component when a test registers a source and the recorded root carries the link; feed keyboard navigation and the morph on the `feed` kit entry (the keyboard behaviour lives in `FeedList`, so it is testable before the data arrives); sorting and period switching on the `rankings` entry; picker add and remove on `compare`; chart crosshair by pointer and arrow keys on `repo`. Visual: page headers and toolbars of all eight routes against the prototype (data regions clipped out with reasons; geometry and style pairs for each page header and toolbar control); every kit entry through `compareKitScreen` against its prototype route (`#feed` with an item opened for `feed-item`), whole screen region, geometry and style pairs for each distinct row, card, control and chart frame; dark, light, desktop, phone. a11y on every route and every kit entry in both themes. Reduced motion (`@motion`): load more, sorting and morph start no animation; chart entrance draws nothing.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/public-core-screens`; ports `E2E_PORT=4128 PROTOTYPE_PORT=4129`.
2. Routes with param validation; unavailable screens through `FeatureScreen`; feed view model and components; keyboard; specs for requirements 1 to 7 (checkpoint).
3. View models, populated components, kit entries and fixtures for all eight screens; kit-screen specs.

## Todo

- [ ] Eight routes with validated params
- [ ] Unavailable screens with honest toolbars
- [ ] Feed view model, list, filters, detail, empty
- [ ] Feed keyboard and morph
- [ ] Populated components and eight kit entries with labelled fixtures
- [ ] Kit-screen comparisons, axe and behaviour green
- [ ] Specs green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `feature/public-core-screens`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `feat(feed): add rankings, repository, compare, feed, digest and search screens` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/public-core-screens
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4128 PROTOTYPE_PORT=4129 pnpm playwright test
E2E_PORT=4128 PROTOTYPE_PORT=4129 pnpm playwright test --project=reduced-motion
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- All commands pass locally and in CI; images attached, including the side-by-side images of the eight kit entries in both themes.
- No doc change required.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| The contract's feed item differs from the view model | Phase 19 mapping gaps | The view model is ours; phase 19 maps the DTO and adapts the model where the contract is richer or poorer |
| Disabled toolbars confuse users | Project lead's feedback | Each disabled control has a tooltip or helper text saying why |
