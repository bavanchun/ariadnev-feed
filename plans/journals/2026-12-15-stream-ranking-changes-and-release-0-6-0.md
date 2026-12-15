---
title: "Stream ranking changes and release backend 0.6.0"
date: 2026-12-15
summary: The ranking event stream nearly shipped holding one PostgreSQL connection per open stream; review caught it, and backend 0.6.0 was released undeployed
---

# Stream ranking changes and release backend 0.6.0

## What happened
- Backend #87 added `GET /v1/rankings/events` and the `liveUpdates` root link. The first version passed CI and its own tests, yet each stream took the request-scoped `Dispatcher`, and `ModuleConnection` keeps its connection open until the scope ends. With production `max_connections=50`, about 40 open tabs would have starved every endpoint and the Ingestion host. The tests never limited the pool, so nothing failed.
- Fix: `RankingEventHub` keeps the 7 newest publications in memory, filled by the watcher; streams never touch the database. A regression test with `Maximum Pool Size=2` fails on the old code.
- Review also found that a client which never saw an event reconnects without `Last-Event-ID`, so the opening frame now carries the newest `id`. Lifetimes are jittered, and the start-up wait is bounded so Cloudflare never sees a silent stream.
- `TypedResults.ServerSentEvents` cannot write comment lines, so the framing is written by hand.
- Backend `v0.6.0` was released through #88 and #89 with the owner's quoted agreement, and is not deployed. The conformance gate fails only API-09 until the frontend syncs the contract.

## Lessons
- A long-lived request must not resolve scoped database services. Test long-lived endpoints with a small connection pool.

## Next steps
- Phase 8: frontend view models. Phase 9: contract sync (clears API-09), sources and the BFF stream route, which must reopen `EventSource` after a 429 or 503.
- Deployment of `v0.5.0` and `v0.6.0` still waits for `GITHUB_API_TOKEN` and the ASUS host.

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
