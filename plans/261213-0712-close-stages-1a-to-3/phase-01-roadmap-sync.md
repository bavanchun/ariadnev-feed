---
phase: 1
title: "Phase 1: Roadmap sync and Stage 1A closure"
status: done
priority: P1
effort: 0.25d
dependencies: []
---

# Phase 1: Roadmap sync and Stage 1A closure

## Goal

Make the roadmap match the evidence: close Stage 1A, record frontend `v0.2.0` as released, and add this plan as the route that closes Stages 1B and 3.

## Context

- Stage 1A exit (roadmap): one RSS item through outbox, RabbitMQ, Ingestion, PostgreSQL and the HAL-FORMS API; a Grafana trace; GitHub sign-in through OpenIddict; Renovate enabled. All passed on 2026-11-24 per `docs/roadmap/evidence/backend-first-slice-evidence.md`. The only open item was API-09, which now passes.
- The Stage 3 bullet still says release PR #70 is open and `v0.2.0` is unreleased. The tag exists and the back-merge is #74.

## Files to Modify

- `docs/roadmap/roadmap.md` and `docs/vi/roadmap/roadmap.md`
- `docs/roadmap/evidence/backend-first-slice-evidence.md` and its Vietnamese copy: add a dated line that API-09 passes, with the conformance command and result.

## Tasks & Steps

1. Workspace branch `docs/close-stage-1a` from `develop`.
2. Rerun `bash scripts/check-conformance.sh` and keep the API-09 lines as evidence (date and backend/frontend commit SHAs).
3. Roadmap: Stage 1A "Complete" with date and evidence link; Stage 3 bullet records `v0.2.0` released (tag, #70, #74) and still no production deploy of the web app; Stage 1B and Stage 3 point to this plan for their remaining items.
4. Update the Vietnamese copies and their `source_sha256`.
5. Run the checks, open the PR into `develop`, squash after CI.

## Verification

- `bash .policy/check-docs-parity.sh .`
- `bash scripts/check-docs.sh`
- `bash scripts/check-conformance.sh` (API-09 PASS on both repos)

## Todo

- [x] Conformance rerun and evidence recorded
- [x] Roadmap updated in both languages
- [x] PR merged into `develop`

## Success Criteria

The roadmap no longer lists any Stage 1A item as open, and no line contradicts the tags in the repos.
