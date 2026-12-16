---
title: "Stage 2: Repository growth rankings"
description: "Discover candidate GitHub repositories, store daily star snapshots, publish daily, weekly and monthly growth rankings over /v1, show star history on repository pages and push ranking changes over SSE through the BFF."
status: in-progress
priority: P1
effort: 18d plus a 30-day data wait before closure
branch: develop
tags: [backend, frontend, api, data, sse, rankings, stage-2]
blockedBy: []
blocks: []
created: 2026-12-14
---

# Stage 2: Repository growth rankings

## Overview

Roadmap Stage 2 exit: "Candidate discovery and star snapshots produce daily, weekly and monthly rankings. Repository pages show star history, and SSE delivers ranking changes." Entry (Stage 1A complete) is met (`docs/roadmap/roadmap.md`, status of 2026-12-13).

What already exists, verified on 2026-12-14:

- Backend `develop` (after `v0.4.0`) has four module schemas, the outbox and inbox, the RSS poller in the Ingestion host and HAL-FORMS feed endpoints. No repository, snapshot or ranking code exists. Only the Ingestion container has public egress (`backend/deploy/host/compose.yaml:187-230`, networks `data` and `egress`); the API sits on `edge` and `data` only, so every GitHub call must run in the Ingestion host.
- Frontend `develop` already has the rankings, repository and compare screens, their kit fixtures and the chart components (`src/features/rankings/`, `src/features/repos/`, `src/components/charts/`). The routes for repository and compare already turn an API 404 into the not-found screen (`src/app/reject-unknown-item.ts`, frontend #80). The features `rankings`, `repositories` and `liveUpdates` are marked as expected relations (`src/lib/api/features.ts:26-37`). No source file exists for them, so the screens show their unavailable state.
- The screens' view models ask for data that star-count snapshots cannot give (unstars, the added/removed star flow, descriptions "in the visitor's language", related news). Decisions D10, D11 and D13 settle that.

## Phases

| # | Phase | Repo | Status | Effort |
|---|-------|------|--------|--------|
| 1 | [Owner decisions, ADRs and rule amendment](./phase-01-decisions-adrs-and-rule-amendment.md) | workspace | Done | 1d |
| 2 | [Repositories module and snapshot storage](./phase-02-repositories-module-and-storage.md) | backend | Done | 2d |
| 3 | [GitHub client, token and development stand-in](./phase-03-github-client-token-and-stand-in.md) | backend | Done | 2d |
| 4 | [Candidate discovery and star snapshot collection](./phase-04-discovery-and-snapshot-collection.md) | backend | Done | 3d |
| 5 | [Ranking computation and backend release 0.5.0](./phase-05-ranking-computation-and-release.md) | backend | Released, not deployed | 2d |
| 6 | [Rankings, repository and star-history API](./phase-06-rankings-and-repository-api.md) | backend | Done ([backend #86](https://github.com/bavanchun/ariadnev-feed-backend/pull/86)) | 2.5d |
| 7 | [Ranking changes over SSE and backend release 0.6.0](./phase-07-ranking-changes-over-sse.md) | backend | Released `v0.6.0`, not deployed ([evidence](../../docs/roadmap/evidence/backend-release-0-6-0.md)) | 2d |
| 8 | [Frontend view models for measurable data](./phase-08-frontend-view-models.md) | frontend | Done ([frontend #105](https://github.com/bavanchun/ariadnev-feed-frontend/pull/105)) | 1d |
| 9 | [Frontend sources, contract sync and live updates](./phase-09-frontend-sources-and-live-updates.md) | frontend | In progress | 2.5d |
| 10 | [End-to-end checks, evidence and Stage 2 closure](./phase-10-end-to-end-evidence-and-closure.md) | all | Pending | 1d + wait |

## Dependencies

- Phase 1 blocks every other phase: the ADRs and the answers to D1-D24 fix the schema, the formula and the contract.
- Backend phases run in order 2, 3, 4, 5, 6, 7. They share `RepositoriesServices.cs`, `IngestionHost.cs` and `Program.cs`, so they never run in parallel.
- Phase 8 needs only phase 1 and runs alongside phases 2-7. It touches frontend files only.
- Phase 9 needs phases 6 and 7 merged into backend `develop` (API-09: backend first, then `api:sync`) and phase 8 merged.
- Phase 10 needs phases 5, 7 and 9. Closure also needs 30 days of daily snapshots on the host that collects them (D12, D18), so release 0.5.0 ships early to start that clock.
- Each workspace docs change is made in the same phase as the behaviour it describes. Backend phases run one after another, so they never edit the same workspace file at the same time. Phase 8 changes no workspace docs.

## Release points

| Point | After | What ships | Gate |
|---|---|---|---|
| R1 backend `v0.5.0` | phase 5 | Discovery, snapshots, rankings computed and stored; no API change | Owner agreement in session (CORE-05), DATA-04 backup, k6 smoke |
| R2 backend `v0.6.0` | phase 7 | `/v1` rankings, repository, star history, SSE | Same gate; additive OpenAPI diff |
| R3 frontend `v0.3.0` | phase 9 | Live rankings, repository and compare pages | Owner agreement in session; local journey report |
| Stage 2 closure | phase 10 | Evidence and roadmap update | 30 days of data; monthly ranking published |

## ADRs and rule changes

- ADR 0037 "Collect star snapshots and rank repositories" covers the new module and schema, the partitioned snapshot table, retention, the ranking definition, the GitHub token and the outbound hosts (phase 1).
- ADR 0038 "Deliver ranking changes over server-sent events" covers the API stream, the database watcher instead of a broker fan-out, the BFF stream route and the connection limits (phase 1).
- API-02 gets one named exception for `text/event-stream`, with the owner's agreement (D17). No other rule changes, and `policy/` does not change.

## Test matrix

| Layer | Where | What it proves |
|---|---|---|
| Unit | backend `Domain.Tests`, `Application.Tests`; frontend `vitest` | Ranking rules and ties, window arithmetic, rate budget, search slicing, eviction and thinning, SSE framing, view mappers, the BFF stream route (phases 2-9) |
| Integration | backend `Ingestion.IntegrationTests`, `Api.IntegrationTests` (Testcontainers, stand-in) | Partitions, sweep idempotency and resume, job claims, GitHub limits and no token leak, ranking SQL on real PostgreSQL, HAL resources, ETag, cursors, 404s, SSE delivery, replay, cap and shutdown (phases 2-7) |
| Architecture | backend `ArchitectureTests` | Schema ownership and the Repositories module boundary (phase 2) |
| Contract | backend `Api.ContractTests`, `contract` jobs, `oasdiff` | Additive OpenAPI, root links, the event-stream operation, frontend sync (phases 6, 7, 9) |
| End to end | frontend `e2e` (CI, no backend); local `journey` | Kit states and the BFF stream with no API in CI. Locally: rankings, star history, compare, live refresh and the #63 404s (phases 8-10) |
| Load | backend `load/smoke.js` (k6) at R1 and R2 | Rankings, repository and star-history reads within thresholds. SSE load is covered by integration tests (phases 5-7) |

## Success criteria

- [ ] On the collecting host, discovery has added repositories from each approved source and the daily sweep covers at least 99% of active tracked repositories each day (metric `ariadnevfeed.repositories.sweep_coverage`).
- [ ] Day, week and month rankings are published for at least 30 consecutive as-of dates, then the month ranking appears once its baseline exists. The rows match the formula agreed in D6-D9 in the integration tests.
- [ ] `GET /v1` advertises `rankings`, `repositories` and `liveUpdates`. The new resources pass contract, integration and `oasdiff breaking` checks (no breaking change). The frontend `contract` job and `check-conformance.sh` API-09 pass after `api:sync`.
- [ ] The repository page shows the star-history chart from stored snapshots. An unknown repository and a compare list naming an unknown repository answer HTTP 404 with the not-found screen in both locales, in the local journey, which closes frontend #63.
- [ ] A published ranking reaches a connected browser through the BFF SSE route within 30 seconds of commit (journey check). Reconnecting with `Last-Event-ID` replays missed publications.
- [ ] The GitHub token never appears in logs, traces, problem responses or the database (integration test). It reaches only the Ingestion container.
- [ ] Six test layers are green in CI. Docs are updated in English and Vietnamese, and docs parity, `check-docs.sh` and `check-conformance.sh` pass.

## Open decisions for the owner

Each decision is answered in phase 1. The recommended default is applied only when the owner accepts it.

| # | Decision | Recommended default |
|---|---|---|
| D1 | Discovery sources | GitHub Search API plus GH Archive WatchEvent counts (ADR 0019), with GH Archive behind its own switch so it can be turned off alone |
| D2 | Candidate criteria | Search: `created:>=today-30d stars:>=50` and `stars:>=500 pushed:>=today-7d`; GH Archive: at least 25 WatchEvents in one UTC day; drop forks, archived, disabled and mirror repositories |
| D3 | Tracking cap and eviction | 50,000 active repositories; pause collection after 60 days with fewer than 10 net stars over 30 days and no top-1,000 place; keep the history |
| D4 | Snapshot cadence | One daily sweep for every tracked repository starting 00:00 UTC; no hourly hot set in Stage 2 |
| D5 | Day boundary | UTC (00:00 UTC is 07:00 Asia/Saigon); the UI shows times in the visitor's zone |
| D6 | Growth definition and order | Rank by absolute net star gain over a rolling window of 1, 7 or 30 days, recomputed daily; tie-break by higher growth percentage, then `owner/name` ascending |
| D7 | Minimums | A baseline snapshot must exist exactly at the window start and the gain must be at least 1; show growth percentage only when stars at window start are at least 100 |
| D8 | Ranking depth | The API lists the top 100; store the top 1,000 per run so repository pages can show a place |
| D9 | Previous rank | The place in the same window's run one day earlier |
| D10 | Unstars and star flow | Not measurable from count snapshots. Make them optional in the view models: hide the unstars figures when absent and draw daily net change instead of the added/removed flow. Kit fixtures keep the prototype figures, so the prototype comparisons stay unchanged |
| D11 | Description language | Show the GitHub description as published, unmarked by language, with no translation before the Stage 6 AI features |
| D12 | Star-history backfill | No backfill: history starts at the first snapshot, the page says "tracked since", and the month ranking appears after 30 days |
| D13 | Repository-page news and related repositories | News stays empty until Stage 4. Related repositories: up to four tracked ones sharing a topic (otherwise the language), ordered by week gain |
| D14 | Renamed, deleted or private repositories | Renamed: follow the node ID and resolve the old name to the new resource. Gone: answer 404, stop collecting and delete its snapshots after 30 days |
| D15 | GitHub token | Fine-grained token for public repositories, read only, on a dedicated machine account, with an expiry and a rotation runbook; Ingestion only |
| D16 | SSE audience and payload | Public and anonymous; each event is a "rankings published" notice and the client refetches; 1,000 connections per API instance; 15-minute stream lifetime |
| D17 | API-02 amendment | Allow `text/event-stream` for the `liveUpdates` relation only (ADR 0038 plus an edit to `docs/rules/api-contract.md`) |
| D18 | Where the 30 days of data accumulate | Production on ASUS once cut over. If the cutover is not done at R1, collect on the ASUS rehearsal stack and accept that data is reset at cutover |
| D19 | GitLab repositories | Defer to a later stage; Stage 2 schema is GitHub only |
| D20 | Abuse and star-farming | A manual exclusion list in configuration only; no automated detection in Stage 2 |
| D21 | Home tiles fed by rankings | Feed `top-repos`, `rising` and `languages` from rankings; leave `pulse` and `live` in their no-data state until their figures are defined |
| D22 | UUID v7 key on snapshot rows | Keep DATA-02 (about 25% more storage) rather than seek an ADR exception |
| D23 | Local journey data | A Debug-only development seeder (`--seed-repositories`, compiled out of Release) writes 40 days of stand-in history through the real snapshot store |
| D24 | Releases and closure approver | Backend 0.5.0 and 0.6.0, frontend 0.3.0, each with the owner's agreement; the owner approves the Stage 2 closure |

## Constraints

- No check, tolerance or test is weakened (CORE-13, TEST-02). Every fix proves its cause first (`ak-debug`).
- No plan IDs, phase numbers or rule codes in code, tests, migrations or commits (CORE-08).
- Pin anything new exactly and look it up first with `ak-docs-seeker` (CORE-09). The plan adds no runtime package. A test-only package needs the owner's agreement.
- Workflow edits need the owner's agreement (CORE-16). The plan needs none: new tests run inside the existing jobs.
- Heavy runs (backend integration tests, Playwright, k6) go through `ak host gate --`.

## Validation Log

### Session 1 (2026-12-14)

The owner delegated the open questions ("thắc mắc gì thì fable 5.2 quyết định giúp tôi"). Every row below was decided by Fable 5.2 under the owner's delegation. No row grants a merge into `main`, approves an ADR or creates an account.

Evidence gathered in this session: GitHub Search counts on 2026-12-14 (`stars:>=500 pushed:>=2026-12-07` 27,200; `created:>=2026-11-14 stars:>=50` 5,469; `stars:>=500` 127,638) and GH Archive for UTC day 2026-12-12 (24 files, 117 MB compressed, 4,685 WatchEvents over 3,446 repositories; 79 repositories with 5 or more, 28 with 10 or more, 4 with 25 or more).

| # | Decision | Outcome (decided by Fable 5.2 under the owner's delegation) |
|---|---|---|
| D1 | Discovery sources | ACCEPT. Search API plus GH Archive behind its own switch, as ADR 0019 approves. The archive is a hint only and its volume keeps falling, so the switch may be turned off later without a new decision |
| D2 | Candidate criteria | CHANGE (archive threshold only). The two search queries stay. The archive threshold drops from 25 to 5 WatchEvents in one UTC day, and a resolved repository needs at least 50 stars. Reason: at 25 the measured day admitted at most 4 repositories. All thresholds are configuration values |
| D3 | Tracking cap and eviction | CHANGE (behaviour at the cap). The 50,000 cap and the 60-day pause rule stay. At the cap a new candidate displaces the active repository with the lowest 30-day net gain that has been tracked for 30 days and holds no top-1,000 place, instead of being refused. Reason: the two queries match about 32,700 repositories on day one out of a pool of 127,638, so the cap can be reached before the first 60-day pause and would then block new fast-rising repositories |
| D4 | Snapshot cadence | ACCEPT. One daily sweep from 00:00 UTC, no hourly hot set |
| D5 | Day boundary | ACCEPT. UTC |
| D6 | Growth definition and order | ACCEPT. Absolute net gain over 1, 7 or 30 days; ties by growth percentage, then `owner/name` |
| D7 | Minimums | CHANGE (baseline). A missing baseline is taken as 0 when GitHub created the repository at or after the window start; growth percentage is then null. Otherwise the default stands: the baseline snapshot must exist, the gain is at least 1, and the percentage needs 100 stars at the start. Reason: under the default a repository created this week stays out of the week ranking for 7 days and the month ranking for 30. Zero is its true count at the window start, so nothing is invented (CORE-10) |
| D8 | Ranking depth | ACCEPT. API top 100, stored top 1,000 |
| D9 | Previous rank | ACCEPT. Same period, one day earlier |
| D10 | Unstars and star flow | ACCEPT. Optional in the view models; daily net change replaces the flow; kit fixtures unchanged |
| D11 | Description language | ACCEPT. As published on GitHub, no translation before Stage 6 |
| D12 | Star-history backfill | ACCEPT. No backfill. A period is still published only when its baseline date has snapshots, so the D7 change does not bring the month ranking forward |
| D13 | Repository-page news and related repositories | ACCEPT. News empty until Stage 4; up to four related repositories by topic, then language |
| D14 | Renamed, deleted or private repositories | CHANGE (clarified). `gone` is set only when GitHub reports the node as not found, never on another error. A `gone` repository is read again each day during the 30 days before its snapshots are deleted and returns to `active` if it answers. The rest stands. Reason: a repository made private for a day, or a partial GitHub outage, would otherwise be lost for good |
| D15 | GitHub token | ACCEPT the design: fine-grained, public repositories read only, with an expiry and a rotation runbook, Ingestion only. Creating the machine account and the token stays with the owner (see below) |
| D16 | SSE audience and payload | ACCEPT. Anonymous, notice-only events, 1,000 connections per instance, 15-minute lifetime |
| D17 | API-02 amendment | ACCEPT the route. One named exception for the `liveUpdates` relation, made through ADR 0038 and the edit to `docs/rules/api-contract.md`. No existing test is relaxed: the contract tests name their paths, and the new operation gets its own assertions. Errors on the stream stay Problem Details (API-04). The amendment merges only after the owner approves ADR 0038 (CORE-13, DOC-03) |
| D18 | Where the 30 days of data accumulate | CHANGE. Production on ASUS if cut over at R1; otherwise the ASUS rehearsal stack. At cutover the `repositories` schema is carried into production by dump and restore after a backup (DATA-04) instead of being reset. Reason: snapshots cannot be refilled, and a reset restarts the 30-day count. The owner confirms the restore at cutover |
| D19 | GitLab repositories | ACCEPT. Deferred; Stage 2 schema is GitHub only. ADR 0019 keeps GitLab in scope, and no roadmap stage owns it yet |
| D20 | Abuse and star-farming | ACCEPT. Manual exclusion list in configuration |
| D21 | Home tiles fed by rankings | ACCEPT. `top-repos`, `rising` and `languages` from rankings; `pulse` and `live` stay in the no-data state |
| D22 | UUID v7 key on snapshot rows | ACCEPT. DATA-02 is kept; no exception is sought |
| D23 | Local journey data | ACCEPT. Debug-only seeder and the Debug-only next-day route, compiled out of Release, as the development admin grant is |
| D24 | Releases and closure approver | ACCEPT the sequence: backend 0.5.0 and 0.6.0, frontend 0.3.0, and the owner approves the closure. Each merge into `main` needs the owner's agreement in the session of that release (CORE-05); this log grants none |

Also settled in this session:

| Item | Outcome |
|---|---|
| Snapshot retention (phases 1, 2, 4 and 6 cite it as "D13", which the table above uses for news and related repositories) | ACCEPT. Daily for 13 months, then Mondays only |
| Late-publication policy (phase 5) | ACCEPT. Wait for 99% coverage, retry every 15 minutes until 06:00 UTC, then publish with the coverage recorded and the late counter raised |
| Frontend #63 (phase 10) | Close it for the repository and compare checks and open a new issue for the digest check |

Kept for the owner:

1. Create the GitHub machine account and its fine-grained token, and provision it as `GITHUB_API_TOKEN` (D15). It is a personal account under GitHub's terms, which allow one machine account per person and forbid pooling tokens to exceed rate limits. The other choice is a token on the owner's own account, which needs no new account but puts that account at risk if GitHub ever suspends for API use. A classic token as fallback also needs the owner.
2. Approve ADR 0037 and ADR 0038 once written (DOC-03). ADR 0038 carries the API-02 exception, which CORE-13 reserves for the owner; the delegation settles the direction, not the text.
3. Agree to each release in its own session: backend `v0.5.0`, backend `v0.6.0`, frontend `v0.3.0` (CORE-05), and approve the Stage 2 closure.
4. GH Archive terms (D1). The site and its code are CC-BY-4.0 and MIT, but the project states that the dataset itself is not covered and "may be subject to third party rights". The plan uses it only to count events and stores no archive content. Record it in ADR 0037 and in the DEP-04 table, and include it in the Stage 9 legal review. The owner may switch it off at any time.
5. Confirm the `repositories` schema restore at the ASUS cutover (D18), and clear the ASUS rehearsal blockers that gate R1 (vault approval and the host gates in the ASUS plan).
6. Any spend. The plan adds none: storage stays on ASUS (about 2.5-3.5 GB a year at the cap), GitHub use is about 500 of 120,000 daily points, and GH Archive is about 117 MB a day of download.

Propagated to phase 4 (cap displacement, archive threshold and star floor, the `gone` rule, the measured archive size) and phase 5 (zero baseline for repositories created inside the window, its integration test case, the D18 host), and to the phase 10 risk row for D18. No effort change. The decision table above this log keeps the original recommended defaults; this log prevails where they differ.

### Session 2 (2026-12-14, owner approval)

| Item | Owner's answer |
|---|---|
| Workspace PR #60, 2026-12-14 20:31 Asia/Saigon | "Duyệt cả hai (Recommended)", meaning "Approve ADR 0037 and ADR 0038 including the API-02 exception; accept using GH Archive at event-count level only, with the legal review at Stage 9; switch both ADRs to Accepted and merge." |

This settles items 2 and 4 under "Kept for the owner" in session 1. It grants no release and no merge into `main`.

### Session 3 (2026-12-15, resume and exclusion binding)

| Item | Outcome (decided by Fable 5.2 under the owner's delegation; the owner approved the ADR 0037 amendment) |
|---|---|
| Resume of paused repositories | A repository paused after quiet days or displaced at the cap returns through normal admission after gaining at least `Eviction:PauseBelowGain` (10) stars since its last read before the pause, under the cap; history is kept and nothing is interpolated. Not chosen: meeting the admission criteria again |
| Exclusion binding | An exclusion binds to the GitHub node ID when the listed name first meets a candidate or tracked row; `excluded` rows take no place under the cap and never resume; removing a name does not lift it. Accepted residual risk: a rename before the listed name ever appears as a candidate |
| Owner approval of the ADR 0037 amendment | Approved by the owner in the working session on 2026-12-15 at 02:4x (Asia/Saigon), choosing verbatim: "Duyệt bổ sung (Recommended)", meaning "Approve the ADR 0037 amendment on resuming paused repositories and binding exclusions to the node id, accepting the residual risk; drop 'pending owner approval' and merge." |

### Session 4 (2026-12-15, release R1)

| Item | Owner's answer |
|---|---|
| Cut backend `v0.5.0` now, about 04:52 Asia/Saigon | "Release now (Recommended)". Released through backend #84, tagged `v0.5.0`, merged back through #85 ([evidence](../../docs/roadmap/evidence/backend-release-0-5-0.md)) |
| Token status for the deployment | "Not yet". The release stays undeployed until the owner provisions `GITHUB_API_TOKEN` and the ASUS host is ready, so the 30-day count of phase 10 has not started. Phase 6 goes ahead meanwhile |

This settles item 3 of "Kept for the owner" in session 1 for `v0.5.0` only. Items 1 and 5 stay open.

### Session 5 (2026-12-15, rankings API review)

| Item | Owner's answer |
|---|---|
| Problem type address for an unpublished ranking | "Giữ nguyên (Recommended)": keep `https://feed.ariadnev.com/problems/ranking-not-published`, and make `https://feed.ariadnev.com/problems/<slug>` the convention for every API problem type, recorded in `docs/rules/api-contract.md` |
| `excluded` repositories on the public API | "Giữ: ẩn, trả 404 (Recommended)": treated like `gone`; answer 404 and are left out of ranking pages, language totals and related repositories; other ranks are not renumbered |
| Unknown days in `dailyNetChange` | "Chấp nhận null (Recommended)": a day without a stored count is null, never 0; phases 8 and 9 draw a gap |

### Session 6 (2026-12-15, release R2)

| Item | Owner's answer |
|---|---|
| Cut backend `v0.6.0` now | "Release ngay (Recommended)", then: "Release ngay bản backend v0.6.0 (smoke test, nhánh release kèm changelog, gắn tag). Chưa deploy. Trước khi merge vào main thì hỏi tôi." |
| Merge into `main`, tag and merge back | "Đồng ý merge v0.6.0 (Recommended)", with API-09 left to the frontend sync of phase 9. Released through backend #88, tagged `v0.6.0`, merged back through #89 ([evidence](../../docs/roadmap/evidence/backend-release-0-6-0.md)) |

The Cloudflare stream check of phase 7 waits for the deployment.

<!-- slug: repository-growth-rankings -->
