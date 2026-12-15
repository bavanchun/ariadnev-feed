---
phase: 8
title: "Phase 8: Frontend view models for measurable data"
status: pending
priority: P2
effort: 1d
dependencies: [1]
---

# Phase 8: Frontend view models for measurable data

## Goal

The rankings, repository and compare screens accept the data the API can actually give. Unmeasurable figures are optional and hidden when absent, gaps before tracking are allowed, and a period with no published ranking yet has its own "collecting history" state. The rank order comes from the API. The kit screens keep their prototype figures, so the prototype comparisons do not change. This phase needs no backend and can run while phases 2-7 are in progress.

## Decisions used

D6 (the order comes from the API), D9 (previous rank per period), D10 (unstars and flow), D11 (description as published), D12 (collecting state, gaps before tracking), D13 (news empty).

## Context

- `src/features/rankings/model.ts:9-24`: `RankedRepoView` requires `unstars: ByPeriod<number>`, `previousRanks: ByPeriod<number | null>` and `trend: number[]`. `rankings-screen.tsx:57-58,67` recomputes growth and the order on the client (gain, then stars). Lines 107-159 and 372-375 draw the unstars arithmetic.
- `src/features/repos/repo-model.ts:23-52`: `flow: StarFlowDay[]` with `removed`, `news` and `related`. `repo-screen.tsx:65-129` draws the flow chart from `added` and `removed`.
- The kit screens (`src/features/*/kit-screens/`) render fixtures and are compared with the approved prototype in `tests/e2e/core/core-screens.visual.spec.ts`. The prototype's look is approved (ADR 0022), so the kit fixtures keep the prototype figures.
- FE-05: every new string goes in the message catalogue in Vietnamese and English (`src/i18n/messages/core/`).

## Requirements

1. `RankedRepoView`:
   - Add `rank: number` and `previousRank: number | null` for the requested period.
   - `previousRanks` keeps its type, but a period other than the requested one may be null.
   - `unstars` becomes optional `ByPeriod<number> | undefined`. `trend` becomes `(number | null)[]`.
   - `RankingsView` gains `state: "published" | "collecting"`, `period`, `eligibleCount`, `trackedCount` and `asOf`.
2. `rankings-screen.tsx`:
   - The "rank" sort uses `rank` from the view, not a client-side recount. The other sorts stay client-side within the loaded rows.
   - Growth uses the view's `growthPercent` when present and shows "—" when null (D7).
   - The unstars arithmetic block renders only when `unstars` is present. Otherwise it shows the net gain alone.
   - The `collecting` state shows a catalogue message: "Not enough history for this period yet; rankings start on {date}".
3. `RepositoryView`:
   - `flow` items become `{ net: number | null; added?: number; removed?: number }`; a null `net` is a day without a stored count and draws a gap, never a zero bar.
   - The flow chart draws net bars, up and down, when `added` and `removed` are absent, and keeps the prototype drawing when they are present (kit).
   - `news` may be empty: hide the section, or reuse the existing empty state if the screen has one.
   - `trackedSince: string` and `totals: (number | null)[]`: the area chart starts at the first non-null point and labels "tracked since".
4. `CompareRepoView.totals` becomes `(number | null)[]`. Lines start at each repository's first point.
5. Charts: if `src/components/charts/` cannot take a series with leading nulls, add trimming in the screen layer, not in the shared chart components (no change to the kit charts' look).
6. New kit states, each with a product-only visual baseline (not compared with the prototype): rankings `collecting`, a repository without unstars (net flow), and a repository with a short history. The baselines are new files, and no existing tolerance or snapshot changes (TEST-02).

## Files (frontend repo, owned by this phase)

- Modify: `src/features/rankings/model.ts`, `rankings-screen.tsx`, `rankings.css` (only if the collecting state needs layout), `src/features/repos/repo-model.ts`, `repo-screen.tsx`, `compare-model.ts`, `compare-screen.tsx`, `repo.css`, the kit fixtures under `src/features/rankings/kit-screens/fixtures/` and `src/features/repos/kit-screens/fixtures/` (new fixture variants only; the existing prototype fixtures are unchanged), and `src/i18n/messages/core/*` (vi and en).
- Create: unit tests `tests/unit/rankings-screen-model.test.ts` and `tests/unit/repo-flow.test.ts`, and the new kit visual entries in the existing kit visual spec list.
- Not touched: `src/lib/api/`, `src/features/*/sources/`, `src/server/` (phase 9), and every workspace doc.

## Steps

1. Branch `feature/rankings-measurable-view-models`.
2. Change the types, then fix the type errors screen by screen.
3. Add the new kit fixture variants, messages and unit tests.
4. Run the prototype comparisons and confirm zero change. Add the new product-only baselines.
5. Open a PR and merge once CI is green.

## Verification

- `pnpm tsc --noEmit`, `pnpm biome ci`, `pnpm vitest run`
- `pnpm playwright test tests/e2e/core` (prototype comparisons unchanged, reduced motion)
- `pnpm playwright test` for the kit visual specs of the new states

## Acceptance criteria

- [ ] The existing prototype comparisons pass with no change to snapshots or tolerances.
- [ ] With `unstars` absent, the rankings row shows the net gain only. With `added` and `removed` absent, the repository page draws net-change bars.
- [ ] The collecting state renders in both locales, and every string comes from the catalogue.
- [ ] The rank column follows the view's `rank`, never a client recount.

## Docs impact

None in the workspace. The frontend `README.md` only if it describes these screens' data.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The owner wants the unstars design kept with real data (D10 answer "measure them") | Low | High: needs stargazer crawling at a large point cost | Re-plan phase 4 with a cost estimate before building |
| The net-flow drawing looks off against the design language | Medium | Low | Show the new kit state to the owner in the PR (screenshots in both themes) |

## Rollback

Revert the PR. No source is registered yet, so the screens stay in their unavailable state either way.
