---
phase: 1
title: "Phase 1: Runtime spike on HP"
status: completed
priority: P1
effort: 0.75d
dependencies: []
repo: none (report in this plan's reports/)
branch: none
pr_title: none (the report is committed with phase 2)
---

# Phase 1: Runtime spike on HP

## Overview

Before any repo change, prove on HP the mechanics the design rests on, in the exact shape production will use. Each step has a pass criterion and a fallback that the plan already accepts, so later phases never improvise. The phase uses only throwaway containers on project `ariadnev-spike` (subnet `172.30.235.0/24`) and throwaway vault refs `ARIADNEV_SPIKE_PROBE_*`. It changes no repo. Output: `reports/runtime-spike.md`.

## Context

- Read: `plan.md` (Facts, Target runtime, Safety rules, Owner-only steps), `reports/red-team-review.md` (F1, F2, F3, F6, F7, F16), `ak secrets run --help`, `ak secrets grant --help`, `ak secrets approve --help`.
- Host facts: ufw enabled with default DROP; container DNS goes to `172.17.0.1:53`, which ufw allows only from `172.16.0.0/12` and `192.168.0.0/16`; `DOCKER-USER` returns any private source; LAN `192.168.1.0/24`.
- ak: grants are keyed by secret, project slot, caller fingerprint and purpose; allows expire after 24 h by default; worktrees are separate slots; exit 9 is the approval cool-down; `ak secrets approve` refuses to run under an agent, so the owner answers in their own terminal (O-1).

## Skills

`ak-docs-seeker` (Compose secrets, otel-lgtm configuration, RabbitMQ image variables, cloudflared), `ak-vault`, `ak-debug` when a step fails for an unclear reason.

## Steps

Scratch directory `~/srv/ariadnev-feed-spike/` (created here, deleted in step 13). Every compose command uses `-p ariadnev-spike`. Publish no ports. Never print a secret value. Every image is pinned by the digest in `plan.md`.

1. **DNS and egress from the planned subnets (F1).** Check `ip route` and `docker network ls` first to confirm `172.30.224.0/19` has no overlap with existing host routes or Docker pools. Create a network `spike-edge` (bridge, subnet `172.30.235.0/24`) and `spike-data` (`internal: true`, subnet `172.30.236.0/24`). From the SDK image (`--entrypoint curl`) on `spike-edge`, run `curl -sSI https://github.com` and `getent hosts github.com`. From `spike-data`, run the same.
   - **Pass:** `spike-edge` resolves and connects; `spike-data` fails both.
   - **Fallback:** if `spike-edge` cannot resolve, stop. The lead escalates an O-8b variant that adds `ufw allow in proto udp from 172.30.224.0/19 to 172.17.0.1 port 53`, and the spike repeats the step after it.
2. **Compose secrets in the production container shape (F2).** Create throwaway refs `ARIADNEV_SPIKE_PROBE_01` … `_23` with `openssl rand -hex 16 | tr -d '\n' | ak secrets set <ref> --value=- --environment development --description "hosting spike, delete after use"`; make `_23` about 5 KB (`openssl rand -base64 3800 | tr -d '\n'`). Write `probe.yaml` with:
   - one service on the pinned chiseled `aspnet` image with `read_only: true`, `cap_drop: [ALL]`, `security_opt: ["no-new-privileges:true"]`, `user: "1654:1654"`, `tmpfs: [/tmp]`, `restart: "no"`, carrying all 23 secrets from `environment:` sources (`dotnet` is the only binary, so it runs `dotnet --info` to start and the files are inspected from outside);
   - one service on the cloudflared image with the same hardening, `restart: "no"` and its default user, carrying the same 23 secrets;
   - one long-running `valkey` service with `read_only: true`, `cap_drop: [ALL]`, `security_opt: ["no-new-privileges:true"]`, `user: "999:999"`, `tmpfs: [/tmp]`, `restart: unless-stopped` and an env-sourced secret (used by step 5's `docker kill` restart check).

   Run `ak secrets run --project ~/srv/ariadnev-feed --purpose ariadnev-feed-spike --env …(23 pairs)… -- /usr/bin/docker compose -p ariadnev-spike -f probe.yaml up -d`. When it exits 8, the lead escalates **O-1**, then retry. Check each `/run/secrets/<name>` with `docker cp <ctr>:/run/secrets/<name> - | tar -tvf -` (name, owner, mode and size only, never the content) and confirm the non-root user can read it (`docker exec` is not possible on chiseled images, so check owner and mode against the user ID).
   - **Pass:** all 23 files exist with a size above 0 and are readable by the container user.
   - **Fallback (accepted by the plan):** if the copy fails under `read_only: true`, repeat with `read_only: false` on these two services. Phase 8 then uses `read_only: false` only on the services that take secrets, and phase 3's threat model records it. If it still fails, stop and escalate Q6.
3. **ak behaviour with many refs (F3).** In step 2, record:
   - the number of approval requests filed;
   - whether ak entered the cool-down (exit 9) and after how many requests;
   - which project slot the grants were recorded under (`ak secrets grants --json`, metadata only);
   - whether running the same command from a second directory (`cd /tmp && …`) needs new approvals;
   - whether a second run within 24 h needs none (Allow once: expected to need them again; record it).

   **Pass:** the behaviour is recorded. The O-3 text and the re-approval triggers in `plan.md` are checked against it and corrected in the report if they differ.
4. **Unattended vault injection.** Repeat step 2's command through `systemd-run --user --wait --collect --pipe` (no terminal).
   - **Pass:** it is refused (expected exit 6, 7 or 8) or it succeeds. Either result is recorded.
   - The design never relies on it, so there is no fallback.
5. **Boot path without the vault (F16).** With step 2's containers created, run `docker compose -p ariadnev-spike stop`, then `docker compose -p ariadnev-spike start` **with no `-f` file, no `ak` and no secret variables set**. Confirm the secret files are still present (step 2 check). Then `docker kill` one container that has `restart: unless-stopped`, and confirm it comes back.
   - **Pass:** start works without files or variables, the secrets persist, and the container restarts.
   - **Fallback:** if `start` needs the files, the units pass the two `-f` files and the generated override (phase 10 handles that). If it needs the variables, stop and escalate: boot would then need the owner at the console after the LUKS prompt.
6. **Profiles.** Add a long-running service in profile `public`. Confirm that `docker compose -p ariadnev-spike start` without `--profile` starts only the default services, and record whether `docker compose -p ariadnev-spike start <svc>` and `stop <svc>` act on that one service without `-f` (or require `--profile public` and `-f`).
7. **Postgres local auth and dump ownership.** Start the pinned pgvector image with `POSTGRES_PASSWORD_FILE` from an env-sourced secret and the volume mounted at `/var/lib/postgresql`. Confirm `docker exec <ctr> pg_dump -U postgres -Fc postgres > dump` works without a password, that the host file is owned by the user, and that `docker exec -i <ctr> pg_restore --list < dump` succeeds.
8. **RabbitMQ and Valkey secret files.** Find the working form for a RabbitMQ password from a file on `rabbitmq:4.3.7` (for example `RABBITMQ_DEFAULT_PASS_FILE`, or a mounted `conf.d` file with `default_pass`). Find the `rabbitmqctl change_password` form that works for rotation. For Valkey, confirm `--requirepass` from the secret file and a `valkey-cli` healthcheck that reads it through `REDISCLI_AUTH`.
9. **otel-lgtm sizing and retention.** With a 1 GiB limit and a volume on `/data`, find how to set retention for Prometheus, Loki and Tempo and how to turn Grafana analytics off (file paths and method). Measure idle memory for 5 minutes.
10. **LAN and tailnet reach today (F6, F7).** From the SDK image on `spike-edge`, run `curl -m 3 -sS -o /dev/null -w '%{http_code}\n' http://192.168.1.1/` and `curl -m 3 http://<a tailnet peer address from tailscale status>:22`.
    - **Pass:** `http://192.168.1.1/` returns an HTTP status (or TCP connect succeeds) and the tailnet peer probe result (connect, connection refused, or timeout) is recorded, establishing the pre-`O-8b` baseline for phase 3.
    - **Fallback:** if `http://192.168.1.1/` already times out or fails before `O-8b`, record the exact `curl` error and check `ip route` and `/etc/ufw/after.rules` so phase 3 verifies whether LAN forwarding is already blocked. If the chosen tailnet peer has port 22 closed (connection refused vs timeout), probe an open port on a known peer or record that connection refused still proves L3/L4 reachability while a timeout indicates packet drops, so phase 3 interprets `O-8a`/`O-8b` accurately.
11. **Service-name resolution for the tunnel route.** On `spike-edge`, start the SDK image as a container named `api` serving nothing, plus a second container. Confirm that `getent hosts api` from the second container resolves through Docker's embedded DNS. Record cloudflared's default user, whether it honours `TUNNEL_TOKEN_FILE`, and whether a readiness command exists in the image (`cloudflared tunnel ready --help`, or only `/ready` on the metrics address). Do not connect a tunnel.
    - **Result decides O-5:** URL `api:8080`, or the fixed address.
12. **Vault sync scope (Q2).** From `ak secrets sync --help`, `ak secrets set --help` and `ak secrets sync status --json`, record whether a ref can be kept off sync and whether the `--backend file` vault takes part in sync. Do not create a file vault.
13. **Clean up.** `docker compose -p ariadnev-spike down -v` (allowed: the project is not `ariadnev-feed`), remove both networks and the scratch directory, then delete every `ARIADNEV_SPIKE_PROBE_*` ref with `ak secrets delete` and revoke their grants with `ak secrets revoke`.

## Files owned

`plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/runtime-spike.md` (workspace, uncommitted until phase 2).

## Roles and hand-off

One visible pane. Never print values. If ak asks for approval, stop and ask the lead to escalate O-1. Hand-off: the status block, the report and the clean-up evidence. Each step ends with "pass", "fallback used: …" or "blocked: …", and the report lists which plan statements changed.

## Validation

```bash
docker ps -a --filter label=com.docker.compose.project=ariadnev-spike -q | wc -l          # 0
docker volume ls --filter label=com.docker.compose.project=ariadnev-spike -q | wc -l      # 0
docker network ls --filter name=spike- -q | wc -l                                         # 0
ak secrets list | grep -c ARIADNEV_SPIKE_PROBE                                            # 0
```

## Risks

| Risk | Mitigation |
|---|---|
| Steps 2 or 5 fail outright | Stop and escalate Q6 with the evidence; no later phase starts |
| The approval cool-down blocks the 23-ref test | Record it. The lead escalates the cool-down length and the answer choice (Q13) |

## Rollback

Step 13 removes everything.
