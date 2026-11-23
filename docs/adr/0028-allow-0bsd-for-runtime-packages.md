# 0028 Allow 0BSD for runtime packages

## Status

Accepted on 2026-11-23, approved by the project lead under the owner's delegated authority. It amends ADR 0004 without editing it.

Decision line: "Approved by the project lead under the owner's delegated authority, 2026-11-23: allow 0BSD in both licence tiers."

## Context

Motion (ADR 0022) and `framer-motion` depend on `tslib`, the TypeScript runtime helper library, which carries the `0BSD` licence. The library tier (ADR 0004, CORE-01) did not list it, so the frontend package licence check failed. `tslib` ships to the browser, so it is a real distribution and belongs in the library tier. `0BSD` is OSI-approved and more permissive than MIT: it asks for no attribution. It was already present under development tooling, which the standalone tier covers.

## Decision

Allow `0BSD` in the library tier and in the standalone tier, which repeats every library identifier.

## Consequences

The licence is permissive, so no review rule changes. The shared policy bundle changes, so every repo re-syncs it and pins the new bundle hash.

## Rejected alternatives

- A package-scoped exception for `tslib`. The allow list cannot scope a licence to a package, as ADR 0024 notes.
- Dropping Motion. It would lose the layout animation and gestures the motion spec needs.

## Sources

- [ADR 0004 Apply two licence tiers](0004-apply-two-licence-tiers.md)
- [ADR 0018 Distribute shared policy](0018-distribute-shared-policy.md)
- [ADR 0022 Use the web design system stack](0022-use-web-design-system-stack.md)
- [ADR 0024 Allow OFL-1.1 for font packages](0024-allow-ofl-for-font-packages.md)
- [Dependencies and licences rules](../rules/dependencies-and-licences.md)
