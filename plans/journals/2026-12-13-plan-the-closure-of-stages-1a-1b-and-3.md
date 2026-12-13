---
title: "Plan the closure of stages 1A, 1B and 3"
date: 2026-12-13
summary: Leftovers from the first slice and web shell had no plan; a six-phase closure plan now covers them
---

# Plan the closure of stages 1A, 1B and 3

## What happened
- The owner handed day-to-day project management to Claude and asked what was left in Stages 1A to 3.
- `scripts/check-conformance.sh` now reports API-09 PASS on backend and frontend, and the frontend OpenAPI file matches backend `origin/develop`, yet `docs/roadmap/roadmap.md` still lists API-09 as open. It also still says frontend release PR #70 is open, although `v0.2.0` is tagged and merged back (#74).
- The plans that built these stages were marked complete and removed in workspace #45. Their leftovers (frontend #63, #65, #66, #67, #68, #71, #72, #73, PRs #75 and #49, backend #52) lived only as GitHub issues with no plan or schedule, untouched since 2026-11-26 while work moved to hosting.
- The unpushed fix-attempt branch mentioned in #66 no longer exists; only its findings in the issue comments survive. The account-menu accessibility part of #66 was already fixed by frontend #69.

## Decision
- Plan `plans/261213-0712-close-stages-1a-to-3/` with six phases: roadmap sync, signed-in check repairs, product defects, CI reliability and open PRs, landing first-load size, stage closure.
- Owner decisions on 2026-12-13: add an admin option to the backend's development sign-in; merge PR #75 once its failing shard is fixed; Claude approves the Stage 1B/3 closure as project lead; release frontend `v0.2.1`, with the `main` merge still needing in-session agreement.

## Next steps
- Start phase 1 (roadmap sync) and phases 2, 4 and 5 in parallel worktrees; phase 3 follows phase 2.
- Owner still has to run the real GitHub sign-in (#73) before closure.

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
