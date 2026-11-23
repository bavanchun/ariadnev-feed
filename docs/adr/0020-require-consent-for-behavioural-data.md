# 0020 Require consent for behavioural data

## Status

Accepted on 2026-11-22.

## Context

The public feed can function with topics and sources selected by users. Behavioural recommendations add reading, saving and starring history. The 2026-11-22 research records that Vietnam's Personal Data Protection Law No. 91/2025/QH15 took effect on 2026-01-01 and flags online behaviour as sensitive.

## Decision

Collect behaviour for recommendations only after explicit, purpose-specific opt-in. Record the consent and the terms version, let users withdraw, and delete the associated behavioural data upon withdrawal. Offer the default feed without requiring consent to tracking. Obtain qualified legal review before public launch.

## Consequences

Separate behavioural consent from account creation and test withdrawal and deletion in the personalisation stage. The legal review should cover applicable assessment and transfer duties and the treatment of cross-border hosting. This ADR records product decisions and research context. It provides no legal opinion.

## Rejected alternatives

- Collect behavioural history by default or bundle consent with account creation. This would defeat the user's ability to choose whether tracking occurs.
- Treat deletion as a change to the recommendation display only. The accepted design requires removing the behavioural data.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Data source and services research](../../plans/reports/researcher-261122-2159-data-sources-and-services.md)
- [Decision records phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
