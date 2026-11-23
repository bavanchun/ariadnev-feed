---
phase: 11
title: "Phase 11: Policy bundle re-sync"
status: complete
priority: P2
effort: 0.25d
dependencies: [4]
group: C
repo: backend, infra
branch: chore/policy-bundle-font-licence (one per repo)
pr_title: "chore(policy): sync the shared policy bundle for font licences"
---

# Phase 11: Policy bundle re-sync

## Overview

The frontend plan's phase 2 adds `OFL-1.1` to the shared licence allow list in the workspace repo. GIT-06 then requires every child repo to regenerate `.policy/` from the merged workspace commit and move the pinned SHA of its `policy` job. The frontend plan does this for the frontend repo; this phase does it for backend and infra, so `check-conformance.sh` reports no repo behind before the exit evidence and the release.

## Context

- Read: `AGENTS.md`, `.policy/core.md` (CORE-15, CORE-16), workspace `docs/rules/git-workflow.md` (GIT-06, "Policy bundle").
- Entry condition: the workspace PR `chore(policy): record the web design system decisions and allow font licences` (frontend plan, phase 2) is merged into workspace `develop`. The orchestrator gets its merge commit SHA, called `POLICY_SHA` here, from the frontend plan's orchestrator or from `git -C <workspace> log origin/develop -1 --format=%H -- .github/workflows/policy.yml`. Without it, report `BLOCKED`; this phase blocks nothing except phase 10's conformance step.
- Backend `.github/workflows/ci.yml` is also edited by phase 4. Start only after phase 4's PR is merged (dependency 4).
- The pinned SHA today is `a1d9e274cd1306791929905dc66aeb912b521cc6` in both repos' `policy` job.
- Agreement to the one-line workflow edit is recorded in `plan.md` ("Policy bundle follow-on"); the PR body quotes it (CORE-16).
- `.policy/` is written only by `policy/sync.sh` (CORE-15). Never edit a file in it.

## Skills

`ak-cook`, `ak-worktree`, `ak-code-review`.

## Files owned

- Backend: `.policy/**` (generated), the `uses:` SHA of the `policy` job in `.github/workflows/ci.yml`.
- Infra: the same two things.

Nothing else changes. Two PRs, one per repo.

## Implementation steps

1. Worktrees on `chore/policy-bundle-font-licence` from `origin/develop` in backend and in infra.
2. A clean, detached workspace worktree at `POLICY_SHA`: `git -C /Users/vchun/Codes/My-projects/AriadnevFeed worktree add --detach <path>/policy-at-sha <POLICY_SHA>`.
3. For each repo: `bash <path>/policy-at-sha/policy/sync.sh <that repo's worktree>`.
4. For each repo: replace the old SHA with `POLICY_SHA` in the `policy` job's `uses:` line. Change nothing else in the workflow.
5. Validate, hand over both change sets, then remove the detached workspace worktree.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Leave every change uncommitted on `chore/policy-bundle-font-licence` in each repo; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens one PR per repo titled `chore(policy): sync the shared policy bundle for font licences` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the changed files and the PR body draft with the quoted agreement and `POLICY_SHA`.

## Validation

```bash
# in each repo's worktree
grep -n '^OFL-1.1$' .policy/licences-allowed.txt
grep -n "policy.yml@" .github/workflows/ci.yml          # shows POLICY_SHA
bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml dotnet     # use `opentofu` in infra
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
# backend only
dotnet restore AriadnevFeed.slnx --locked-mode
bash tools/check-packages.sh && bash tools/check-licences.sh
# afterwards, in the workspace main checkout
bash scripts/check-conformance.sh
```

Done (CORE-12): both PRs green, including the `policy` job's bundle-hash check; `check-conformance.sh` no longer reports backend or infra behind the bundle; no docs change (no behaviour or command changed).

## Risks

| Risk | Mitigation |
|---|---|
| The `policy` job is red after the bump (hash mismatch) | Re-run `sync.sh` from the exact `POLICY_SHA`; never edit `.policy/` by hand |
| The workspace policy changes again before this phase runs | Use the newest merged SHA that changed `policy.yml`'s hash constant; one re-sync covers all changes |
| The frontend plan's phase 2 is late | This phase waits; phases 5 to 8 do not. Phase 10 needs it only for its conformance step |

## Rollback

Revert the squash commit in the affected repo; the previous bundle and SHA return together.
