---
phase: 20
title: "Phase 20: Fidelity review, docs and stage closure"
status: completed
priority: P1
effort: 1d
dependencies: [19]
group: G
repo: frontend, workspace
branch: "frontend: docs/web-design-system-guide; workspace: docs/web-shell-stage-closure"
pr_title: "frontend: docs: document the design system, BFF and fidelity checks; workspace: docs(roadmap): close Stage 1B and the Stage 3 web shell"
---

# Phase 20: Fidelity review, docs and stage closure

## Overview

Run every check across the whole app, give the project lead one side-by-side fidelity report to review (the owner is invited to look; nothing waits for that), settle any tolerance questions with the project lead, bring the docs up to date in both languages in both repos, and close roadmap Stage 1B and the Stage 3 web shell with evidence.

## Context

- If the backend is late, this phase may run after group E (dependency 18 instead of 19) with every contract-dependent item marked "pending contract" in the report; Stage 3 then stays open and a short follow-up closes it after phase 19.
- Notes collected in earlier PRs for this phase: storage keys and cookies (`av-theme`, `av-motion`, `av-rail`, `av-shortcuts-single`, `av-palette-recent`, `av-home-layout:v1`), status page path, component rules.
- The backend plan's phase 10 edits some of the same workspace docs (`docs/roadmap/roadmap.md`, `docs/architecture/overview.md`, `docs/rules/security.md`, `docs/rules/enforcement-matrix.md`). The git agent merges workspace PRs one at a time; the later one rebases and refreshes the Vietnamese `source_sha256` values. If that phase already added a sign-in sequence diagram, extend it with the BFF steps instead of adding a second.
- Owner-only actions used here: the one real GitHub sign-in through the BFF (needs the GitHub OAuth App) and the Renovate install. Do everything else first; if one is missing, mark that item "pending the owner" in the report and report the blocker. Phase 21 waits for the sign-in.
- Workspace docs to update: `docs/roadmap/roadmap.md` (Stage 1B and 3 status with evidence links), `docs/architecture/overview.md` (BFF, session store, availability from the root resource, sequence for sign-in), `docs/rules/frontend.md` (FE-06 enforced by the token parity, raw-colour and arbitrary-value tests; FE-07 enforced by the reduced-motion project; FE-02 and FE-03 by the journey checks), `docs/rules/security.md` (SEC-04: the BFF cookie test in the signed-in journey is named), `docs/rules/enforcement-matrix.md` rows for those rules, and every Vietnamese translation with a fresh `source_sha256`.

## Skills

`ak-cook`, `ak-worktree`, `ak-test`, `ak-web-testing`, `ak-docs`, `ak-mermaidjs-v11` (sign-in sequence in the architecture doc), `ak-code-review`, `ak-project-management` (plan status sync).

## Files

Frontend: `docs/design-system.md`, `docs/vi/design-system.md`, `README.md`, `AGENTS.md`, `docs/vi/_root/**`, `tests/e2e/visual/tolerances.ts` (only changes the project lead approved in this phase).
Workspace: `docs/roadmap/roadmap.md`, `docs/architecture/overview.md`, `docs/rules/frontend.md`, `docs/rules/security.md`, `docs/rules/enforcement-matrix.md`, their `docs/vi/` translations, `plans/261123-1302-frontend-web-from-prototype/**` (status and a `reports/fidelity-review.md`).

## Requirements

1. Run the full default suite, the reduced-motion project and, against the local backend with the development sign-in, the journeys and the `signed-in-visual` project; collect every prototype, product and diff image into one HTML Playwright report.
2. Write `reports/fidelity-review.md` in the plan folder: per route, kit section and kit screen entry, the mismatch ratio, tolerance, the cell and geometry results, a link to the images, and a one-line note; list every mask and clip with its reason; list the icons redrawn as owned SVGs; list routes still showing the unavailable state and the stage that brings them; record the first-load JavaScript size (gzip) of `/`, `/feed` and `/home` from the build output and a Lighthouse run of `/` (performance, accessibility, layout shift). A first load of `/` above 200 kB gzip, or any layout shift on first paint, is investigated and either fixed through a `bugfix/*` task or explained in the report.
3. Review: the orchestrator presents the report to the project lead, who approves, asks for fixes (sent back as `bugfix/*` tasks), or approves specific tolerance changes, quoted in the PR. The orchestrator also sends the report to the owner as an invitation to look.
3a. Real sign-in (owner-only): with the backend started without the stand-in and the GitHub parameters loaded, the owner signs in once through `/sign-in` in Chromium or Firefox; record status and the cookie attributes, never tokens.
4. Frontend docs: `docs/design-system.md` final (tokens, components, motion spec, fidelity process, storage keys and cookies, unavailable-state rule, how to add a screen); README and AGENTS commands current (ports, visual, a11y, reduced-motion, signed-in, journey, icon script).
5. Workspace docs per the Context list; architecture doc gets a Mermaid sequence for sign-in through the BFF.
6. Renovate: `renovate.json` is in the repo since phase 4. Confirm the workspace preset has merged; if the owner has installed the app, confirm the dependency dashboard issue exists, no `renovate/configure` PR exists and the first PR targets `develop` on a `chore/renovate-*` branch; otherwise record "configured, awaiting install".
7. Plan: mark phases complete with PR links; plan status complete only when Stage 3 evidence exists and phase 21 has released.

## Implementation steps

1. Frontend worktree on `docs/web-design-system-guide`, workspace worktree on `docs/web-shell-stage-closure`; ports `E2E_PORT=4140 PROTOTYPE_PORT=4141`.
2. Run the suites; build the report; hand it to the orchestrator for the project lead.
3. Apply only tolerance changes the project lead approved; route fixes to new tasks.
4. Update docs in both repos and both languages; run the checks; hand off two PRs.

## Todo

- [x] All suites run; report assembled
- [x] Project lead's review recorded; owner invited
- [x] Owner's real sign-in recorded, or reported as pending (pending by the owner's decision, frontend #73)
- [x] Admin guard with a real session: the sign-in callback takes `roles` only from the /v1/me response's roles field, and a missing or non-array field becomes []; a unit test shows a /v1/me body without roles gives a session that `isAdmin` rejects; a signed-in member e2e spec (403 and `private, no-store` on the eight admin paths, the 403 screen on /admin) passes with a member storage state from the backend development sign-in on the local stack, in a CI gap; the owner's real sign-in stays the final check
- [x] Frontend docs updated (EN and VI)
- [x] Workspace roadmap, architecture and rules updated (EN and VI)
- [x] Plan status synced

## Roles and hand-off

- Worker: Claude Sonnet, started by the Opus orchestrator. Read plan.md sections "Execution roles", "Coordination rules" and "Design guardrails" first. Leave every change uncommitted on `docs/web-design-system-guide` in the frontend repo and `docs/web-shell-stage-closure` in the workspace repo; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens two PRs into `develop`: frontend `docs: document the design system, BFF and fidelity checks`, workspace `docs(roadmap): close Stage 1B and the Stage 3 web shell`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
# frontend
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed-frontend/web-design-system-guide
pnpm install --frozen-lockfile
pnpm typecheck
pnpm biome ci
pnpm vitest run
pnpm build
E2E_PORT=4140 PROTOTYPE_PORT=4141 pnpm playwright test
E2E_PORT=4140 PROTOTYPE_PORT=4141 pnpm playwright test --project=reduced-motion
API_BASE_URL=http://localhost:18081 OIDC_ISSUER=http://localhost:18081/v1/ OIDC_CLIENT_ID=ariadnev-feed-web E2E_PORT=3000 PROTOTYPE_PORT=4141 pnpm playwright test tests/e2e/journey tests/e2e/auth-flow
API_BASE_URL=http://localhost:18081 OIDC_ISSUER=http://localhost:18081/v1/ OIDC_CLIENT_ID=ariadnev-feed-web E2E_PORT=3000 PROTOTYPE_PORT=4141 pnpm playwright test --project=signed-in-visual
pnpm check:packages
bash .policy/check-docs-parity.sh .
lefthook run pre-commit

# workspace
cd /Users/vchun/Codes/My-projects/.worktrees/ariadnev-feed/web-shell-stage-closure
bash .policy/check-docs-parity.sh .
bash scripts/check-docs.sh
lefthook run pre-commit
bash scripts/check-conformance.sh
```

## Done criteria (CORE-12)

- Both PRs green in CI; the project lead's review quoted; docs current in English and Vietnamese in both repos.
- Roadmap shows Stage 1B done and Stage 3 web shell done (or "open: pending contract" with the reason).

## Risk assessment

| Risk | Sign | Response |
|---|---|---|
| The review finds the product looks worse than the prototype somewhere | Review notes | Fix tasks before closure; never close with a known regression |
| Storage states contain live session cookies | Files near the repo | They live in the git-ignored `.auth/` folder or outside the repo; delete them after the run |
