# 0036 Move the feed subnets out of the Docker address pool

## Status

Accepted on 2026-12-14 (Asia/Saigon), decided by the project lead. Amends the subnet clause of [ADR 0034](0034-host-ariadnevfeed-on-asus.md); the rest of that decision stands.

## Context

[ADR 0034](0034-host-ariadnevfeed-on-asus.md) reserved `172.30.224.0/19` for the feed, with rehearsal networks `172.30.240.0/24` to `172.30.243.0/24` and production networks `172.30.250.0/24` to `172.30.253.0/24`.

That range lies inside the pool from which Docker allocates networks by default. On 2026-12-06 another project's Docker engine on the same machine (`kiri`) automatically allocated `172.30.0.0/16`, with a host route. It covers all eight feed subnets. The overlap rule is to stop, so the private rehearsal is blocked.

The machine runs more than one Docker engine, and the current Docker context selects the other project's engine. The feed firewall matches the bridge names of the engine that creates the feed networks.

## Decision

- Reserve `10.130.224.0/19` for the feed instead. The third octet keeps its meaning: rehearsal uses `10.130.240.0/24` to `10.130.243.0/24` and production uses `10.130.250.0/24` to `10.130.253.0/24`, in the order edge, data, egress, ops. The host addresses inside each network are unchanged, so the trusted connector is `.10` and the API is `.20` on the edge network.
- The range is outside Docker's default address pools, the `10.89.0.0/24` network of the `kiri` engine, the LAN and `100.64.0.0/10`.
- Run the feed on the native Docker engine (`unix:///var/run/docker.sock`). Host scripts set the Docker context, the engine host and the buildx builder explicitly and do not use the ambient Docker context.
- Preflight checks that no host route overlaps the reserved range, and stops if one does.

## Consequences

- Docker's default allocation can no longer take a feed subnet, and the other project's network stays as it is.
- The Compose subnets, the trusted proxy addresses, the firewall rules and their tests move together, and the firewall is installed from a release that carries the new range. Until the backend bundle does so, the rehearsal stays blocked.
- A later VPN, LAN or Docker engine with custom address pools could still claim part of the range. The preflight route check detects this and stops; it does not prevent it.
- The HP evidence keeps the old addresses, which describe the retired deployment.

## Rejected alternatives

- **Remove or move the other project's network:** only `172.27.0.0/16` remains free in the default pool, so a later automatic allocation would take `172.30.0.0/16` again. It also changes another project to make room for the feed.
- **Keep the range and rely on the feed's more specific routes:** the feed would work over an overlapping allocation, which contradicts the rule to stop on overlap.

## Sources

- [ADR 0034 Host AriadnevFeed on ASUS](0034-host-ariadnevfeed-on-asus.md)
- [Private rehearsal plan](../../plans/261129-1349-asus-production-migration/phase-02-private-rehearsal.md), which records the overlap observed on 2026-12-14
- Read-only checks on the host on 2026-12-14: Docker reports that the overlapping network was created on 2026-12-06 with subnet `172.30.0.0/16`
