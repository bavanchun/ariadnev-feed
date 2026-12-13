---
phase: 5
title: "Phase 5: Landing first-load size"
status: done
priority: P2
effort: 1d
dependencies: []
---

# Phase 5: Landing first-load size

## Goal

Measure the scripts `/`, `/feed` and `/home` need before first paint, per route, and bring `/` under the stage limit of 200 kB gzip, or record why it cannot be (#72).

## Context

One Lighthouse 13.6.0 load of `/` on `dd6f3c5` (mobile, local preview, no backend) requested 125 scripts totalling 373.66 kB gzip; performance 89, accessibility 100, CLS 0.047. Largest: `index` 98.65, `reason-parts` 25.09, `schemas` 22.65, `features` 21.42, `matchContext` 21.06 kB. Unused bytes: `schemas` 81.7 %, `features` 83.6 %. The build output cannot attribute size to a route.

## Files to Modify

- A measurement script under `frontend/scripts/` only if no existing tool attributes first-load bytes per route (check the build and Lighthouse options first)
- Route and feature imports that pull `schemas`, `features` and similar chunks into the landing route (lazy-load or split per the measurement)
- `frontend/docs/design-system.md` or README performance notes, both languages, if the measurement command becomes part of the workflow

## Tasks & Steps

1. Branch `perf/landing-first-load`: measure first-load scripts per route (`/`, `/feed`, `/home`) with a repeatable method (Lighthouse or a Playwright request log against `pnpm build && pnpm preview`), three runs each.
2. Trace which imports bring the largest unused chunks into `/`; split or defer them.
3. Re-measure; record before and after per route in the PR.
4. If `/` cannot reach 200 kB gzip, write the reason and the remaining contributors in the PR and in #72 before closing it; the limit is not changed.

## Verification

- `pnpm build`, `pnpm vitest run`, full `pnpm playwright test` (visual specs must stay green)
- Before/after table of gzip bytes for the three routes (frontend #84). No Lighthouse rerun was made: the before/after gzip bytes from the build and hosted run 49104272854 stand in for it, and the closure evidence says so

## Todo

- [x] Per-route measurement method in place (`scripts/measure-first-load.mjs`, frontend #84)
- [x] Largest avoidable chunks removed from `/` (335.6 to 294.2 kB gzip, frontend #84)
- [x] Result recorded on #72; owner decided on 2026-12-13 to accept the current size for this closure, so #72 stays open with the 200 kB limit unchanged

## Risk

Deferring a chunk can create a new layout shift or a late hydration on the landing page; the landing visual and a11y specs guard this.
