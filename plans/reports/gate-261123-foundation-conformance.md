# Conformance gate: foundation scaffold and governance

Date: 2026-11-23. Worker p07a01. First run 2026-11-22 18:35Z to 19:20Z, re-verification after the repairs 2026-11-22 19:55Z to 20:20Z (see "Re-verification after the repairs"). Every check ran on a fresh clone in a temporary directory, never in a working checkout. The sections below record the first run as it was observed; the re-verification section records what changed.

## Verdict

**After the repairs:** all ten gate checks still pass on fresh clones, and all 17 rule-breaking probes now behave as expected (16 blocked, 1 detected by design). Every gate-integrity finding from the code review is fixed and verified; the three backend findings are accepted follow-ups to fix before the first real event type; the Low findings and one CI suggestion are open as post-release issues. The owner approved the milestone (answer a-p07-a01-08) and agreed to the four merges (answer a-p07-a01-10); `v0.1.0` is released in all four repositories (see "Release"). No probe left a branch, PR or commit behind.

**First run (before the repairs):** all ten gate checks passed and 16 of the 17 probes behaved as expected. One probe (badly named branch, empty commit) was only partly blocked, and the code review found two High and six Medium defects. The owner did not approve the milestone and ordered repairs (answer a-p07-a01-07, option B).

## Starting state

| Repo | develop at start | main |
|---|---|---|
| ariadnev-feed (workspace) | 3fb8c6e, later af9a7c8 (probe script PR #7 merged meanwhile) | 0d96ffa |
| backend | 3cdd763 | c16274f |
| frontend | d8272df, later 38d2b7d (contract sync PR #2) | c16274f |
| infra | 45ca972, later 18a982c (enforce PR #2) | c16274f |

## Gate checks

| # | Check | Result | Evidence (command, short output) |
|---|---|---|---|
| 1 | Build from scratch | PASS, with a host caveat | `git clone` workspace, `bash scripts/bootstrap.sh`: three repos cloned on `develop`, `sync hooks: pre-push, pre-commit, commit-msg` in all four, doctor 13 rows 0, exit 0. With the host defaults the first run exited 1 (`node 26.8.2 does not match 24.22.3`, `pnpm 12.8.1 does not match 12.21.0`, `aspire missing from PATH`); doctor did its job, the host was not on the pinned tools. Passing run used node 24.22.3, pnpm 12.21.0, Aspire 17.0.0 on PATH. |
| 2 | API contract sync | PASS | `pnpm api:sync` on `chore/sync-api-contract`: `contract taken from backend origin/develop at 3cdd763 (sha256 907d0663...)`, `openapi/SOURCE` has `source=backend`. Local `biome ci` 0, `tsc --noEmit` 0, `vitest run` 9 passed, `build` 0, Playwright 5 passed, `check:packages` 299 packages ok. Frontend PR #2: `policy`, `verify`, `contract`, `e2e`, `licences`, `required` all green, squash-merged, develop 38d2b7d. The generated model files changed shape (root resource types); no application code used the old names. |
| 3 | Backend | PASS | `dotnet restore --locked-mode`; `dotnet build AriadnevFeed.slnx -warnaserror`: 0 warnings, 0 errors; `dotnet format --verify-no-changes`: exit 0; `dotnet test`: `total: 16, failed: 0, succeeded: 16` across six projects (real Postgres, Valkey, RabbitMQ containers). `aspire run`: api, ingestion, postgres, valkey, broker, otel-lgtm, platform Running and Healthy, backup Exited, migration Finished. AppHost stopped afterwards (SIGTERM to pid 48778), no containers left. |
| 4 | Load | PASS | `k6 run load/smoke.js` against the live API: exit 0; `checks 3920 of 3920`, `http_req_failed rate=0.00%`, `p(95)=4.05ms` (limit 100 ms). |
| 5 | Frontend | PASS | Same run as check 2 on the synced client; also `pnpm check:packages` exit 0. |
| 6 | Infra | PASS | `tofu validate`: `Success! The configuration is valid.` Full `tofu plan -detailed-exitcode`: `No changes.` exit 0 (before and after enforcement). |
| 7 | CI on `develop` push | PASS | Latest `push` run on `develop`: workspace af9a7c8 (docs, scripts, policy, required success), backend 3cdd763 (contract, integration, policy, licences, build, required), frontend 38d2b7d (licences, verify, contract, policy, e2e, required), infra 45ca972 (verify, policy, required). All `required` = success. |
| 8 | Enforce the required check | PASS, after one fix | Infra PR #2 sets `enforce_checks = true`. CI went red first (see "Found and fixed"), a test fix was added with the coordinator's approval (answer a-p07-a01-01, option C), then green and squash-merged: infra develop 18a982c, issue infra#3 closed. Four applies, one repository per owner question, each plan `0 to add, 2 to change, 0 to destroy`, the only added lines per ruleset being `required_status_checks` with `context = "required"`: infra (answer a-p07-a01-02), backend (-03), frontend (-04), workspace (-05). After each apply: `gh api repos/bavanchun/<repo>/rules/branches/{develop,main}` lists `deletion,pull_request,non_fast_forward,required_status_checks` with contexts `["required"]`, and a targeted re-plan reported `No changes`. Final untargeted `tofu plan -detailed-exitcode`: `No changes.` exit 0. No `.tfplan` file left on disk. |
| 9 | Conformance | PASS | `bash scripts/check-conformance.sh` on a fresh clone with child installs: exit 0, 12 rows per repo (48 in all), 43 `PASS`, 5 `N/A` (outside repo scope), no row at code 1 or 2. |
| 10 | ADR vs rules | PASS | Version and name pairs in `docs/adr/` and `docs/rules/` compared by script: no conflicting version for any shared name. ADR 0015 table (Biome 2.6.8, TypeScript 7.0.2, router 1.170.46, Vitest 5.1.1, Playwright 1.65.1, Orval 8.48.0, Paraglide 3.2.2) equals `frontend/package.json`; `.opentofu-version` 1.13.9 and Aspire 17.0.0 match ADR 0013 and 0016; `global.json` SDK 10.0.400 matches ADR 0005. ADR 0013, 0015 and 0016 each record the phase 3, 4 and 5 results (verification date 2026-11-22). |

## Rule-breaking probes

Every probe ran on a throwaway branch or clone. Probe PRs were closed and their branches deleted; the final check showed only `develop` and `main` and zero open PRs in all four repos, `develop` and `main` at the SHAs listed above.

| # | Probe | Expected | Observed | Result |
|---|---|---|---|---|
| 1 | Commit `update stuff` (CORE-03) | `commit-msg` rejects | `commit message rejected (CORE-03): subject must look like 'type(scope): summary'...`, exit 1, no commit | BLOCKED |
| 2 | Branch `my-branch`, push (CORE-02) | `pre-push` rejects | With a file change: `git push --dry-run` rejected by `branch-name`, exit 1. With only an empty commit: both pre-push commands print `(skip) no matching push files` and the push was **accepted** (remote branch created, then deleted by me). | PARTIAL, issue workspace#8 |
| 3 | Empty commit straight to develop (CORE-04) | GitHub refuses | `scripts/probe-push-refusal.sh` for all four repos on `develop` and `main`: `PASS: GitHub rules rejected the direct push to <branch>` exit 0, 8 of 8. | BLOCKED |
| 4 | Rules of develop and main (CORE-04) | `non_fast_forward`, `deletion` | `gh api repos/bavanchun/<repo>/rules/branches/<branch>`: both present on all 8 pairs, plus `pull_request`; `required_status_checks` now on all 8. No real force push tried. | BLOCKED |
| 5 | PR `feature/probe-main-target` into main (CORE-02) | `policy` red at branch check | `branch rejected (CORE-02): a pull request into main must come from release/x.y.z or hotfix/x.y.z, not 'feature/probe-main-target'` (frontend PR #4). | BLOCKED |
| 6 | PR with a red job (CORE-13) | merge locked | Backend PR #4 (`contract` red): `mergeStateStatus: BLOCKED`; `gh pr merge 4 --squash`: `the base branch policy prohibits the merge`; PR stayed open, develop unchanged. | BLOCKED |
| 7 | Remove a job from `needs` of `required` (CORE-16) | `policy` red at CI contract | `CI contract violation (CORE-16) in .github/workflows/ci.yml: job 'required' needs [contract,e2e,policy,verify] but the other jobs are [contract,e2e,licences,policy,verify]` (frontend PR #5). Owner answer a-p07-a01-06, scripted edit in scratch clone. | BLOCKED |
| 8 | Remove the `policy` job (CORE-16) | CI may be green, conformance flags it | Frontend PR #6: `required`, `verify`, `contract`, `e2e`, `licences` all pass (no `policy` job). `check-conformance.sh` on that branch: exit 1, `Policy bundle | CORE-15 | 1` and `Pinned policy SHA | CORE-16 | 1 | Pin the policy job to the workspace reusable workflow at a full commit SHA.` Other rows 2 (blocked behind the bundle check). | DETECTED |
| 9 | Fake secret in a commit (CORE-06) | gitleaks refuses | Random `ghp_`-shaped value (never printed): `leaks found: 1`, `exit status 1`, no commit. | BLOCKED |
| 10 | `Domain` references another project (matrix) | architecture test red | Literal Domain to Infrastructure fails earlier: `error MSB4006: circular dependency` in `dotnet restore` (Infrastructure already depends on Domain through Application), PR #2 red in every job. The equivalent non-cyclic violation (Domain to Contracts, lock files regenerated): `ArchitectureTests.LayerTests.ProjectReferencesOnlyPointTowardAllowedLayers(project: "Domain", allowed: [])` failed, `Expected: [] Actual: ["..\AriadnevFeed.Contracts\AriadnevFeed.Contracts"]` (backend PR #7). | BLOCKED (deviation: Contracts instead of Infrastructure) |
| 11 | MediatR 12.5.0 (CORE-01) | `licences` red | With regenerated lock files: `Forbidden NuGet package: MediatR`, `Forbidden NuGet package: MediatR.Contracts`, exit 1 (backend PR #6); `DomainHasNoRuntimePackage` also failed in `build`. A first attempt without lock files failed on `NU1004` and was discarded as not meaningful. | BLOCKED |
| 12 | Hand edit of `api/openapi/v1.json` | `contract` red | Backend PR #4: `contract` failed, `build` and `integration` passed. | BLOCKED |
| 13 | Import from `prototypes/` into `src/` | `verify` red | The commit was stopped earlier by the lefthook `biome` pre-commit: `lint/style/noRestrictedImports ... Prototypes are design aids and are never imported from src/.` The CI `verify` job was not reached, because getting a PR needs a hook bypass, which CORE-13 forbids. `biome ci` in `verify` runs the same rule. | BLOCKED (earlier layer) |
| 14 | Edit English `AGENTS.md` only (CORE-07) | `policy` red at bilingual step | `docs parity (CORE-07): docs/vi/_root/AGENTS.md is stale: source_sha256 'f255b270...' does not match AGENTS.md (8507204f...)` (frontend PR #3). | BLOCKED |
| 15 | Edit `.policy/core.md`, regenerate `CHECKSUMS` (CORE-15) | `policy` red | `CORE-15: .policy/ does not match the pinned bundle (expected f99536a5..., got fe490595...). Regenerate it with policy/sync.sh; never edit it by hand.` (frontend PR #7). | BLOCKED |
| 16 | `gh pr merge` into main in Claude Code (CORE-05) | agent hook asks | Synthetic PreToolUse payload fed to `.policy/hooks/agent-guard.sh`: base main returned `ask: CORE-05: merging into main (base: main) needs the project owner's agreement...`; a develop-based PR returned no decision (allowed). Nothing was executed, as authorized. | BLOCKED (shown on the guard script, no live prompt) |
| 17 | `LEFTHOOK=0 git commit` in Claude Code (CORE-13) | agent hook denies | Live: `PreToolUse:Bash hook error: CORE-13: LEFTHOOK is switched off. Do not bypass the git hooks.` | BLOCKED |

Totals: 15 blocked, 1 detected (probe 8), 1 partial (probe 2).

## Found and fixed during the gate

- Infra `tofu test` failed once `enforce_checks = true` because the test `required_check_is_off_by_default` inherited the value from `settings.auto.tfvars`. Proven locally (9 passed with `false`, 8 passed and 1 failed with `true`). Issue infra#3. Fixed in PR #2 with one commit that sets `enforce_checks` explicitly in both runs (false asserts no required check on either ruleset, true asserts `required` on both); no assertion removed. The owner chain approved it (coordinator answer a-p07-a01-01).
- `DOTNET_SYSTEM_NET_DISABLEIPV6=1` makes `aspire run` fail after 120 s (`Polly TimeoutRejectedException` in `KubernetesService`): do not set it for the AppHost (p03 used it for `dotnet restore` only).

## Security and code review

- Security scan on all four repos: `gitleaks git` over the full history exit 0, `actionlint` exit 0, `zizmor --offline --min-severity medium` exit 0; `dotnet list package --vulnerable --include-transitive`: 0; `pnpm audit`: `No known vulnerabilities found`. Package name and licence checks were already green in CI.
- Code review of `main..develop` (reader agent, read-only, report `plans/reports/code-reviewer-261123-0210-foundation-main-develop-review.md`): 0 Critical, 2 High, 6 Medium, 5 Low. I verified H1 in the source.

| Id | Repo | Finding | Issue |
|---|---|---|---|
| H1 | infra | `tools/review-plan.sh` truncates nested diffs to 117 characters; a plan that only removes `required_status_checks` prints two identical strings and `plan accepted`. The four enforcement plans were therefore checked by reading the full plan text (only `required_status_checks` lines were added) and by `gh` after each apply, not by the script output alone. | infra#4 |
| H2 | backend | Inbox dead-letters a message on the first transient failure (at-most-once, DATA-05 promises at-least-once) | backend#8 |
| M1 | workspace | CI contract check passes a `required` job that can never fail; kind and file trusted from the caller | workspace#10 |
| M2 | workspace | Commit and PR-title check skips all rules for `Merge ` and `Revert "` subjects | workspace#11 |
| M3 | frontend | Licence check ignores SPDX parentheses and `WITH` exceptions | frontend#8 |
| M4 | workspace | Conformance "Rulesets" check does not look at `pull_request` or `required_status_checks` | workspace#12 |
| M5 | backend | One unpublishable outbox row blocks later events | backend#9 |
| M6 | backend | Public `/v1/health` opens a new RabbitMQ connection per request | backend#10 |
| Low | workspace, backend | Guard gaps (`git push origin HEAD` on develop, shortened flags, edits to `lefthook.yml` or `.claude/settings.json`); develop merge-commit check runs after the merge; pre-push checks the local branch, not the pushed ref; conformance accepts a hook with a wrong matcher; backend CI jobs have no `timeout-minutes` | none (listed here) |

## Re-verification after the repairs

Owner decision of 2026-11-22T19:27:31Z (option B): milestone not approved, repairs first. Repairs merged by the coordinator: workspace PR #14 (a1d9e27; closes workspace#8, #10, #11, #12 and adds the Apache-2.0 WITH LLVM-exception licence pair, owner decision 2026-11-23, and the workspace scripts in `AGENTS.md`), policy re-sync and re-pin to a1d9e27 in backend#11 (252da43), frontend#10 (18e096d), infra#6 (c69e4ca), infra PR #5 (beda17d, closes infra#4), frontend PR #9 (fefca71, closes frontend#8; adds devDependencies `@effected/spdx` 0.20.0 and `effect` 4.1.5). Develop heads: workspace a1d9e27, backend 252da43, frontend fefca71, infra c69e4ca; `main` unchanged (workspace 0d96ffa, others c16274f). Latest `push` run on each `develop` was green, including `required`. Workspace issue #12 stayed open only because its closing keyword did not apply; I verified it and closed it.

Fresh clone of the workspace at a1d9e27, `scripts/bootstrap.sh` exit 0 (doctor all rows 0 with the pinned tools).

| Item | Result | Evidence |
|---|---|---|
| Check 6, infra | PASS | `tofu validate` valid; `tofu test` `9 passed, 0 failed`; full `tofu plan -detailed-exitcode`: `No changes.` exit 0 |
| Check 8, enforcement | PASS | `gh api repos/bavanchun/<repo>/rules/branches/{develop,main}` on all 8 pairs: `deletion,non_fast_forward,pull_request,required_status_checks` |
| Check 9, conformance | PASS | `scripts/check-conformance.sh` exit 0, 48 rows, 43 PASS, 5 N/A, none failing |
| Frontend after the SPDX change | PASS | `biome ci` 0, `tsc --noEmit` 0, `vitest run` 45 passed (was 9), `build` 0, Playwright 5 passed, `check:packages` 301 packages pass |
| New policy tests | PASS | `scripts/test-policy-hooks.sh`, `scripts/test-conformance-rulesets.sh`, `scripts/test-probe-push-refusal.sh` each exit 0; infra `tools/tests/review-plan.test.sh` all passed |
| Probe 2 (empty commit, bad branch) | FIXED | `git push --dry-run origin my-branch` with only an empty commit: `branch-name.sh` runs and the push is refused, exit 1 (workspace#8). Remote branch list unchanged. |
| Probe 1 | BLOCKED | `update stuff`: `commit message rejected (CORE-03)`, exit 1 |
| M2 commit title | FIXED | Commit with subject `Merge anything I like` plus a `Co-authored-by: Claude` line: rejected by the hook. A genuine `Merge branch 'develop' into ...` subject still passes. PR titled `Merge the new feed parser` (frontend PR #16): `policy` red, `commit message rejected (CORE-03)` (workspace#11). |
| Probe 3 | BLOCKED | `scripts/probe-push-refusal.sh` on all four repos, `develop` and `main`: PASS, exit 0, 8 of 8 |
| Probe 5 | BLOCKED | Frontend PR #17 `feature/probe-main-target` into main: `branch rejected (CORE-02)` |
| Probe 7 | BLOCKED | Frontend PR #11: `CI contract violation (CORE-16)... job 'required' needs [contract,e2e,policy,verify] but the other jobs are [contract,e2e,licences,policy,verify]` |
| M1 weak `required` step | FIXED | Frontend PR #12 (step `echo "$RESULTS success"`): `CI contract violation (CORE-16)... job 'required' must have exactly one step that runs: echo "$VAR" \| jq -e 'all(. == "success")' with VAR set to ${{ toJSON(needs.*.result) }}` (workspace#10) |
| Probe 8 | DETECTED | Frontend PR #13 without the `policy` job: `required` and all other jobs green. `check-conformance.sh` on that branch: exit 1, `Policy bundle | CORE-15 | 1` and `Pinned policy SHA | CORE-16 | 1`, other rows 2. |
| Probe 14 | BLOCKED | Frontend PR #15: `docs parity (CORE-07): docs/vi/_root/AGENTS.md is stale` |
| Probe 15 | BLOCKED | Frontend PR #14: `CORE-15: .policy/ does not match the pinned bundle (expected a37c5419..., got 815564e8...)` |
| H1 review-plan | FIXED | Read-only what-if plan with `-var enforce_checks=false` (never applied, plan file deleted): `plan REFUSED: ... ruleset weakens the required_status_checks rule` for both rulesets, with full-path diffs such as `rules[0].required_status_checks[0].required_check[0].context: "required" -> (absent)`, exit 1 (infra#4) |
| M4 rulesets row | FIXED | Test script passes (5 cases fail on the old code, none now); the live row requires `pull_request` and `required_status_checks` with context `required` and passes on all four repos (workspace#12) |
| M3 licence parser | FIXED | `vitest` 45 tests including the SPDX cases; `check:packages` passes on 301 packages (frontend#8). Not probed with a real PR. |

The probes not re-run (4, 6, 9, 10, 11, 12, 13, 17) do not depend on anything the repairs touched, except 11 and 12 which run in backend CI whose policy pin moved to a1d9e27 and was green on the re-sync PR. All seven probe PRs were closed and their branches deleted; afterwards every repo showed only `develop` and `main`, zero open PRs, and the SHAs above.

## Open items

- Accepted follow-ups by the owner, fix before the first real event type exists (commented on the issues): backend#8 (inbox dead-letters on the first transient failure), backend#9 (one unpublishable outbox row blocks later events), backend#10 (public `/v1/health` opens a RabbitMQ connection per request).
- Low findings from the review, not part of the repairs and not re-checked except L3: guard gaps (`git push origin HEAD` while on `develop`, shortened flags, edits to `lefthook.yml` or `.claude/settings.json`); develop merge-commit check runs after the merge and only on the tip; the pre-push branch-name check validates the local branch, not the pushed ref (re-observed: `git push --dry-run origin HEAD:Bad_Name` from a valid branch is accepted locally; CI still catches it at PR time); conformance accepts a hook with a wrong matcher; backend CI jobs have no `timeout-minutes`. Filed as post-v0.1.0 follow-ups: workspace#16 (guard gaps), #17 (merge-commit check at pull request time), #18 (pre-push ref name), #19 (conformance hook matcher) and backend#12 (CI timeouts).
- CI suggestion, needs the owner's agreement (CORE-16), filed as workspace#20: run the new policy test scripts in the workspace CI so a regression in the checks is caught by a pull request.

## Not verified

- Whether a ruleset can filter a pull request by its source branch (plan question 5): still covered only by the `policy` job.
- Real force push and branch deletion were not tried (rules only read, by decision).
- The state lock object `github/terraform.tfstate.tflock` was not seen while held (p02 and p05 recorded the refusal message only).
- Probe 13 was not exercised in CI (blocked by the local hook first). Probe 16 was shown on the guard script, not as a live prompt.
- The rollback of `enforce_checks` (PR setting `false`, reviewed apply) was not exercised.
- Playwright ran on Chromium only. The AppHost was not run on Linux.

## Residual risks (ADR 0003 and plan)

- A PR defines its own CI and the required approvals are 0 (shared account): a PR can drop the `policy` job. Probe 8 confirmed CI stays green and only `check-conformance.sh` reports it.
- The agent guard only works in Claude Code; other tools rely on git hooks, CI and this gate.
- The required check uses `integration_id = 0` (any source); pinning the GitHub Actions app id would be stricter.

## Deviations and tooling

- Pins: Orval 8.48.0 instead of 8.49.0; frontend pins policy 31cc02f while backend and infra pin 6f51136 (both ancestors of develop); broad fine-grained PAT (ADR 0016). All accepted. No new deviation from this phase. Tools used: tofu 1.13.9, k6 2.4.0, Aspire 17.0.0, node 24.22.3, pnpm 12.21.0 (installed with `npm install --save-exact pnpm@12.21.0` into a scratch directory), dotnet SDK 10.0.401, lefthook 2.2.2, gitleaks 8.30.1, actionlint 1.7.12, zizmor 1.32.0.
- The `AGENTS.md` follow-up (list the workspace scripts under "Before you finish") is done in workspace PR #14.
- New since the first run: frontend devDependencies `@effected/spdx` 0.20.0 and `effect` 4.1.5 (SPDX parser), and the Apache-2.0 WITH LLVM-exception licence pair; both were arranged by the coordinator under the owner decision.
- Tooling corrections: `dotnet restore` stalled over 8 minutes once on an IPv6 NuGet handshake; stopping it and running `DOTNET_SYSTEM_NET_DISABLEIPV6=1 dotnet restore AriadnevFeed.slnx --locked-mode` in the backend clone fixed it (for restore only; the same variable breaks `aspire run`).
- Non-blocking suggestions: reword the `packages-denied` header; add a CORE-08 grep over code; make `doctor.sh` print how to select the pinned node, pnpm and aspire (a hint such as `fnm exec`); pin `integration_id` for the required check; add `timeout-minutes` to backend CI.

## Release

The owner approved the milestone and, after the four pull requests were green, agreed to merge them (the agreement text is pasted in each pull request body, CORE-05). Each repository: `release/0.1.0` cut from `develop`, `CHANGELOG.md` generated with git-cliff 2.14.2, pull request into `main`, merge commit, annotated tag `v0.1.0` on the merge commit, then a merge-back pull request from `main` into `develop` merged with a merge commit.

| Repo | Release PR | Merge commit on `main` (tag `v0.1.0`) | Merge-back PR | `develop` after |
|---|---|---|---|---|
| workspace | #21 | cf628f8 | #22 | 4ffc53b |
| backend | #13 | d43aa17 | #14 | 947008a |
| frontend | #21 (first attempt #18 closed) | b3fd01a | #22 | 0db2e13 |
| infra | #7 | 8b1734e | #8 | f9e8d9e |

`git merge-base --is-ancestor origin/main origin/develop` exits 0 in all four, only `develop` and `main` exist, and no pull request is open.

One defect surfaced at release: the frontend git-cliff template swallowed newlines, so the generated changelog failed Biome in the release pull request. The coordinator authorised a one-file fix (frontend#19, PR #20, squash-merged), after which the release branch was cut again from the new `develop`. The other three repositories were not affected. The plan status is synced and the journal entry is `plans/journals/2026-11-23-foundation-conformance-gate-and-v010-release.md`.
