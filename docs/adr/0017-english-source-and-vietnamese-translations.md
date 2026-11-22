# 0017 Keep English originals and Vietnamese translations

## Status

Accepted on 2026-11-22.

## Context

Both language audiences need maintained project documentation. When two versions drift, contributors need one source of authority and a visible freshness signal.

## Decision

Maintain the English original in `docs/` and the Vietnamese counterpart at the same relative path under `docs/vi/`. For root `README.md` and `AGENTS.md`, use `docs/vi/_root/`. The translation's opening YAML front matter records `source` as a repository-relative path and `source_sha256` as the SHA-256 of the whole English file. English governs when the two texts differ.

## Consequences

Update the translation and recompute the source hash after reviewing the English change. The parity check detects a missing translation or mismatch in source bytes. Semantic fidelity still requires review.

## Rejected alternatives

- Treat both versions as independently authoritative. A disagreement would have no clear resolution.
- Track translation freshness by a manually maintained date. Dates cannot establish which bytes were translated.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Workspace rulebook phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
