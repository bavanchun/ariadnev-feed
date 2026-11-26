# Release 0.2.0 record (frontend)

Status: in progress. The release PR is open and not merged. This record is filled from facts known on 2026-11-26; every line marked pending is filled when the step happens.

## Branch, PRs and tag

| Step | State | Evidence |
|---|---|---|
| `release/0.2.0` cut from `develop` | Done | `dd6f3c5` (the squash merge of frontend #69), cut by the git agent on 2026-11-26 |
| Changelog generated | Done | `chore(release): generate the 0.2.0 changelog`, `a467998`; `git-cliff --unreleased --tag v0.2.0 --prepend CHANGELOG.md` with git-cliff 2.14.2; only `CHANGELOG.md` changed (54 added lines), the 0.1.0 section unchanged; 35 entries |
| Stage docs fix on the release branch | Done | `f4e0cf3` (`README.md`, `AGENTS.md` and their Vietnamese copies: service worker routes, story 404, signed-in checks) and `4db262d` (the formatter's table padding for the same files); committed directly on `release/0.2.0` by the project manager's decision |
| Release PR into `main` | Open, not merged | [frontend #70](https://github.com/bavanchun/ariadnev-feed-frontend/pull/70) `chore(release): 0.2.0`, head `4db262d`; CI run 45781510715 (runs 45773889620 and 45778686202 were superseded by the docs pushes; the second failed `verify` on the table padding fixed in `4db262d`) |
| Merge into `main` with a merge commit | Pending | Waits for the gates below |
| Tag `v0.2.0` on the merge commit | Pending | |
| Merge-back PR `main` into `develop` | Pending | |

## Gates before the merge into `main`

| Gate | State | Evidence |
|---|---|---|
| Release PR CI green | Done | Run 45781510715 on `4db262d`: every job green, 956 end-to-end tests passed, none failed |
| `develop` CI green on `dd6f3c5` | Done | Run 45773599071, attempt 2: the first attempt failed `verify` on a unit-test timeout (#71, 5000 ms unchanged) and one end-to-end shard on a kit-charts wait timeout while the host was loaded; the project manager approved one rerun of the failed jobs, and both passed |
| Phase 20 closed (fidelity review approved, docs merged) | Pending merge | `reports/fidelity-review.md` approved by the project lead on 2026-11-26 (open points listed in its section 7); docs in this workspace closure PR and on `release/0.2.0` |
| `scripts/check-conformance.sh` exits 0 | Done | Exit 0 on 2026-11-26 at 16:25 (43 pass, 5 not applicable) on workspace `9fc975e`, backend `fac003b`, frontend `dd6f3c5`, infra `76d4b04`, with `yq` 4.54.3 selected for the run (workspace #43); rerun after this PR merges |
| Owner's real GitHub sign-in recorded, every line yes | Pending (owner) | Sent on 2026-11-26 at 12:51 (MacBook, frontend `40f7f1c`) |
| Fresh-worktree gate on `dd6f3c5` | Pending | Phase 21 validation block |

## Agreement to merge into `main` (CORE-05)

Quoted in frontend #70 from the pre-grant of 2026-11-25, item 1, with the owner's verbatim selection.

## Known limits

Listed in frontend #70: #63, #65, #66 (admin frames), #67, #68, #72 (first-load script size of `/`), and the items in `release-0.2.0-notes-draft.md`.
