# Report: backend first slice and GitHub sign-in plan

Plan as first written: `plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md` (10 phases, about 14 worker-days). Order: group A (1, 2, 3 and 9 in parallel), then B (4), then C (5 and 6 in parallel), then D (7), then E (8), then F (10).

- Phase 1 (A): harden the outbox and inbox. Fixes #8 with a retry queue and dead-lettering for poison messages, and #9 by parking rows that can never publish. Carries trace context through the outbox and adds messaging metrics.
- Phase 2 (A): generalise the HAL-FORMS layer. Adds typed resources, content negotiation, strong ETag with 304, and the opaque cursor codec.
- Phase 3 (A): fixes #10. The public `/v1/health` becomes a cheap liveness check; readiness moves to the internal management port and reuses one broker connection.
- Phase 4 (B): one `DbContext` and schema per module, sharing a single transaction for outbox and inbox writes. Migrations run for every context. Adds the per-context migration check and the CI timeouts from #12 (needs the owner's agreement).
- Phase 5 (C): the Ingestion module polls approved RSS and Atom sources politely and writes a `FeedEntryDiscovered` outbox event per new or changed entry.
- Phase 6 (C): the Identity module. ASP.NET Core Identity plus the OpenIddict server under `/v1`, GitHub sign-in through the OpenIddict client, and the BFF client (authorization code with PKCE).
- Phase 7 (D): the Feed module consumes events idempotently into `feed.items`, provides the list and detail queries, and commits the owner-approved source.
- Phase 8 (E): `GET /v1/feed/items`, `GET /v1/feed/items/{id}`, `GET /v1/me` and the new root links. Regenerates OpenAPI (the contract the frontend syncs) and extends the k6 smoke test.
- Phase 9 (A): Renovate preset and configs for workspace, backend and infra, with GitFlow-compatible `chore/renovate-*` branch names. Updates DEP-05.
- Phase 10 (F): collects the exit evidence (RSS item in the API, Tempo trace, the owner's real GitHub sign-in, k6, Renovate PRs). Writes the ADRs (renumbered by the review, see below), the architecture overview, rule updates and translations.

## After the review of 2026-11-23

The senior review changed the plan; `plan.md` is the authority. In short:

- Two phases were added: phase 11 re-syncs the policy bundle in backend and infra after the font licence change (GIT-06), and phase 12 releases backend `v0.2.0`. The plan is now 12 phases, about 15.5 worker-days.
- The first RSS source is decided: web.dev Blog (CC BY 4.0, explicit RSS feed). Phase 7 commits it.
- Phase 6 also delivers a development-only sign-in (the GitHub stand-in behind an AppHost switch), requests no GitHub scope, tightens the return URL and end-session rules, and is sized at 3 days.
- Phase 5 adds an address guard and a decompressed-size limit to the feed fetcher.
- ADR numbers moved to 0025 (Renovate, written in phase 9), 0026 and 0027 (phase 10), because the frontend plan uses 0022 to 0024.
- Renovate keeps .NET packages below 11.0.0, waits three days after a release, and never merges without the owner's agreement (GIT-05).

Owner-only actions left: create the GitHub OAuth App and store its two values in the vault; install the Renovate app (after each repo's `renovate.json` is on `develop`); sign in once with a real GitHub account for the exit evidence. Everything else is handled by the project lead under the owner's delegated authority. No phase stalls on the owner: each finishes and tests the rest, then reports the blocker.

Open risks:
- OpenIddict may not accept an issuer with a `/v1/` path. Phase 6 tests this first and stops if it fails.
- The GitHub web provider may not be redirectable to the stand-in. The fallback is a generic OAuth registration for the stand-in; the owner's real sign-in covers the gap.
- EF Core may not share one transaction across several contexts. Phase 4 proves it before any module depends on it.
- Renovate branch names may not meet the kebab-case rule. Phase 9 checks them with a dry run.
- `__Host-` cookies on `http://localhost` work in Chromium and Firefox, not in Safari.
- The Data Protection key ring is not protected at rest until Stage 9.
- GIT-04 says an agent never merges into `main`; phase 12 follows the release decision and names the literal alternative.

Unresolved questions: none for the owner.

Status: DONE
Summary: The plan has 12 phases with a contract handshake for the frontend; the review's fixes are applied and `ak plan validate` passes.
Concerns/Blockers: Phase 6 has a design gate on OpenIddict accepting an issuer under `/v1/`. The owner's three actions gate only the last evidence items and the release.
