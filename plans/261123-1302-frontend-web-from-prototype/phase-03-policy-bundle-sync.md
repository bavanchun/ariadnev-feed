---
phase: 3
title: "Phase 3: Policy bundle sync"
status: completed
priority: P1
effort: 0.25d
dependencies: [2]
group: B
repo: frontend
branch: chore/policy-bundle-font-licence
pr_title: "chore(policy): sync the shared policy bundle for font licences"
---

# Phase 3: Policy bundle sync

## Overview

Bring the frontend's `.policy/` and the pinned workspace SHA in its `policy` CI job to the bundle merged in phase 2, as GIT-06 requires, so `check-packages.sh` accepts `OFL-1.1` font packages.

## Context

- Needs `POLICY_SHA` from phase 2 (the merged workspace `develop` commit).
- `.policy/` comes only from `policy/sync.sh` (CORE-15). The `policy` job in `.github/workflows/ci.yml` calls `bavanchun/ariadnev-feed/.github/workflows/policy.yml@<sha>` (currently `a1d9e274cd1306791929905dc66aeb912b521cc6`).
- Changing `ci.yml` needs agreement (CORE-16); it is recorded in plan.md ("Policy follow-on") and only the SHA moves.
- The same recipe applies to `backend` and `infra`; the backend plan's phase 11 does those. This phase changes the frontend only.

## Skills

`ak-cook`, `ak-worktree`, `ak-git` (hand-off notes only), `ak-code-review`.

## Files

Owns: `.policy/**`, the `uses:` SHA of the `policy` job in `.github/workflows/ci.yml`.

## Implementation steps

1. Worktree `/Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/policy-bundle-font-licence` on `chore/policy-bundle-font-licence` from `origin/develop`.
2. Create a clean workspace worktree at `POLICY_SHA`: `git -C /Users/vchun/Codes/My-projects/AriadnevFeed worktree add --detach /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed/policy-at-sha <POLICY_SHA>`.
3. `bash /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed/policy-at-sha/policy/sync.sh /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/policy-bundle-font-licence`.
4. Replace the old SHA with `POLICY_SHA` in the `policy` job's `uses:` line (the guard asks; the orchestrator answers with the recorded decision; quote that line in the PR body).
5. Validate, hand off, then remove the detached workspace worktree.

## Todo

- [ ] `.policy/` regenerated from `POLICY_SHA`
- [ ] Pinned SHA updated with the recorded agreement quoted
- [ ] Validation green; detached worktree removed

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `chore/policy-bundle-font-licence`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `chore(policy): sync the shared policy bundle for font licences` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/policy-bundle-font-licence
grep -n '^OFL-1.1$' .policy/licences-allowed.txt
bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml node
pnpm install --frozen-lockfile
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Done criteria (CORE-12)

- `.policy/SOURCE` checksum equals the workspace `POLICY_BUNDLE_SHA256` at `POLICY_SHA`; CI `policy` job green; `required` green.
- No docs change needed (no behaviour or command change).

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Policy job red after the bump | Hash mismatch error | Re-run `sync.sh` from the exact `POLICY_SHA`; never edit `.policy/` by hand |
| The guard question cannot be answered in the worker's session | The worker is stopped at the prompt | Report to the orchestrator; never bypass the guard and never edit the workflow through another tool |
