---
phase: 1
title: "Phase 1: Prototype intake"
status: completed
priority: P1
effort: 0.5d
dependencies: []
group: A
repo: frontend
branch: chore/depth-v2-prototype
pr_title: "chore(prototypes): add the selected Depth v2 design prototype"
---

# Phase 1: Prototype intake

## Overview

Commit the owner's selected prototype `prototypes/depth-v2/` to the frontend repo unchanged, so every later phase and the visual comparison read the same frozen reference. Update `prototypes/README.md` so it says the prototype is a fidelity reference that tests may serve, and keep `prototypes/` outside Biome's scope, as the project lead approved (plan.md, Decisions recorded on 2026-11-23; ADR 0022 records it).

## Context

- Repo `frontend/`, branch from `origin/develop` (0db2e13 at plan time). The folder is untracked today; nothing else in the repo changes except `prototypes/README.md` and `biome.json`.
- Measured on 2026-11-23: `pnpm exec biome ci prototypes/depth-v2` reports 35 errors, 2,470 warnings and 852 infos. Biome's `files.includes` is `**` with exclusions for generated folders only, so adding the prototype makes the `verify` job fail.
- The prototype must stay byte-identical (owner instruction). Formatting or fixing it with Biome is not allowed.
- Excluding a folder from a check touches CORE-13. The exclusion of `prototypes/**` is approved by the project lead under the owner's delegated authority (2026-11-23) and phase 2 records it in ADR 0022. This phase does not wait for phase 2; its PR body quotes the approval.
- Rules: `.policy/core.md`, `frontend.md` (FE-08), `documentation.md`.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs` (README wording), `ak-code-review`.

## Files

Owns: `prototypes/depth-v2/**` (added, never edited), `prototypes/README.md`, `biome.json`.

## Requirements

1. All 19 prototype files committed exactly as they are (compare `shasum -a 256` of each file before and after `git add`).
2. `biome.json` excludes the whole `prototypes` folder with a `!!prototypes` entry in `files.includes`, next to the other generated or reference exclusions, with no other change (the approval covers `prototypes/**`, so a later prototype needs no new exception). The `noRestrictedImports` rule that forbids `src/` from importing `prototypes/` stays exactly as it is.
3. `prototypes/README.md` (it already holds English and Vietnamese sections) gains, in both languages: Depth v2 is the selected design direction; it is a fidelity reference; Playwright may serve it as static files to compare screens; it is never imported, built, formatted or edited; sample data in it never ships.
4. No other file changes.

## Implementation steps

1. Create the worktree: `git -C /Users/vchun/Codes/My-projects/AriadnevFeed/frontend worktree add /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/depth-v2-prototype -b chore/depth-v2-prototype origin/develop`.
2. Copy the folder from the main clone: `cp -R /Users/vchun/Codes/My-projects/AriadnevFeed/frontend/prototypes/depth-v2 prototypes/`. Record `find prototypes/depth-v2 -type f -exec shasum -a 256 {} + | sort` in the PR body.
3. Copy the approval line for the Biome scope from `plan.md` into the PR body draft.
4. Add `"!!prototypes"` to `files.includes` in `biome.json`.
5. Update `prototypes/README.md` in both language sections.
6. Run the validation below, including the boundary check.

## Todo

- [ ] Worktree and branch created
- [ ] Prototype copied unchanged, checksums recorded
- [ ] Recorded approval quoted in the PR body draft
- [ ] Biome exclusion added, import boundary rule untouched
- [ ] README updated in English and Vietnamese
- [ ] Validation green

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `chore/depth-v2-prototype`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `chore(prototypes): add the selected Depth v2 design prototype` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/depth-v2-prototype
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
pnpm playwright test
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
# boundary still enforced: this must FAIL, then revert the probe
printf 'import "../prototypes/depth-v2/core.js";\n' > src/boundary-probe.ts && pnpm biome ci; echo "exit=$?"; rm src/boundary-probe.ts
# prototype unchanged
diff -r /Users/vchun/Codes/My-projects/AriadnevFeed/frontend/prototypes/depth-v2 prototypes/depth-v2 && echo identical
```

## Done criteria (CORE-12)

- All commands above pass; the probe makes `biome ci` fail with the prototype message.
- CI green on the PR, including `policy` (docs parity) and `required`.
- `prototypes/README.md` updated in both languages; no other doc changes needed.
- PR body: checksums, the quoted approval, and a note that ADR 0022 (phase 2) records the decision.

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| Someone asks to fix the prototype's lint issues instead | A review comment | The decision stands: the prototype stays byte-identical and excluded; this phase never edits it |
| Secret scan flags prototype content | `lefthook run pre-commit` or the policy job reports a finding | Stop and report the finding to the project lead; do not add an allow rule |
| Large files slow the repo | Total 28,303 lines, no binaries | Acceptable |
