# 0001 Record architecture decisions

## Status

Accepted on 2026-11-22.

## Context

AriadnevFeed spans several repositories and delivery stages. A contributor should be able to recover the reasoning behind decisions that outlive a task, including trade-offs that are invisible in code.

## Decision

Use an Architecture Decision Record (ADR) when a choice materially changes architecture, cross-repository or public contracts, governance, or a durable operating constraint. Capture the decision when accepted. Use the next sequential number in `docs/adr/NNNN-<kebab-case>.md` and retain the number if the decision is superseded.

Every ADR has six sections in this order. Status records acceptance or supersession. Context states the problem and constraints. Decision states the choice. Consequences explain the trade-offs. Rejected alternatives explain why other options lost. Sources point to the evidence. Give any library version its research verification date. Keep a matching Vietnamese translation as described in [ADR 0017](0017-english-source-and-vietnamese-translations.md).

## Consequences

A new ADR can supersede an earlier one and link back to it. Implementation plans track execution, and the rulebook owns instructions and enforcement.

## Rejected alternatives

- Rely on plans and chat history. They preserve task context but are difficult to use as a lasting decision index.
- Record every implementation detail. Routine local choices are easier to recover from code and tests.

## Sources

- [Decision records phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
