---
phase: 1
title: "Phase 1: Owner decisions, ADRs and rule amendment"
status: completed
priority: P1
effort: 1d
dependencies: []
---

# Phase 1: Owner decisions, ADRs and rule amendment

## Goal

The owner has answered D1-D24, and the answers are recorded in the plan's Validation Log. Two ADRs record the architecture they settle. The API contract rule allows the one event-stream relation. No code changes in this phase.

## Context

- DOC-03 asks for an ADR when a decision changes an architecture boundary, picks a technology or accepts a residual risk. Stage 2 does all three. It adds a module and schema, a partitioned table, a new outbound credential and two new outbound hosts. It also adds server-sent events through the BFF, and accepts the risks listed below.
- API-02 (`docs/rules/api-contract.md`) says responses use `application/prs.hal-forms+json` or `application/hal+json`. An SSE stream is `text/event-stream`, so the rule must name the exception, or the endpoint breaks it. Changing a rule needs the owner's agreement.
- The highest ADR number is `0036`. `0029` is absent, and the next number is `0037`.
- ADR 0019 already approves the GitHub API star snapshots for growth scores, and the Search API and GH Archive for discovery (GH Archive as a hint only). The new ADRs build on it and do not reopen it.

## Requirements

1. Hold a validation session. Ask D1-D24 one at a time, give the recommended default and its trade-off from `plan.md`, and record each answer in the Validation Log.
2. Propagate every answer that differs from the default to the phase files it touches (the "Decisions used" line of each phase). Raise or lower effort where needed.
3. Write `docs/adr/0037-collect-star-snapshots-and-rank-repositories.md` (status Proposed, then Accepted when the owner agrees). It records:
   - The `Repositories` module owns the `repositories` schema. Both hosts load it. Only the Ingestion host writes snapshots, discovery rows and rankings, and the API only reads.
   - `star_snapshots` is range-partitioned by month on `snapshot_date` through SQL inside the EF migration (DATA-03). Partitions are created two months ahead by the collector, with no default partition. Retention and thinning follow D13 (daily for 13 months, then Mondays only).
   - The ranking definition from D6-D9: rolling windows, the tie-break order, the minimums and the stored depth.
   - The GitHub token (D15): what kind of token it is, its scope, where it lives (`Repositories__GitHub__Token`, Ingestion only), its rotation, and the fact that it is never logged.
   - Outbound hosts `api.github.com` and `data.gharchive.org` go through `AddressGuard` with `UseProxy = false` and with the timeouts and size caps of phase 3 (SEC-03).
   - Job runs are claimed through a `job_runs` row with a unique key, so a second Ingestion instance cannot run the same sweep twice.
   - Rejected alternatives: GH Archive as ranking truth (ADR 0019); an hourly hot set (cost, D4); a separate read-model module fed by events (adds a hop for data that has one writer); interpolating missing baselines (invents numbers, CORE-10).
   - Residual risks: GitHub can change its point costs or secondary limits; history starts at first tracking (D12); a sweep that starts late shifts the window by hours.
4. Write `docs/adr/0038-deliver-ranking-changes-over-server-sent-events.md`. It records:
   - The API endpoint `GET /v1/rankings/events` (`text/event-stream`, anonymous, D16). The event ID is the as-of date, and the stream sends heartbeat comments every 20 seconds and a `retry` hint of 10 seconds. The stream closes after 15 minutes, and each API instance accepts at most 1,000 connections. Beyond that it answers 503 with `Retry-After`.
   - The API learns of a new publication by polling `repositories.ranking_publications` once every 15 seconds per instance, not per connection. It does not use a new RabbitMQ fan-out exchange or Valkey pub/sub. Reasons: publications happen once a day (D4), the database is the source of truth for replay, and the existing `platform.events` queue is a competing-consumer work queue (`BrokerQueues.cs:7`) that cannot fan out to several API instances without a topology change.
   - The BFF route `GET /api/live/rankings` streams the upstream response unchanged, so the browser never calls the backend (FE-02). `/api` is already outside service-worker caching (`frontend/src/pwa/cache-rules.ts:32`).
   - The connection cap is global per instance, never per client IP: every browser arrives from Cloudflare Worker addresses, so a per-IP cap would throttle everyone together.
   - Rejected alternatives: WebSockets (two-way, not needed); a Durable Object fan-out (more moving parts for one event a day); per-connection database polling.
   - Residual risks: Cloudflare idle timeouts and Worker streaming limits are to be confirmed with current docs in phase 9 `[UNVERIFIED]`, and a 15-minute server span shows up in traces for each stream.
5. Amend `docs/rules/api-contract.md` API-02: "…except the `liveUpdates` relation, which answers `text/event-stream` as ADR 0038 describes." Do it only after the owner agrees (D17).
6. Add Vietnamese translations under `docs/vi/` for both ADRs and the rule change, with fresh `source_sha256` (DOC-02).
7. Check whether `docs/rules/00-core.md` or `policy/` changes. Expected: neither changes, so `policy/sync.sh` is not needed. If either does change, follow GIT-06.

## Files

- Create: `docs/adr/0037-collect-star-snapshots-and-rank-repositories.md`, `docs/adr/0038-deliver-ranking-changes-over-server-sent-events.md`, and their `docs/vi/adr/` translations.
- Modify: `docs/rules/api-contract.md`, `docs/vi/rules/api-contract.md`, and this plan's `plan.md` and phase files (decision propagation only).
- Owned only by this phase. No other phase edits these ADRs. Later phases add facts to the architecture overview, not to the ADRs.

## Steps

1. Branch `docs/repository-rankings-decisions` in the workspace.
2. Run the validation session (requirement 1) and write the log.
3. Draft both ADRs from the answers. Link ADR 0019, 0026, 0009, 0014 and 0034.
4. Amend API-02 once D17 is agreed. Write the translations.
5. Run the checks below and open a PR into `develop`. Merge once CI is green (GIT-04).

## Verification

- `bash .policy/check-docs-parity.sh .`
- `bash scripts/check-docs.sh`
- `bash scripts/check-conformance.sh` (no new failure)
- `lefthook run pre-commit`

## Acceptance criteria

- [x] The Validation Log has an answer for every one of D1-D24, and the phase files agree with it.
- [x] ADR 0037 and ADR 0038 are Accepted, with an English source and a Vietnamese translation each.
- [x] API-02 names the event-stream exception, in both languages.
- [x] The docs checks are green and the PR is merged into workspace `develop`.

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The owner picks an hourly cadence (D4) | Medium | High: schema, cost and the SSE story change | Phase 2 schema note: an hourly series needs `captured_at` precision and its own table. Re-estimate cost and effort before phase 2 starts |
| The owner declines the API-02 amendment | Low | High: SSE cannot ship as planned | Fall back to an HAL "latest publication" resource polled by the BFF. The roadmap exit asks for SSE, so record the gap and ask again |

## Rollback

Docs only: revert the workspace PR. No code depends on this phase until phase 2 starts.
