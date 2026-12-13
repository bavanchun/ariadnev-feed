---
phase: 2
title: "Phase 2: Signed-in check repairs"
status: todo
priority: P1
effort: 3d
dependencies: []
---

# Phase 2: Signed-in check repairs

## Goal

Every spec in `frontend/tests/e2e/signed-in/` passes locally against the backend's development sign-in, with no spec skipped, deleted or loosened (#66, #68).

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
- `E2E_SIGNED_IN=1 pnpm playwright test --project signed-in-visual` (3 runs; all pass except the first-paint spec until phase 3 lands)

## Todo

- [ ] First-paint spec uses the member session
- [ ] Account frame check redesigned with a written reason (#68)
- [ ] Account accessibility confirmed green after #69
- [ ] Admin development sign-in added and admin frames pass
- [ ] #66 and #68 closed by their PRs

## Risk

The development stand-in runs on the owner's machine; a heavy local run can be paused by the load guard and time out. Re-run paused tests on a quiet host before calling them failures.
