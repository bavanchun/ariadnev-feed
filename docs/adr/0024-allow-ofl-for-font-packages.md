# 0024 Allow OFL-1.1 for font packages

## Status

Accepted on 2026-11-23, approved by the project lead under the owner's delegated authority. It amends ADR 0004 without editing it.

## Context

The product self-hosts three font families through Fontsource packages, which carry the `OFL-1.1` licence. The library tier (ADR 0004, CORE-01) did not list it. Fonts are shipped to the browser, so they are a real distribution and belong in the library tier, not in development dependencies.

## Decision

Allow `OFL-1.1` in the library tier for font files and for the packages that only distribute them. The decision does not open the tier to OFL-licensed code. `OFL-1.1` is also listed in the standalone tier, which repeats every library identifier.

## Consequences

The allow list cannot scope a licence to a package kind, so the scope is kept by review and by the comment in `licences-allowed.txt`. The shared policy bundle changes, so every repo re-syncs it and pins the new bundle hash.

## Rejected alternatives

- The Google Fonts CDN. It adds a third-party request on every visit and breaks the offline PWA.
- Listing the font packages as development dependencies to use the standalone tier. It would hide a real distribution.

## Sources

- [ADR 0004 Apply two licence tiers](0004-apply-two-licence-tiers.md)
- [ADR 0018 Distribute shared policy](0018-distribute-shared-policy.md)
- [ADR 0022 Use the web design system stack](0022-use-web-design-system-stack.md)
- [Dependencies and licences rules](../rules/dependencies-and-licences.md)
