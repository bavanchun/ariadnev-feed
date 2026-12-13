# Flaky licence unit test (frontend #71) and read-model test (backend #52)

Date: 2026-12-13. Status: frontend merged; backend PR open, not merged.

## Frontend #71: licence unit test timeout

- Branch `bugfix/licence-check-in-process`. The plan's `test/licence-check-in-process` is rejected by the branch-name hook because `test/` is not a GitFlow prefix.
- PR https://github.com/bavanchun/ariadnev-feed-frontend/pull/78 was squash-merged by the coordinator as `c5651dd`. The worktree and branch are removed.
- **Cause:** each of 39 cases spawned `scripts/check-packages.sh`, which starts bash, awk, jq and Node with `@effected/spdx`. The file took 29.75 s locally under load, and one case on a busy runner passed 5000 ms.
- **Fix:** the rules moved from `scripts/check-package-policy.js` into `scripts/package-policy.ts`, which exports `findViolations`. The JS entry point keeps its arguments and output, and Node 24.22.3 strips the types. The test calls the function in-process with the same expressions and lists. One end-to-end spawn case checks policy sections, pnpm reports, tiers, deny lists, the message format and the exit status. `check-packages.sh` and the timeout are unchanged.
- **Verification:**
  - `biome ci`, `tsc --noEmit` and `build` are clean.
  - `vitest run` passed 3 times in a row (623/623). The end-to-end case takes 687 ms; in-process cases take about 0 ms.
  - The real `check-packages.sh` passes (364 packages).
- `kongming` was consulted once after my own end-to-end fixture failed. The fixture lacked a bare `Apache-2.0`, and a `WITH` pair needs the base licence allowed too.

## Backend #52: read-model revision test

- Branch `bugfix/read-model-revision-wait`, worktree `worktrees/backend-bugfix-read-model-revision-wait`.
- PR https://github.com/bavanchun/ariadnev-feed-backend/pull/70, commit `0cf9f5a`, rebased onto `develop` after #66 merged. The only conflict was the Vietnamese README's `source_sha256`, which I recomputed. After the rebase I rebuilt and re-ran the Application tests, the two touched Ingestion classes and `FeedApiTests`; all pass. Not merged.
- **Proven cause:**
  - `FeedEntryDiscoveredProcessor` called `ItemsRevised.Add(1)` inside the `UnitOfWork.ExecuteAsync` action, and `SaveChangesAsync` and `CommitAsync` ran only after the action returned. The test waited on that counter, then read the row on another connection.
  - Reproduced deterministically with a local, uncommitted 3 s delay between the action and the save. The test then failed at line 150 with the #52 symptom: expected `"Bai viet tieng Viet (da cap nhat)"`, actual `"Bai viet tieng Viet"`.
- **Ruled out:** parallel tests moving the process-wide meter. `CollectionBehavior(CollectionPerAssembly)` serialises the assembly, and each test project runs in its own process.
- **Fix, after consulting `kongming`:**
  - Test: the read-model test waits on the committed row.
  - Production: a new `IAfterCommit` in Application, implemented by `UnitOfWork`. Effects run once after commit and never after a rollback; they are cleared in `finally`; a failing effect is logged and swallowed. Registering one outside a transaction throws.
  - The processor registers all three counters through it. The README metric note is updated in English and Vietnamese.
  - New tests: two processor unit tests, plus a Postgres test proving an effect sees the committed row and does not run after a thrown action or a failed flush.
- **Verification:**
  - `dotnet build -warnaserror` and `dotnet format --verify-no-changes` are clean; docs parity passes.
  - Application tests 37/37; architecture tests 15/15; API feed tests 10/10.
  - The read-model class passed **20/20 runs in a row**; the full Ingestion integration project passed once (75/75).
  - The fixed test passes with the 3 s delay applied.

## Open items

- Backend PR #70 needs green CI (run 49109808110, on hosted runners, was in progress when I finished) and review. The base `ci.yml` already pins dotnet-ef 10.0.16.
- Suggestion, not done: set `erasableSyntaxOnly` in the frontend tsconfig, so a non-erasable TypeScript construct in `scripts/package-policy.ts` fails type checking, not only the end-to-end case.
- `kongming` preferred a separate PR for the counter change. The coordinator confirmed keeping it in the same PR.
