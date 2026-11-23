# 0019 Define the product scope and source eligibility

## Status

Accepted on 2026-11-22.

## Context

AriadnevFeed is a bilingual public developer product. Its ranking and news feeds depend on sources with different completeness, reuse terms and access limits.

## Decision

Deliver a curated tech feed, repository growth rankings, saved repositories and collections, daily digests, optional bring-your-own-key AI, and agent interfaces. Preserve a news item's original language and keep its metadata, permitted excerpt and original link. Use GitHub API star snapshots for growth scores and the Search API and GH Archive for candidate discovery. GH Archive is a discovery hint only. GitLab remains in scope for repository data, with its own API limits.

## Consequences

Stage the integrations in [the roadmap](../roadmap/roadmap.md). Start with approved RSS and later Hacker News, GitHub Releases and dev.to. Keep Reddit and Product Hunt disabled under the reviewed terms unless written permission is obtained. The research could not open Reddit's primary terms and those terms need direct confirmation before implementation. Ask Lobsters administrators before shipping, and keep Lobsters content out of AI processing pending permission.

## Rejected alternatives

- Use archived WatchEvents as ranking truth. They omit unstars and are incomplete.
- Use GitHub Trending pages as the primary source. The research found no documented stable API and observed restrictions on period filters.
- Ingest every public-looking feed immediately. Public access alone cannot establish permission to reuse it.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Data source and services research](../../plans/reports/researcher-261122-2159-data-sources-and-services.md)
- [Decision records phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
