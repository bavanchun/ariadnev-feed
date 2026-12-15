---
title: "Serve rankings, repositories and star history over the API"
date: 2026-12-15
summary: The Stage 2 read API shipped to backend develop after one review round; the 100-row latency check stays open until real data exists
---

# Serve rankings, repositories and star history over the API

## What happened
- Backend #86 added `GET /v1/rankings/{period}`, `GET /v1/repositories/{owner}/{name}` and its star history, with root links `rankings` and `repositories`. `oasdiff breaking` 1.39.0 found no breaking change, and CI passed.
- Dapper is not a backend dependency, so the reader uses parameterised Npgsql commands. A request costs a fixed number of commands: four for a ranking page, four for a repository and two for a star-history page.
- An independent review found nothing blocking. It found one Medium cost issue: the batched trend query read one shared date span for the whole page, so a page of an old run could read about 390 days per repository. A plain join did not fix it; the planner chose a hash join that scanned every partition. A lateral subquery over `unnest` with per-repository windows did, as EXPLAIN showed.
- A star-history cursor dated before `trackedSince` is not always invalid, because stored counts can predate the tracking day and the API's own `previous` links point at them. The guard rejects only windows with no stored count at or before them.
- The k6 smoke measured a 38-row page (p95 32.5 ms), because the local stand-in tracks 40 repositories. The 100-row latency criterion is still open.

## Decision
- Owner, 2026-12-15: problem types use `https://feed.ariadnev.com/problems/<slug>`; `excluded` repositories are hidden like `gone` ones, and other ranks are not renumbered; a day without a stored count is null in `dailyNetChange`, never 0. Recorded in workspace #67.

## Next steps
- Phase 7: ranking changes over SSE and backend release 0.6.0.
- The frontend runs `api:sync` against the new contract in phase 9.
- Deployment and the 30-day data wait still need `GITHUB_API_TOKEN` and the ASUS host.

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
