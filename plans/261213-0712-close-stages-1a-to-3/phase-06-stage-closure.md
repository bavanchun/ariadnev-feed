---
phase: 6
title: "Phase 6: Stage 1B and Stage 3 closure"
status: todo
priority: P1
effort: 0.5d
dependencies: [1, 2, 3, 4, 5]
---

# Phase 6: Stage 1B and Stage 3 closure

## Goal

Record the owner's real GitHub sign-in (#73), get the closure approved, and mark Stages 1B and 3 complete in the roadmap with evidence.

## Context

- #73 is owner-only: it uses the real GitHub OAuth App values on the owner's MacBook. The owner deferred it on 2026-11-26 ("phát hành trước, đăng nhập thật làm sau"). The checklist is `plans/261123-1302-frontend-web-from-prototype/reports/owner-sign-in-checklist.md` at workspace commit `60b2eb2`; it runs against a local backend, so it does not wait for the ASUS production host.
- Fidelity review: `plans/261123-1302-frontend-web-from-prototype/reports/fidelity-review.md` at `b48bfad^`. The removed plan gave approval to the project lead; the roadmap still says "until the fidelity review is complete and approved". <!-- Updated: Validation Session 1 - Claude approves closure, v0.2.1 approved -->
  Claude approves as project lead (owner decision 2026-12-13); the owner is invited to look.
- Stage 3 exit still notes that CI has no backend and does not run the web-to-API journey; that stays a recorded limit, not a blocker.

## Files to Modify

- `docs/roadmap/roadmap.md`, `docs/vi/roadmap/roadmap.md`
- A Stage 3 evidence file under `docs/roadmap/evidence/` (both languages) with: the #73 ten-line record (names, statuses, yes/no only; never tokens, cookies or codes), links to the merged PRs of phases 2-5, the fresh signed-in run counts, and the approval quote
- Frontend `CHANGELOG.md` on `release/0.2.1` (git-cliff) and the tag `v0.2.1`

## Tasks & Steps

1. Send the owner the #73 checklist with its start and stop scripts, refreshed for current `develop`; collect the ten-line record.
2. Run the full default suite, the reduced-motion project and the signed-in project once more on current `develop`; attach counts.
3. Write the closure review as project lead and send it to the owner as an invitation to look.
4. Workspace branch `docs/close-stages-1b-and-3`: write the evidence file and roadmap status in both languages.
5. `release/0.2.1` into `main` with a merge commit after the owner's in-session agreement, tag, merge back into `develop`.
6. Close #73; mark this plan complete.

## Verification

- `bash .policy/check-docs-parity.sh .`, `bash scripts/check-docs.sh`, `bash scripts/check-conformance.sh`
- Roadmap shows Stage 1A, 1B and 3 complete with dated evidence links

## Todo

- [ ] #73 record received, all ten lines yes
- [ ] Final suite counts recorded
- [ ] Closure review written by the project lead
- [ ] Roadmap and evidence updated in both languages
- [ ] Frontend v0.2.1 released and merged back

## Risk

If the owner's sign-in fails, the failure becomes a `bugfix/*` task before closure; the stage stays open until the record passes.
