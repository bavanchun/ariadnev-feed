# Release 0.2.0 record (frontend)

Status: released on 2026-11-26. `release/0.2.0` is merged into `main` with a merge commit, tagged `v0.2.0`, published as a GitHub release and merged back into `develop`. The owner's real GitHub sign-in was not run before the release, by the owner's decision; it is tracked in frontend #73.

## Branch, PRs and tag

| Step | State | Evidence |
|---|---|---|
| `release/0.2.0` cut from `develop` | Done | `dd6f3c5` (the squash merge of frontend #69), cut by the git agent on 2026-11-26 |
| Changelog generated | Done | `chore(release): generate the 0.2.0 changelog`, `a467998`; `git-cliff --unreleased --tag v0.2.0 --prepend CHANGELOG.md` with git-cliff 2.14.2; only `CHANGELOG.md` changed (54 added lines), the 0.1.0 section unchanged; 35 entries |
| Stage docs fix on the release branch | Done | `f4e0cf3` (`README.md`, `AGENTS.md` and their Vietnamese copies: service worker routes, story 404, signed-in checks) and `4db262d` (the formatter's table padding for the same files); committed directly on `release/0.2.0` by the project manager's decision |
| Release PR into `main` | Merged | [frontend #70](https://github.com/bavanchun/ariadnev-feed-frontend/pull/70) `chore(release): 0.2.0`, head `4db262d`, CI run 45781510715 green (runs 45773889620 and 45778686202 were superseded by the docs pushes; the second failed `verify` on the table padding fixed in `4db262d`) |
| Merge into `main` with a merge commit | Done | `ad3e9f4` `chore(release): 0.2.0 (#70)` |
| Tag `v0.2.0` on the merge commit | Done | Annotated tag `f8f6cb3`, pointing to `ad3e9f4` |
| GitHub release | Done | [v0.2.0](https://github.com/bavanchun/ariadnev-feed-frontend/releases/tag/v0.2.0), published (not a draft or pre-release), with the known limits below |
| Merge-back PR `main` into `develop` | Done | [frontend #74](https://github.com/bavanchun/ariadnev-feed-frontend/pull/74) `chore(release): merge main back into develop`, merge commit `3c8149d` (parents `dd6f3c5` and `ad3e9f4`); `main` is an ancestor of `develop` |

The merge-back CI run 45848922680 failed two end-to-end tests on its first attempt, each a wait that ran out, on code identical to `dd6f3c5`: the bento board edit-mode comparison on tablet in dark (`home.visual.spec.ts`, 30 s test timeout) and the dialog's Escape and focus-return test (`overlays.spec.ts`, element not found). The failure reports could not be uploaded because the account's Actions artifact storage was full. The project manager approved one rerun of the failed jobs, with no timeout change; attempt 2 passed every job.

## Gates before the merge into `main`

| Gate | State | Evidence |
|---|---|---|
| Release PR CI green | Done | Run 45781510715 on `4db262d`: every job green, 956 end-to-end tests passed, none failed |
| `develop` CI green on `dd6f3c5` | Done | Run 45773599071, attempt 2: the first attempt failed `verify` on a unit-test timeout (#71, 5000 ms unchanged) and one end-to-end shard on a kit-charts wait timeout while the host was loaded; the project manager approved one rerun of the failed jobs, and both passed |
| Phase 20 closed (fidelity review approved, docs merged) | Done | `reports/fidelity-review.md` approved by the project lead on 2026-11-26 (open points in its section 7); docs merged in workspace #42 (`1a010b4`) and on `release/0.2.0` |
| `scripts/check-conformance.sh` exits 0 | Done | Exit 0 on 2026-11-26 at 18:28 (43 pass) after workspace #42 merged, on workspace `1a010b4`, backend `fac003b`, frontend `dd6f3c5`, infra `76d4b04`, with `yq` 4.54.3 selected for the run (workspace #43); its secrets row scans each repo's full history with gitleaks and passed for all four |
| Fresh-worktree gate on the release head | Done | Fresh worktree on `4db262d` (same product code as `dd6f3c5`): install, type check, `biome ci`, 622 unit tests, API client regeneration with a clean diff, production build, licence check (364 packages) and docs parity all exit 0; the full end-to-end suite 956 passed, 0 failed (941 chromium, 15 reduced-motion), one attempt each; ports 4142 and 4143 free afterwards. The pre-commit hook's secret scan covers only staged files, so the conformance history scan and the release PR's `policy` job are the secret-scan evidence |
| Owner's real GitHub sign-in recorded, every line yes | Waived by the owner | On 2026-11-26 at 22:22, relayed by the project manager: "phát hành trước, đăng nhập thật làm sau" (release first, do the real sign-in later) and "việc đăng nhập tôi tự test sau" (I will test the sign-in myself later). Tracked in frontend #73, assigned to the owner |

## Agreement to merge into `main` (CORE-05)

Quoted in frontend #70: the pre-grant of 2026-11-25, item 1, with the owner's verbatim selection, and the owner's two lines of 2026-11-26 above.

## Known limits

Listed in frontend #70 and in the GitHub release: the real sign-in not yet run (#73), #63, #65, #66 (admin frames), #67, #68, #72 (first-load script size of `/`), the language-switch fix measured only in Chromium, dashboard layouts saved on the device only, and the items not in this release.
