---
phase: 3
title: "Phase 3: Product defects"
status: done
priority: P1
effort: 1.5d
dependencies: [2]
---

# Phase 3: Product defects

## Goal

Unknown digest, repository and compare items answer HTTP 404 with the not-found screen (#63), and the member home page on phone size keeps its height from first paint to load (#67).

## Context

- #63: `src/routes/_app/digest_.$date.tsx`, `src/routes/_app/repos.$owner.$name.tsx` and `src/routes/_app/compare.tsx` have no route loader, so the API 404 surfaces after the status is sent. The story route already does it right through `src/features/feed/reject-unknown-story.ts`: the loader fills the screen's cache entry and turns an API 404 into the router's not-found result.
- #67: phone size, first paint 2994 px, loaded 3348 px. The difference is three feed tiles: latest news (188 px), releases (83 px), Vietnamese (83 px) in `src/features/home/tiles/`. Why they are missing from first paint is not proven (route data not preloaded, or streamed content not swapped in).

## Files to Modify

- The three route files above; a shared helper only if the three loaders repeat the story pattern verbatim (otherwise follow `reject-unknown-story.ts` per route).
- `src/features/home/tiles/latest-news-body.tsx`, `releases-body.tsx`, `vietnamese-body.tsx` and the home route loader, per the proven cause.
- New e2e checks for the three 404 routes (status code and not-found copy), next to the existing story check.

## Tasks & Steps

1. Branch `bugfix/unknown-detail-items-answer-404`: add loaders following the story pattern; any non-404 API error keeps the generic error state; e2e asserts 404 and the not-found copy in both locales.
2. Branch `bugfix/member-home-first-paint`: with `ak-debug`, compare server-rendered and loaded HTML of the three tiles and prove why they are absent at first paint; fix so their space or content exists at first paint (preload in the loader, or render rows on the server); no tolerance or snapshot change.
3. Prove #67 with `home-stable-first-paint.spec.ts` (repaired in phase 2) in dark and light, and check desktop and tablet stay unchanged.

## Verification

- `pnpm vitest run`, `pnpm tsc --noEmit`, `pnpm biome ci`
- `pnpm playwright test` for the new 404 specs and the affected visual specs
- `E2E_SIGNED_IN=1 pnpm playwright test --project signed-in-visual tests/e2e/signed-in/home-stable-first-paint.spec.ts`: 6 of 6

## Todo

- [x] Three routes answer 404 with the not-found screen (frontend #80; the end-to-end 404 check waits for the first digests or repositories source, so #63 stays open)
- [x] Cause of the phone layout shift proven (no home loader, so three tiles streamed in; latest-news rows drawn only after measurement)
- [x] Layout shift fixed and proven by the first-paint spec (frontend #90: phone 3348/3348, spec 6 of 6)
- [x] #67 closed by #90; #63 stays open only for its end-to-end check, which waits for the first digests or repositories source

## Risk

Moving data into the loaders changes what the server fetches per request; check the BFF public cache headers still hold for anonymous pages (`src/server/public-cache.ts`).
