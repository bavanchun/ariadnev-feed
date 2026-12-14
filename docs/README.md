# AriadnevFeed documentation

- [Core rules](rules/00-core.md) apply to all four repositories. The [enforcement matrix](rules/enforcement-matrix.md) maps each rule to the check or review that enforces it.
- [Topic rules](rules/) cover Git and CI, backend and frontend development, API contracts, data and messaging, testing, security, observability, dependencies, documentation and agent workflows.
- The [architecture overview](architecture/overview.md) describes the system boundaries and how the repositories fit together. [Decision records](adr/) explain the choices behind those boundaries.
- The [CI runner decision](adr/0035-run-ci-on-github-hosted-runners-in-public-repositories.md) records why CI runs on GitHub-hosted `ubuntu-24.04` runners in public repositories.
- The [ASUS hosting decision](adr/0034-host-ariadnevfeed-on-asus.md) records the move from HP. The [feed subnet decision](adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md) amends its address range.
- The [roadmap](roadmap/roadmap.md) lists the stages of delivery. [Costs and limits](roadmap/cost-and-limits.md) records the research used to sequence them.
- The [workspace README](../README.md) covers setup and conformance. [Plans](../plans/) record the scope and status of individual changes.

The English documents are the source. [Read this index in Vietnamese](vi/README.md).
