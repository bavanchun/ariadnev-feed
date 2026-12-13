---
phase: 2
title: "Phase 2: Signed-in check repairs"
status: done
priority: P1
effort: 3d
dependencies: []
---

# Phase 2: Signed-in check repairs

## Goal

Every spec in `frontend/tests/e2e/signed-in/` runs locally against the backend's development sign-in with the right session, with no spec skipped, deleted or loosened (#66, #68). Every spec passes except the admin frames, which show the designed "admin unavailable" screen until an admin API exists and belong to frontend #83 (Validation Session 3, answer 9), and the first-paint phone cases until #67 lands.

## Context

State on 2026-11-26 (#66): 20 passed, 88 failed.

| Spec | Failures | Status today | Action here |
|---|---|---|---|
| `home-stable-first-paint.spec.ts` | 6 | Spec reads `E2E_MEMBER_STATE ?? E2E_ADMIN_STATE` (line 9), undefined with the default member file, so it runs as a guest | Use the same member state as the project (`.auth/member.json` fallback in `playwright.config.ts:107`) |
| `account.visual.spec.ts` accessibility | 10 | Fixed by frontend #69 (account menu name) | Re-run to confirm |
| `account.visual.spec.ts` frames | 40 | `.page-header` clip height 0 from `display: none`; behind that the headers differ in size from the prototype and the pixels differ 20-50 % (#68) | Redesign the check (#68) |
| `admin.visual.spec.ts` frames | 32 | Needs an admin session; the stand-in signs in a member only | Add an admin development sign-in (owner decision 2026-12-13) |

The fix-attempt branch from 2026-11-26 is gone; rebuild from the issue comments.

## Files to Modify

- `frontend/tests/e2e/signed-in/home-stable-first-paint.spec.ts`
- `frontend/tests/e2e/signed-in/account.visual.spec.ts`, and `frontend/tests/visual/compare.ts` only if the new check needs a geometry helper
- `frontend/README.md`, `frontend/AGENTS.md` and `frontend/docs/vi/_root/**` if the signed-in commands change
- The backend's development stand-in (AppHost option next to `--github-stand-in --seed-feed`) and its test, plus `E2E_ADMIN_STATE` setup in `frontend/playwright.config.ts`. Backend change is development-only and must not reach the production host bundle.

## Tasks & Steps

1. Frontend branch `bugfix/signed-in-member-state`: fix the first-paint spec's context. It will then fail on the real layout shift (#67); that failure is the expected red state for phase 3 and is not hidden.
2. Frontend branch `test/account-frame-geometry` for #68: decide what the account frames prove (layout geometry, spacing, header structure) and write that check; keep or retire the pixel comparison with the reason written in the spec header and in `docs/design-system.md` (both languages). No tolerance change.
<!-- Updated: Validation Session 1 - admin stand-in approved -->
<!-- Updated: Validation Session 2 - roles field on /v1/me approved, grant compiled out of Release -->
3a. Backend PR: add `roles: string[]` to `GET /v1/me` through the contract change process (`oasdiff breaking` passes); frontend `api:sync` follows after the backend merge.
3. Admin frames: backend branch `feature/dev-admin-stand-in` adds an admin option to the development stand-in, with a test that it is refused outside the development environment and is absent from the host bundle; then frontend setup creates `E2E_ADMIN_STATE` from it so `admin.visual.spec.ts` runs with an admin session.
4. Run the `signed-in-visual` project locally three times against the development sign-in through `ak host gate --`; record counts in the PRs.

## Verification

- `pnpm tsc --noEmit`, `pnpm biome ci`, `pnpm vitest run`
- `E2E_SIGNED_IN=1 pnpm playwright test --project signed-in-visual` (3 runs; every spec passes except the 32 admin frames, which belong to frontend #83 by the owner's decision in Validation Session 3; one run on merged develop is part of phase 6)

## Todo

- [x] First-paint spec uses the member session (frontend #85)
- [x] Account frame check redesigned with a written reason (#68, closed by frontend #86)
- [x] Account accessibility confirmed green after #69 (three local signed-in runs on the pre-merge branches, 76 passed each; the 34 failures are the admin frames and #67)
- [x] Admin development sign-in added (backend #68 and #71, frontend #89) and `admin.visual.spec.ts` runs with the admin session (frame match moves to the stage that builds the admin API, frontend #83: owner decision, Validation Session 3, answer 9, because every admin route shows the designed "admin unavailable" screen until that API exists)
- [x] #66 and #68 closed (#68 by #86; #66 closed 2026-12-13 after the owner's answer, README updated in frontend #92, contract synced in #91 with API-09 PASS)

## Risk

The development stand-in runs on the owner's machine; a heavy local run can be paused by the load guard and time out. Re-run paused tests on a quiet host before calling them failures.
