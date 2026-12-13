---
phase: 6
title: "Phase 6: Stage 1B and Stage 3 closure"
status: in-progress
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

- `docs/roadmap/roadmap.md`, `docs/vi/roadmap/roadmap.md`: Stages 1B and 3 complete; rewrite the "Open frontend issues" line and give each carried item a home in a later stage (#83 with the admin API in Stage 5, #63 with the first digests or repositories source, #72, #82)
- A Stage 3 evidence file under `docs/roadmap/evidence/` (both languages), which is also the home of the #73 record, with:
  - the #73 ten-line record (names, statuses, yes/no only; never tokens, cookies or codes)
  - links to the merged PRs of phases 2-5 and the approval quote
  - the green develop push run on the release commit (per-shard counts) and the local signed-in run counts on merged develop
  - the standing exceptions: 32 admin frames failing until the admin API exists (#83); account frames checked by geometry (#86); `/` at 294.2 kB gzip against the 200 kB limit, accepted by the owner (#72); no Lighthouse rerun (hosted run 49104272854 replaced the full local run); the #63 end-to-end check deferred
- Frontend `CHANGELOG.md` on `release/0.2.1` (git-cliff) and the tag `v0.2.1`

## Tasks & Steps

1. Commit the plan state and the owner sheet (workspace #50). Send the owner the #73 sheet: `reports/owner-real-sign-in.vi.md` (English source `reports/owner-real-sign-in.md`) with `owner-real-sign-in-start.sh` and `owner-real-sign-in-stop.sh`; collect the ten-line record.
2. Fix the overlay flake #81 (two tests, `retries: 0`) before the release, without retries or longer timeouts.
3. Evidence runs: cite the green hosted push run on the release commit for the default and reduced-motion projects (CI runs both). Run the signed-in project once locally on merged develop, through `ak host gate --`: expect exactly the 32 `admin.visual.spec.ts` failures; any other failure blocks closure.
4. `release/0.2.1` into `main` with a merge commit after the owner's in-session agreement, tag `v0.2.1`, merge back into `develop`.
5. Write the closure review as project lead into the evidence file (not into a plan path), and the roadmap status, both languages, on branch `docs/close-stages-1b-and-3`; cite the `v0.2.1` tag and its CI run.
6. Close #73; mark this plan complete.

## Verification

- Pull `frontend/` and `backend/` to `origin/develop` first; `check-conformance.sh` reads the local checkouts
- `bash .policy/check-docs-parity.sh .`, `bash scripts/check-docs.sh`, `bash scripts/check-conformance.sh`
- Roadmap shows Stage 1A, 1B and 3 complete with dated evidence links

## Todo

- [ ] Plan state and owner sheet committed (workspace #50)
- [ ] #81 overlay flake fixed
- [ ] #73 record received, all ten lines yes
- [ ] Final suite counts recorded
- [ ] Closure review written by the project lead
- [ ] Roadmap and evidence updated in both languages
- [ ] Frontend v0.2.1 released and merged back

## Risk

If the owner's sign-in fails, the failure becomes a `bugfix/*` task before closure; the stage stays open until the record passes.
