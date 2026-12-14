---
title: "Private rehearsal and host isolation"
status: todo
---

# Private rehearsal and host isolation

| Purpose | Production | Rehearsal |
|---|---|---|
| Edge, internal data, egress, ops | 10.130.250–253.0/24 | 10.130.240–243.0/24 |
| Trusted connector / API | 10.130.250.10/32 / 10.130.250.20 | 10.130.240.10/32 / 10.130.240.20 |
| Grafana host loopback | 127.0.0.1:13000 | 127.0.0.1:13100 |

API 8080, management 8081, RabbitMQ 5672 and Valkey 6379 stay in containers. PostgreSQL has no host binding. Connector metrics 20241 stay inside its own namespace. Preflight checks both IPv4/IPv6 listeners, route tables and Docker IPAM before every run. Stage 1 saw Docker occupy 172.17–24/16 and no 172.30 route; the reservation has since moved to `10.130.224.0/19` ([ADR 0036](../../docs/adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md)). Recheck VPN/LAN/CI/host routes and both Grafana ports. Stop on overlap and update Compose, proxy allowlists and reviewed firewall together.

1. Capture baseline for Capstone and CI, including representative application health, dependency reachability, active CI jobs, Docker subnets, CPU, MemAvailable, swap activity and free disk. On 2026-12-03 ASUS reported 8 logical CPUs, 23.3 GiB usable RAM, 10.7–13.5 GiB MemAvailable, 1.5–1.7 GiB swap in use and 107 GiB free disk while Capstone and a local CI worker were running. These samples exceeded the 8 GiB memory threshold, but one-minute load averages over 22 and active swap-in showed contention. Production steady-state container limits total 3.125 GiB, plus a transient 384 MiB migrator. CI can use 12 GiB and six CPU cores. Before every build, migration or restore, run `uptime`, `free -h` and `df -h`. Confirm zero active CI jobs, at least 8 GiB MemAvailable, CPU headroom and sufficient image/dump space before starting heavy feed work. Run one heavy job at a time. Record baseline and peak swap, memory, CPU, disk and service health. Abort on pressure or service regressions. Coordinate job timing without changing the dispatcher or runners.
2. Inspect the actual firewall backend and hook order before designing the rule file. Apply a dedicated feed-only chain or equivalent with positive source matches for the eight reserved /24 networks, including the path ahead of any Docker or Tailscale accept. Constrain host-bound traffic too. Allow the observed resolver on its exact address and TCP/UDP 53 where needed. Preserve same-project service paths by reviewed source/destination and interface matches, then deny routed private, host, link-local, tailnet and reserved destinations, including other Docker bridges. Keep IPv6 disabled in the feed networks and verify it cannot bypass the policy. Preserve public HTTPS for ingestion and GitHub OAuth and outbound TCP/UDP 7844 for Cloudflare. Install only once the coordinator approves the exact, validated rule file and root commands.
3. In the isolated rehearsal project, verify denied private/host/tailnet and cross-project paths with controlled targets and counters, then verify DNS, public HTTPS, service-to-service health, and connector reachability to its edge as applicable without publishing. Compare Capstone and CI baseline results before and after. Rollback stops feed traffic first, removes only feed-owned hooks/chain and its persistence unit, then repeats baseline tests. Keep the feed private while isolation is absent.
4. Rehearse fresh PostgreSQL initialization, verified empty backup before schema migration, migrations, health checks, ingestion and isolated restore using separate volumes and rehearsal credentials. Exercise restart, cleanup guards and the failure path where there is no previous release. Keep one heavy operation active, and keep rehearsal private. Stop and report any failed prerequisite or isolation check before production.

## Blockers found on 2026-12-14

Read-only observations; nothing on the host was changed. Resolve all of them before the rehearsal. [ADR 0036](../../docs/adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md) decides the first two; they stay open until the backend bundle carries the new subnets, the explicit engine selection and the route check.

- [ ] **Subnet overlap.** The Docker network `service-agent_default` on the `kiri` engine holds `172.30.0.0/16`, with a host route on `kiri5`. It covers all eight reserved feed `/24` networks. Step "stop on overlap" applies.
- [ ] **Docker engine.** `~/.docker/config.json` selects the `kiri` context. The native engine (`unix:///var/run/docker.sock`, 29.10.1) has no `172.30` network. `rollback-firewall.sh` pins the native socket, while preflight, Compose and `wait-docker.sh` use the current context. The firewall rules match bridge names, so the feed must run on the engine whose bridges they were written for.
- [ ] **Preflight gates.** `logind.conf` sets neither `HandleLidSwitch` nor `HandleLidSwitchExternalPower` to `ignore`, `hypridle` is running, and `iw` is not installed. `preflight.sh` fails on each.
- [ ] **Host audit.** `arch-audit` is not installed and `ariadnev-feed-firewall.service` is not active. `host-audit.sh` fails on each.

The DNS question raised in backend #62 is settled by the merged rules and runbook: the feed uses UDP 53 only, to `172.17.0.1`. Verify it in the rehearsal.
