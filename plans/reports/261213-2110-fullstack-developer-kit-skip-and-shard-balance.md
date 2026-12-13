# Kit comparison skip (frontend #75) and shard balance (frontend #49)

Date: 2026-12-13. Repo: bavanchun/ariadnev-feed-frontend. Neither PR was merged or closed.

## PR #75 `chore/skip-unaffected-kit-comparisons`: green, not merged

- The branch was already up to date with `origin/develop` (6e73c59) through earlier merge commits. It runs only on `ubuntu-24.04`, with no self-hosted runner.
- Old failure on 55c661c (run 46228819745, self-hosted): in `e2e (5)`, two visual tests hit the 30 s limit on `page.goto: net::ERR_ABORTED` (kit overlays dialog, landing screen), and one `@motion` palette test failed. The same code passed on hosted runners (run 49112430016). This matches the load flakes on the self-hosted runner and is not caused by the PR. No fix was needed.
- I reviewed the input list and found a gap that I fixed in a8b6288. The script did not follow `import.meta.glob`. `/kit` loads its sections through `src/features/kit/registry.ts` (`./sections/*.tsx`), the palette loads `src/features/*/commands.ts`, and `src/app/feature-sources.ts` globs `/src/features/*/sources/*.ts`. Files those sections import were therefore treated as unrelated to `/kit`. Examples are `src/features/home/home-board.tsx`, `src/app/feature-screen-core.tsx`, `src/components/bento/`, and the home, charts, landing, account, admin, auth and core message areas. In a replay of the last 20 `develop` commits, 40f7f1c (#64) would have skipped the comparisons by mistake. With the fix there are 9 skips out of 20, down from 10.
- The fix expands glob patterns (relative, `/` and `#/` roots, `*` and `**`). The CLI prints `run` on any error or on a glob it cannot follow. It adds three unit cases, and README.md and the Vietnamese copy each get one sentence (the hash is recomputed and parity passes).
- Local checks passed: `biome ci`, `tsc --noEmit`, and `vitest run tests/unit/kit-comparison-inputs.test.ts` (17 passed).
- CI run 49120144469 on a8b6288 is all green, including `required`.
- The PR body now quotes the 2026-12-13 owner agreement ("Đồng ý merge (Khuyến nghị)") and contains the full input-list review, with residual risks: Tailwind scans the whole repository, and the imports of `src/server.ts` are not followed.

## PR #49 `chore/balance-end-to-end-shards`: balanced, green, marked ready

- I merged `origin/develop` into the branch (55460d1). In the conflicts, the docs take develop's text plus the area-folder rule. The README now says five shards and `--shard=N/5`. Develop's new specs moved to `account/`, `admin/` and `pwa/`, with only their import paths changed. Two path references to `account-screens.visual.spec.ts` were updated: in `docs/design-system.md` (plus the Vietnamese copy) and in a comment in `tests/e2e/signed-in/account.visual.spec.ts`.
- On both develop and the branch, `playwright test --list` gives 956 tests in 77 files, and the sorted lists are identical.
- CI skips draft PRs, so I had to mark #49 ready for review before any hosted run could start.
- Criterion: the slowest shard's e2e step is within 25 % of the five-shard mean, and is no slower than develop's slowest shard.
- Results:
  - Branch run 49121188133, attempt 1: 2.9 / 5.6 / 4.8 / 5.6 / 3.9 min (ratio 1.23).
  - Branch run 49121188133, attempt 2: 3.1 / 4.1 / 4.3 / 3.7 / 4.3 min (ratio 1.10).
  - Develop push runs: ratios 1.32, 1.13 and 1.78. Shard 4 is the slowest every time, at 5.4 to 8.6 min.
- Both attempts are green, including `required`. The measured table is in the PR body.

## Notes

- Whichever PR merges second needs another merge of develop, because both edit README.md and its Vietnamese copy.
- Cleanup: all worktrees I created were removed and no processes were left running.

## Follow-up after #75 was squash-merged (1f5ec9e)

- Merged `origin/develop` into #49 again with a normal merge (acc2ce2). Two conflicts:
  - `docs/vi/_root/README.md`: only the hash conflicted; recomputed, and parity passes.
  - `tests/e2e/home/home.a11y.spec.ts`: took develop's version (it adds a `readyKitScreen` wait) and changed its import path to `./support`.
- `biome ci` and `tsc` pass. `playwright test --list` shows 956 tests in 77 files on both develop and the branch, and the lists are identical.
- CI run 49123582609 is green, including `required`. All 956 tests ran (198 / 196 / 200 / 189 / 173 per shard) and the kit comparisons were not skipped.
- E2E step minutes per shard: 4.3 / 4.4 / 4.8 / 5.5 / 3.8. Slowest over mean is 1.21, against 1.23 and 1.10 in the two earlier attempts. Recorded in the PR body.
