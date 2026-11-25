---
phase: 8
title: "Phase 8: Compose stack rehearsal"
status: completed
priority: P1
effort: 1.25d
dependencies: [3, 7]
repo: backend
branch: feature/compose-production-stack
pr_title: "feat(deploy): add the production compose stack for the HP host"
---

# Phase 8: Compose stack rehearsal

## Overview

Add the stack under `deploy/hp/`:

- one compose file, plus one override per project, with fixed subnets, healthchecks, volumes, memory limits, log caps and container hardening;
- configuration for Postgres, RabbitMQ, Valkey and otel-lgtm;
- the single secret list and the provisioning script with rotation;
- the `ak` wrapper that starts a project, and the safety helpers that refuse production teardown.

The phase proves everything on the **rehearsal** project with rehearsal secrets (development values). Production secrets are not created here (F4). Milestone: "stack running privately".

## Context

- Read: `plan.md` (Target runtime, Safety rules, Secrets, Pinned versions), `reports/runtime-spike.md` (the secret-copy result and whether `read_only` must be relaxed, ak behaviour, the RabbitMQ and Valkey forms, otel-lgtm retention, profiles), `reports/security-review.md` (O-8b applied), the backend README "Production configuration" (keys from phases 4–6).
- The PostgreSQL 18 image keeps data under `/var/lib/postgresql`, so the volume is mounted there. Set `hostname: rabbitmq` so the RabbitMQ data volume survives recreation.
- Entry conditions: O-8b is applied (phase 3), and the owner has answered **Q13** (how to answer approval prompts).

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (Compose: `environment`-sourced secrets, `deploy.resources.limits` outside Swarm, `internal` networks, `ipv4_address`, profiles, `stop_grace_period`, `shm_size`, `oom_score_adj`; PostgreSQL 18 image; RabbitMQ 4.3; Valkey; otel-lgtm), `ak-devops`, `ak-vault`, `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. **`deploy/hp/compose.yaml`** (no project name inside; the scripts pass `-p`). Every image is pinned `name:tag@sha256:…`.

   | Service | Networks | Memory | Healthcheck | Notes |
   |---|---|---|---|---|
   | `postgres` | data | 512 MiB | `pg_isready -U ariadnev_app -d platform` | `POSTGRES_PASSWORD_FILE`, `POSTGRES_DB=platform`; an init script creates the non-superuser role `ariadnev_app` (owner of `platform`) from its password file; `-c shared_buffers=128MB -c max_connections=50`; volume `pg-data` on `/var/lib/postgresql`; `stop_grace_period: 60s`; `shm_size: 256m`; `oom_score_adj: -500` |
   | `rabbitmq` | data | 512 MiB | `rabbitmq-diagnostics -q ping` | `hostname: rabbitmq`; user `ariadnev`; password from file (spike form); `vm_memory_high_watermark.absolute = 256MiB`; no management plugin; volume `rabbitmq-data`; `stop_grace_period: 30s`; `oom_score_adj: -300` |
   | `valkey` | data | 128 MiB | `valkey-cli ping` with `REDISCLI_AUTH` from file | `--requirepass` from file; `--maxmemory 64mb --maxmemory-policy allkeys-lru --save "" --appendonly no` |
   | `otel-lgtm` | data, ops | 1 GiB | Grafana `/api/health` | volume `lgtm-data` on `/data`; retention: Prometheus 7 d, Loki 168 h, Tempo 72 h; analytics off; port from the project override |
   | `migrate` (profile `ops`) | data | 384 MiB | none | Ingestion image, `command: ["--migrate"]`, `restart: "no"`, platform connection secret only |
   | `ingestion` | data, egress | 384 MiB | `["CMD","dotnet","AriadnevFeed.Ingestion.dll","--health-probe","http://localhost:18082/v1/health/ready"]` | `ASPNETCORE_ENVIRONMENT=Production`, `DOTNET_gcServer=0`, `SecretsDirectory=/run/secrets`, `GrpcPort=18085`, `GrpcListenAddress=0.0.0.0`, `HealthPort=18082`, OTLP `http://otel-lgtm:4318` (`http/protobuf`) |
   | `api` | edge, data | 512 MiB | `["CMD","dotnet","AriadnevFeed.Api.dll","--health-probe","http://localhost:8081/v1/health/ready"]` | `ASPNETCORE_ENVIRONMENT=Production`, `ASPNETCORE_HTTP_PORTS=8080`, `ManagementPort=8081` (loopback), `Identity__Issuer=https://feed-api.ariadnev.com/v1/`, `AllowedHosts=feed-api.ariadnev.com;localhost`, `services__ingestion__grpc__0=http://ingestion:18085`, `SecretsDirectory=/run/secrets`, OTLP as above |
   | `cloudflared` (profile `public`) | edge | 128 MiB | per spike step 11 | `tunnel --no-autoupdate --metrics 127.0.0.1:20241 run`, `TUNNEL_TOKEN_FILE=/run/secrets/tunnel_token` |

   - Every service: `restart: unless-stopped` (except `migrate`), `logging: {driver: local, options: {max-size: "10m", max-file: "3"}}`, `security_opt: ["no-new-privileges:true"]`. `api`, `ingestion`, `migrate`, `valkey` and `cloudflared` also get `cap_drop: [ALL]`, `tmpfs: [/tmp]` and `read_only: true`, unless spike step 2 required `read_only: false` for services that take secrets. Then exactly those services get `false`, with a comment naming the reason.
   - `depends_on` with `condition: service_healthy`: ingestion on postgres, rabbitmq and valkey; api on ingestion; cloudflared on api.
   - No `environment:` value holds a secret. Compose `secrets:` use `environment: DEPLOY_<suffix>` sources and `target:` names equal to the configuration key file names (`ConnectionStrings__platform`, `Identity__SigningCertificates__0__Pkcs12Base64`, …) for the .NET hosts, or plain names for the data services.
2. **Project overrides** `deploy/hp/projects/production.yaml` and `rehearsal.yaml`:
   - Networks with IPv6 off. Production: `edge 172.30.250.0/24`, `data 172.30.251.0/24` (`internal: true`), `egress 172.30.252.0/24`, `ops 172.30.253.0/24`. Rehearsal: `172.30.240.0/24` to `172.30.243.0/24`.
   - Fixed addresses on `edge`: cloudflared `.10`, api `.20`.
   - `Hosting__TrustedProxyNetworks__0` set to cloudflared's `/32`.
   - Grafana published on `127.0.0.1:13000` (production) or `127.0.0.1:13100` (rehearsal). No other `ports:`.
3. **`deploy/hp/secret-refs.txt`**, the single list (see `plan.md`, Secrets).
4. **`deploy/hp/lib.sh`**, shared helpers:
   - `project_name production|rehearsal`;
   - `refuse_production_teardown <project>`, which exits non-zero for `ariadnev-feed`;
   - `require_release_context`: the production project may be started only when `ARIADNEV_DEPLOY_CONTEXT=release` is set, which `deploy-release.sh`, `rollback.sh` and `tunnel-on.sh` set;
   - `ref_exists <ref>`, using `ak secrets get <ref> --json` (metadata only, never `--reveal`).
5. **`deploy/hp/provision-secrets.sh --prefix <P> --environment <E> [--backend B] [--rotate <suffix>] [--project production|rehearsal]`**: `set -euo pipefail`, `umask 077`, no tracing.
   - For each missing generated suffix: a random password (`openssl rand`), the three connection strings built in memory, and three RSA 3072 self-signed certificates (validity from Q16, default 730 days) created in a `mktemp -d` under `$XDG_RUNTIME_DIR` and shredded on exit.
   - Store each value with `ak secrets set <P><suffix> --value=- --environment <E> --description … [--expires-at <cert expiry>]`.
   - Print only `<ref> stored` or `<ref> exists`. Never overwrite a ref.
   - `--rotate <suffix>`:
     - for `POSTGRES_APP_PASSWORD`, `POSTGRES_SUPERUSER_PASSWORD` or `RABBITMQ_PASSWORD` (requires `--project production|rehearsal`), apply the new password to the running service in that project first (`ALTER ROLE … PASSWORD` through `docker exec … psql` reading the value from stdin, or `rabbitmqctl change_password` in the spike's form), then store it with `--force` and rebuild the dependent connection string;
     - for a certificate, move the current value to `<suffix>_PREVIOUS` (with its password) and store a new current one.

     It prints which redeploy is needed next.
6. **`deploy/hp/compose-up.sh --project production|rehearsal <image-tag> [--ops migrate]`**:
   - Write `deploy/hp/compose.release.yaml` (git-ignored) that sets both images to `ariadnev-feed-{api,ingestion}:<image-tag>`, plus a generated override that drops the mappings of optional refs that do not exist.
   - Build the `--env DEPLOY_<suffix>=<prefix><suffix>` list from `secret-refs.txt`.
   - For production, add `--profile public` only when `~/srv/ariadnev-feed/state/public-enabled` exists (F13).
   - Run `ak secrets run --project ~/srv/ariadnev-feed --purpose ariadnev-feed-deploy|ariadnev-feed-rehearsal <env list> -- /usr/bin/docker compose -p <name> -f compose.yaml -f projects/<project>.yaml -f compose.release.yaml [-f <generated>] up -d --wait --remove-orphans`, or `run --rm migrate` with `--ops migrate`.
   - Exit 8 prints "answer the pending requests with `ak secrets approve` (owner step O-3), then run again". Exit 9 prints the cool-down message.
7. **`deploy/hp/wait-healthy.sh <project-name> [timeout]`** polls `docker inspect` health. **`deploy/hp/rehearsal-teardown.sh`** runs `docker compose -p ariadnev-feed-rehearsal down -v` after `refuse_production_teardown`. No other script runs `down`, volume removal or prune commands.
8. `.gitignore`: `deploy/hp/compose.release.yaml` and the generated override.
9. **Tests** `deploy/hp/tests/run.sh --static | --host`:
   - `--static` (CI-safe, no ak, no containers, no network):
     - `docker compose config --quiet` for both projects with dummy variables supplied only to the test;
     - every image carries `@sha256:`, and no `ports:` other than the two loopback Grafana bindings;
     - every service has memory and log settings;
     - the subnets lie in `172.30.224.0/19`, and the trusted proxy equals cloudflared's address;
     - `lib.sh` refuses `ariadnev-feed` teardown and refuses the production project without the release context;
     - no script outside `rehearsal-teardown.sh` contains `down`, `volume rm`, `volume prune` or `system prune` (grep).
   - `--host` (HP only):
     - `provision-secrets.sh --backend memory` stores every suffix once, is idempotent, and `--rotate` moves a certificate to `_PREVIOUS`;
     - `compose-up.sh` refuses a missing tag.

   No test prints a value.
10. **Runbook** `docs/runbooks/hosting-on-hp.md` (new): sections "Layout on HP", "Safety rules" (the rules from `plan.md`, verbatim in substance), "Secrets" (refs, provisioning, rotation per secret class, approval prompts and the re-approval triggers) and "Start and stop by hand". Plus `docs/vi/runbooks/hosting-on-hp.md`.

## Files owned (backend)

`deploy/hp/compose.yaml`, `deploy/hp/projects/*.yaml`, `deploy/hp/{postgres,rabbitmq,valkey,otel-lgtm}/**`, `deploy/hp/secret-refs.txt`, `deploy/hp/{lib,provision-secrets,compose-up,wait-healthy,rehearsal-teardown}.sh`, `deploy/hp/tests/**`, `.gitignore` (two lines), the runbook sections above and the Vietnamese copy.

## Implementation steps

1. Worktree, branch `feature/compose-production-stack`. Create `~/srv/ariadnev-feed/` (mode 0700) on HP if missing.
2. Write the compose file, overrides, configuration, scripts and the static tests. Run `run.sh --static` and `shellcheck`.
3. Rehearsal secrets (development values, no owner step): `bash deploy/hp/provision-secrets.sh --prefix ARIADNEV_REHEARSAL_ --environment development`.
4. Build images from the worktree as `dev-<short-sha>` (no AppHost running), then run `compose-up.sh --project rehearsal dev-<short-sha> --ops migrate`. The owner answers the approval requests (**O-3**, purpose `ariadnev-feed-rehearsal`).
5. `compose-up.sh --project rehearsal dev-<short-sha>`: all services healthy. Record:
   - `docker stats --no-stream`, `free -m` and `ss -ltn` (only `127.0.0.1:13100` is new);
   - from a throwaway container of the SDK image on `ariadnev-feed-rehearsal_edge`: `curl -fsS -H 'Host: feed-api.ariadnev.com' http://api:8080/v1/health` gives 200; `curl -m 3 http://api:8081/v1/health/ready` is refused (management is loopback-only); `curl -sSI https://github.com` succeeds (DNS and egress, F1); `curl -m 3 http://192.168.1.1/` fails (O-8b, F6);
   - the same LAN check from `_egress` (as ingestion would see it);
   - `docker inspect` of `api`: `ReadonlyRootfs`, `CapDrop`, `SecurityOpt` and the non-root `User`.

   The lead writes the milestone `e-milestone-hp-stack-private.md`.
6. Rehearse one password rotation and one certificate rollover on the running rehearsal stack (F9):
   - rotate `POSTGRES_APP_PASSWORD` (`provision-secrets.sh --prefix ARIADNEV_REHEARSAL_ --environment development --project rehearsal --rotate POSTGRES_APP_PASSWORD`), run `compose-up.sh --project rehearsal dev-<short-sha>`, and verify `api` and `ingestion` remain healthy;
   - rotate `IDENTITY_SIGNING_PFX` (`--rotate IDENTITY_SIGNING_PFX`), run `compose-up.sh --project rehearsal dev-<short-sha>`, and verify `api` stays healthy and JWKS (from the SDK container on `_edge`) lists two signing keys.
   Record the tested steps in the runbook's rotation section.
7. Run `run.sh --host`.
8. Stop: `bash deploy/hp/rehearsal-teardown.sh`, and remove the dev images. Keep the rehearsal refs for phase 10 (deleted at the end of phase 10).
9. Runbook and translation, validation, `ak-security`, `ak-code-review`, hand-off.

## Roles and hand-off

The worker never touches project `ariadnev-feed`, never runs O-3, and never prints values. Leave changes uncommitted. HP-BE-Git opens the PR. The PR body includes the step 5 and step 6 evidence and the `--host` output.

## Validation

```bash
cd backend
bash deploy/hp/tests/run.sh --static
bash deploy/hp/tests/run.sh --host
shellcheck deploy/hp/*.sh deploy/hp/tests/*.sh deploy/hp/postgres/*.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
docker ps -a --filter label=com.docker.compose.project=ariadnev-feed-rehearsal -q | wc -l   # 0 at hand-off
docker ps -a --filter label=com.docker.compose.project=ariadnev-feed -q | wc -l             # 0 (production does not exist yet)
```

## Risks

| Risk | Mitigation |
|---|---|
| Compose fails when an optional ref is missing | The generated override drops its mapping |
| otel-lgtm exceeds 1 GiB | Retention, the limit and the restart policy; raise to 1.25 GiB only with the lead |
| A worker later runs a teardown on production | `lib.sh` refusals, static grep test, runbook safety rules, the line in `PROTOCOL-HP.txt` |

## Rollback

Revert the squash commit. On HP: `bash deploy/hp/rehearsal-teardown.sh`.
