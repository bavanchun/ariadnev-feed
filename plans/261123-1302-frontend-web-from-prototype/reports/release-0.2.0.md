# Release 0.2.0 record (frontend)

Status: in progress. The release PR is open and not merged. This record is filled from facts known on 2026-11-26; every line marked pending is filled when the step happens.

## Branch, PRs and tag

| Step | State | Evidence |
|---|---|---|
| `release/0.2.0` cut from `develop` | Done | `dd6f3c5` (the squash merge of frontend #69), cut by the git agent on 2026-11-26 |
| Changelog generated | Done | `chore(release): generate the 0.2.0 changelog`, `a467998`; `git-cliff --unreleased --tag v0.2.0 --prepend CHANGELOG.md` with git-cliff 2.14.2; only `CHANGELOG.md` changed (54 added lines), the 0.1.0 section unchanged; 35 entries |
| Release PR into `main` | Open, not merged | [frontend #70](https://github.com/bavanchun/ariadnev-feed-frontend/pull/70) `chore(release): 0.2.0`; CI run 45773889620 |
| Merge into `main` with a merge commit | Pending | Waits for the gates below |
| Tag `v0.2.0` on the merge commit | Pending | |
| Merge-back PR `main` into `develop` | Pending | |

## Gates before the merge into `main`

| Gate | State | Evidence |
|---|---|---|
| Release PR CI green | Running | Run 45773889620 |
| `develop` CI green on `dd6f3c5` | Pending | Run 45773599071: `verify` failed on a unit-test timeout (`tests/unit/check-packages.test.ts`, 5000 ms) while the same tree passed `verify` in the #69 run (45766941681) and in #70's run; one rerun of that job approved by the project manager, the timeout unchanged, the cause filed as an issue |
| Phase 20 closed (fidelity review approved, docs merged) | Pending | This workspace closure PR; `reports/fidelity-review.md` counts not yet run |
| `scripts/check-conformance.sh` exits 0 | Pending | Run after the checkouts are updated |
| Owner's real GitHub sign-in recorded, every line yes | Pending (owner) | Sent on 2026-11-26 at 12:51 (MacBook, frontend `40f7f1c`) |
| Fresh-worktree gate on `dd6f3c5` | Pending | Phase 21 validation block |

## Agreement to merge into `main` (CORE-05)

Quoted in frontend #70 from the pre-grant of 2026-11-25, item 1, with the owner's verbatim selection.

## Known limits

Listed in frontend #70: #63, #65, #66 (admin frames), #67, #68, and the items in `release-0.2.0-notes-draft.md`.
