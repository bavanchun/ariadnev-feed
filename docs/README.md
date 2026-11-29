# AriadnevFeed documentation

- [Core rules](rules/00-core.md) apply to all four repositories. The [enforcement matrix](rules/enforcement-matrix.md) maps each rule to the check or review that enforces it.
- [Topic rules](rules/) cover Git and CI, backend and frontend development, API contracts, data and messaging, testing, security, observability, dependencies, documentation and agent workflows.
- The [architecture overview](architecture/overview.md) describes the system boundaries and how the repositories fit together. [Decision records](adr/) explain the choices behind those boundaries.
- The [CI runners runbook](architecture/ci-runners.md) covers the self-hosted GitHub Actions runners on ASUS, resource limits and operator commands.
- The [ASUS hosting decision](adr/0034-host-ariadnevfeed-on-asus.md) records the move from HP.
- The [roadmap](roadmap/roadmap.md) lists the stages of delivery. [Costs and limits](roadmap/cost-and-limits.md) records the research used to sequence them.
- The [workspace README](../README.md) covers setup and conformance. [Plans](../plans/) record the scope and status of individual changes.

The English documents are the source. [Read this index in Vietnamese](vi/README.md).
