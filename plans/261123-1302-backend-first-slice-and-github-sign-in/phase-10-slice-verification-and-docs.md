---
phase: 10
title: "Phase 10: Slice verification and documentation"
status: complete
priority: P1
effort: 1d
dependencies: [1, 2, 3, 4, 5, 6, 7, 8, 9, 11]
group: F
repo: workspace (docs), backend (AGENTS.md)
branch: docs/first-backend-slice (workspace and backend)
pr_title: "docs: record the first backend slice and GitHub sign-in"
---

# Phase 10: Slice verification and documentation

## Overview

Collect the Stage 1A exit evidence on a clean checkout of backend `develop`, and bring the evergreen docs up to the verified state: two ADRs (ADR 0025 on Renovate already landed in phase 9), the architecture overview, the roadmap status, the rules whose enforcement changed, and the backend `AGENTS.md`, each in English and Vietnamese (CORE-07, CORE-12, DOC-02).

## Context

- Read: workspace `AGENTS.md`, `.policy/core.md`, `docs/rules/{documentation,enforcement-matrix,data-and-messaging,observability,security,api-contract}.md`, `docs/architecture/overview.md`, ADRs 0007, 0010, 0011, 0012, 0019, the merged PR bodies of phases 1–9 (they carry the verified facts: OpenIddict issuer path result, RabbitMQ tracing finding, `EXPLAIN` result, approved source, local trace ID, Renovate dry-run names).
- Owner-only prerequisites 1 (GitHub OAuth App), 2 (Renovate install) and 3 (one real sign-in) are used here, in steps 7b and 9 only. Do every other step first. If one is missing, finish the report and the docs, mark that item "pending the owner", and report the blocker; do not stall and do not work around it (AGENT-03). Phase 12 (release) waits until the items are closed.
- The project lead approves ADRs 0026 and 0027 in the workspace PR and has put `ARIADNEV_WEB_CLIENT_SECRET` in the vault.
- The frontend plan's phase 20 edits some of the same workspace docs. The git agent merges workspace PRs one at a time; the later one rebases and refreshes the Vietnamese `source_sha256` values.
- The evidence report is a stateful record under this plan's `reports/` folder, not an evergreen doc.

## Skills

`ak-cook`, `ak-worktree`, `ak-test`, `ak-web-testing` (k6), `ak-vault` (loading AppHost secrets without printing them), `ak-docs`, `ak-mermaidjs-v11` (diagrams), `ak-code-review`.

## Part A: exit evidence (no repository changes except the report)

Run from a fresh worktree of backend `develop` after phase 8 merged. Track the processes you start and stop them at the end.

1. `dotnet restore --locked-mode && dotnet build -warnaserror && dotnet test --solution AriadnevFeed.slnx`: all green.
2. Load the AppHost secret parameters from the vault as documented in README "Sign-in"; never print values. Without the GitHub OAuth App, load only the BFF client secret and start with the stand-in.
3. `aspire run --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in` (background runner). Wait for all resources healthy.
4. **RSS path:** within one poll interval of the approved source (web.dev Blog), `curl -H 'Accept: application/prs.hal-forms+json' http://localhost:18081/v1/feed/items?limit=5` returns at least one item whose `_links.original.href` points at `https://web.dev/`; `GET` its `_links.self.href` returns the detail. Record the item ID and title (public content).
5. **Outbox and broker:** record `published_at IS NOT NULL` for that item's outbox row (query by event name and external ID in the payload), the RabbitMQ management view of `platform.events` (no backlog) and `platform.events.dead` (empty).
6. **Trace in Grafana:** open Grafana from the `otel-lgtm` resource, Explore → Tempo, search service `ingestion` and span `poll feed source`; open the trace containing that item's `send platform.events` and `process platform.events` spans and the Npgsql spans of the feed write. Record the trace ID and a screenshot saved to `reports/assets/` (no personal data visible).
7. **Sign-in, part a (development sign-in, no owner needed):** with the stand-in running, generate a PKCE pair locally, complete the authorization code flow in Chromium, exchange the code at `/v1/connect/token`, call `GET /v1/me`, refresh once, revoke the refresh token, call end session; record status codes only. **Part b (real GitHub, owner-only prerequisites 1 and 3):** restart the AppHost without `--github-stand-in` and with the GitHub parameters loaded; with the owner at the keyboard, in Chromium or Firefox (Safari refuses `Secure` cookies on `http://localhost`), generate a PKCE pair locally, open `http://localhost:18081/v1/connect/authorize?client_id=ariadnev-feed-web&response_type=code&scope=openid%20profile%20offline_access%20api&redirect_uri=http%3A%2F%2Flocalhost%3A3000%2Fauth%2Fcallback&code_challenge=<challenge>&code_challenge_method=S256&state=<random>` in a browser, sign in with GitHub, copy the `code` from the redirected URL (the BFF is not running, so the browser shows a connection error at `localhost:3000`; that is expected), exchange it at `/v1/connect/token` with `curl -u ariadnev-feed-web:<secret from vault>` without echoing the secret, call `GET /v1/me` with the access token, then revoke the refresh token. Record only status codes, the user UUID and the GitHub login with the owner's consent; never tokens.
8. **Load:** `k6 run load/smoke.js` passes; record the summary thresholds.
9. **Renovate:** confirm the dependency dashboard issue and the first Renovate PR per configured repo, and that no `renovate/configure` onboarding PR exists (or record "awaiting owner install").
10. **Conformance:** in the workspace, `bash scripts/check-conformance.sh` and `bash scripts/doctor.sh` green, with backend and infra on the current policy bundle (phase 11).
11. Stop the AppHost; confirm no orphan processes or containers from this run remain (`docker ps`, `lsof -i :18081`).
12. Write `reports/slice-evidence.md` with each item above, commands run, outcomes, IDs and links.

If any check fails, stop, run `ak-debug`, and report to the orchestrator; do not change product code in this phase.

## Part B: documentation

| File (English; Vietnamese copy under `docs/vi/` with a refreshed `source_sha256`) | Change |
|---|---|
| `docs/adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md` (new) | Modules `ingestion`, `feed`, `identity` with one schema each; shared connection and one transaction across module contexts; the Feed module owns a read model fed only by events; poll-and-record design (fetch outside the transaction, conditional GET, limits, backoff, row claiming); retry queue and dead-lettering limits for the inbox; parking of unpublishable outbox rows; trace context through the outbox; the fetcher's address guard and size limits; the recorded-permission fields every source needs, with web.dev Blog as the first approved source and why. Rejected: one `DbContext` for all modules; Feed reading the `ingestion` schema; fetching inside the transaction; changing `platform.events` arguments. |
| `docs/adr/0027-issue-tokens-to-the-bff-through-openiddict.md` (new) | Issuer and endpoints under `/v1/`; GitHub through the OpenIddict client web provider with no requested scope; first-party confidential BFF client with PKCE; token formats and lifetimes; refresh rotation; backend sign-in cookie; end session only with a valid ID token hint; the development sign-in (GitHub stand-in) and the guard that keeps it out of deployed environments; account link by numeric GitHub ID; no email in this stage; Data Protection keys in the `identity` schema; signing and encryption certificates from configuration; residual risk: key ring at rest unprotected until Stage 9. Rejected: separate identity service (ADR 0011), browser-held tokens (ADR 0014), endpoints outside `/v1`. |
| `docs/architecture/overview.md` | Add a "Modules and schemas" section with a Mermaid diagram (`platform`, `ingestion`, `feed`, `identity`; which host loads which module), a sequence diagram for the RSS path (poll → outbox → RabbitMQ → process → `feed.items` → API), and a sequence diagram for sign-in (browser, BFF, API authorize, GitHub, token exchange). Link ADRs 0026–0027. If the frontend plan's phase 20 already added its own sign-in sequence, extend that one instead of adding a second. |
| `docs/roadmap/roadmap.md` | Under the stage table, record Stage 1A as complete with the date and a link to `reports/slice-evidence.md` (or "open: pending the owner's sign-in" with the reason). Use the same wording pattern the frontend plan uses for Stages 1B and 3, whichever PR lands first sets it. |
| `docs/rules/data-and-messaging.md` | DATA-05 text: retry limits, dead-letter on poison, parking; DATA-01: shared transaction across module schemas. Enforcement column names the new integration and architecture tests. |
| `docs/rules/observability.md` | OBS-03: public liveness and internal readiness; note the `AriadnevFeed.*` activity sources and meters. |
| `docs/rules/security.md` | SEC-04 now has a backend test (sign-in cookie attributes in `Api.IntegrationTests`); the BFF cookie test stays with the frontend. SEC-03: the feed fetcher applies the address guard and the time and size limits, with its integration tests named. |
| `docs/rules/api-contract.md` | No rule change; add one sentence that OIDC protocol endpoints under `/v1/connect` and `/v1/.well-known` are described by the discovery document, not by OpenAPI. |
| `docs/rules/enforcement-matrix.md` (after phase 9's edit) | API-05, API-06 now have integration tests; SEC-04 backend part tested; DATA-01 has the schema-ownership architecture test; OBS-03 updated. |
| Backend `AGENTS.md` and `docs/vi/_root/AGENTS.md` | Module list and schema ownership; where module registrations live; "add a module context" steps; OIDC and feed endpoints pointer to README. |

`docs/README.md` needs no change unless it lists ADRs by name (it links the folder). Keep every file under 800 lines (DOC-04).

## Files owned

- Workspace: the files in the table above, their `docs/vi/` copies, `plans/261123-1302-backend-first-slice-and-github-sign-in/reports/**`, and the `status` fields of this plan's files.
- Backend: `AGENTS.md`, `docs/vi/_root/AGENTS.md`.

Two PRs: workspace `docs/first-backend-slice` and backend `docs/first-backend-slice`.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `docs/first-backend-slice` in the workspace repo and in the backend repo; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens one PR per repo titled `docs: record the first backend slice and GitHub sign-in` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
# workspace worktree
bash .policy/check-docs-parity.sh .
bash scripts/check-docs.sh
bash scripts/check-conformance.sh
bash scripts/doctor.sh
lefthook run pre-commit
# backend worktree
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): both PRs green; ADRs 0026 and 0027 approved by the project lead under the owner's delegated authority (approval quoted in the workspace PR); evidence report complete, or complete except items marked "pending the owner" with the blocker reported; plan status set to `complete` only when every acceptance criterion in `plan.md` is checked with evidence and phase 12 has released.

## Risks

| Risk | Mitigation |
|---|---|
| The approved source publishes nothing new during the check | The first poll ingests the feed's current entries; no wait for new posts is needed |
| Personal data in screenshots or the report | Record only what the owner agrees to; never tokens or secrets |
| Docs claim something no test proves | Each rule change names the test that enforces it; reviewer checks claims against the merged code |

## Rollback

Revert the docs PRs. The evidence report is a record; correct it with a follow-up commit rather than deleting it.
