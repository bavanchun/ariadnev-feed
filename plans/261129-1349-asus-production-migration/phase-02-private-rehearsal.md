---
title: "Private rehearsal and host isolation"
status: todo
---

# Private rehearsal and host isolation

| Purpose | Production | Rehearsal |
|---|---|---|
| Edge, internal data, egress, ops | 172.30.250–253.0/24 | 172.30.240–243.0/24 |
| Trusted connector / API | 172.30.250.10/32 / 172.30.250.20 | 172.30.240.10/32 / 172.30.240.20 |
| Grafana host loopback | 127.0.0.1:13000 | 127.0.0.1:13100 |

API 8080, management 8081, RabbitMQ 5672 and Valkey 6379 stay in containers. PostgreSQL has no host binding. Connector metrics 20241 stay inside its own namespace. Preflight checks both IPv4/IPv6 listeners, route tables and Docker IPAM before every run. Stage 1 saw Docker occupy 172.17–24/16 and no 172.30 route. Recheck VPN/LAN/CI/host routes and both Grafana ports. Stop on overlap and update Compose, proxy allowlists and reviewed firewall together.

1. Capture baseline for Capstone and CI, including representative application health, dependency reachability, active CI jobs, Docker subnets, CPU, MemAvailable, swap activity and free disk. Stage 1 observed 8 CPUs, 31 GiB RAM, about 12 GiB available and 118 GiB free. Production steady-state container limits total 3.125 GiB, plus a transient 384 MiB migrator. CI can use 12 GiB and six CPU cores. Measure contention during representative CI and Capstone load. Before every build, migration or restore, run `uptime`, `free -h` and `df -h`. As a proposed initial gate, schedule zero active CI jobs during heavy feed work and start with at least 8 GiB MemAvailable, CPU headroom and sufficient image/dump space. Run one heavy job at a time. Record baseline and peak swap, memory, CPU, disk and service health. Abort on pressure or service regressions. Coordinate job timing without changing the dispatcher or runners.
2. Inspect the actual firewall backend and hook order before designing the rule file. Apply a dedicated feed-only chain or equivalent with positive source matches for the eight reserved /24 networks, including the path ahead of any Docker or Tailscale accept. Constrain host-bound traffic too. Allow the observed resolver on its exact address and TCP/UDP 53 where needed. Preserve same-project service paths by reviewed source/destination and interface matches, then deny routed private, host, link-local, tailnet and reserved destinations, including other Docker bridges. Keep IPv6 disabled in the feed networks and verify it cannot bypass the policy. Preserve public HTTPS for ingestion and GitHub OAuth and outbound TCP/UDP 7844 for Cloudflare. Install only once the coordinator approves the exact, validated rule file and root commands.
3. In the isolated rehearsal project, verify denied private/host/tailnet and cross-project paths with controlled targets and counters, then verify DNS, public HTTPS, service-to-service health, and connector reachability to its edge as applicable without publishing. Compare Capstone and CI baseline results before and after. Rollback stops feed traffic first, removes only feed-owned hooks/chain and its persistence unit, then repeats baseline tests. Keep the feed private while isolation is absent.
4. Rehearse fresh PostgreSQL initialization, verified empty backup before schema migration, migrations, health checks, ingestion and isolated restore using separate volumes and rehearsal credentials. Exercise restart, cleanup guards and the failure path where there is no previous release. Keep one heavy operation active, and keep rehearsal private. Stop and report any failed prerequisite or isolation check before production.
