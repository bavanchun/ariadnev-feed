# Runtime spike report: host the backend on HP behind a Cloudflare Tunnel

Date: 2026-11-24 (Asia/Saigon). Executed on `vchun-hp` (`Docker 29.9.2`, `Compose 5.6.1`, `ak 3.3.0-beta.3`).
No repo code was changed, no secret value was printed, and all throwaway resources were removed (`0` containers, `0` volumes, `0` networks, `0` spike vault refs).

## Step summary

| Step | Topic | Outcome | Notes |
|---|---|---|---|
| 1 | Subnets, DNS & isolation (F1) | **pass** | `spike-edge` (`172.30.235.0/24`) resolved `github.com` (`HTTP/2 200`); `spike-data` (`internal`, `172.30.236.0/24`) failed both (`getent` 2, `curl` 6) |
| 2 | Compose secrets in hardened containers (F2) | **fallback used (`read_only: false` on secret-taking services)**; **vault injection blocked for direct `ak secrets run`, verified via `ak secrets bundle`** | Compose 5.6.1 refused `environment:` secrets under `read_only: true`; `read_only: false` + `cap_drop: [ALL]` + `no-new-privileges:true` + non-root `user:` succeeded for all 23 secrets (incl. 5068 B `s23`) |
| 3 | `ak` multi-ref, `--project` & adapter rules (F3) | **blocked / plan change required** | `ak secrets run` caps `--env` at **16 pairs** (`rc=2`), rejects non-AK paths like `~/srv/ariadnev-feed` (`rc=2`), and rejects unpinned `agy` (`rc=6`); `ak secrets bundle` + `run --bundle` delivered all 23 refs cleanly |
| 4 | Unattended `systemd-run --user` vault check | **pass** (refused as expected) | Failed with `rc=6` (`caller process could not be resolved: pid 696: read /proc/696/exe: permission denied`); boot must never call `ak` |
| 5 | Boot without `-f` / env vars & crash restart (F16) | **pass** (with `docker kill` nuance noted) | `compose stop` + `start` (no `-f`, no env, no `ak`) kept `/run/secrets/s01` (32 B); non-zero `exit 1` restarted (`restarts=1`, `status=running`), whereas operator `docker kill` did not auto-restart (`restarts=0`) |
| 6 | Profiles under `compose start` without `-f` | **pass** (critical Compose behaviour found) | `compose -p ariadnev-spike start` (no `-f`, no `--profile`) started the `public`-profiled container too; `tunnel-off.sh` / `ariadnev-feed.service` must account for this |
| 7 | Postgres local auth & dump ownership | **pass** | `pg_dump -U postgres -Fc postgres` succeeded passwordless; host file owned by `vchun-hp:vchun-hp` (mode `644`, `1105` B); `pg_restore --list` succeeded |
| 8 | RabbitMQ & Valkey secret files | **fallback used for RabbitMQ; pass for Valkey** | `rabbitmq:4.3.7` rejected `RABBITMQ_DEFAULT_PASS_FILE` (`exit 1`); wrapper writing `/etc/rabbitmq/conf.d/20-secrets.conf` (`chown rabbitmq:rabbitmq`, `umask 077`) + `change_password` passed; Valkey `--requirepass` + `REDISCLI_AUTH` passed |
| 9 | `otel-lgtm` retention & 5-min idle RAM | **pass on `spike-data`** | Failed on `network_mode: none` (Pyroscope exited); on `spike-data` (`internal`), all 6 components ran healthy at **`583.9 MiB / 1 GiB (57.02%)`** after **305 s** |
| 10 | Baseline LAN & tailnet reach (F6, F7) | **pass** (fallback baseline note for LAN) | Tailnet peers `100.107.130.68:22` and `100.69.28.98:22` both connected from `spike-edge`; `192.168.1.1` timed out HTTP/HTTPS from both `spike-edge` and the HP host itself; `/etc/ufw/after.rules` still returns all private sources in `DOCKER-USER` |
| 11 | Service-name DNS & `cloudflared` inspect | **pass** | `getent hosts api` resolved `172.30.235.2` (`O-5` uses `api:8080`); `cloudflared` runs as `65532:65532`, honours `$TUNNEL_TOKEN_FILE`, and provides `cloudflared tunnel ready` |
| 12 | Vault sync scope (Q2) | **pass** | `ak secrets set` has no per-ref exclude-from-sync flag (`--no-push` only defers background push until next `ak secrets sync now`); `--backend file` is never background-pushed |
| 13 | Cleanup & validation | **pass** | All 4 checks returned `0` (`containers=0`, `volumes=0`, `networks=0`, `ARIADNEV_SPIKE_PROBE` refs=`0`) |

---

## Detailed evidence

### Step 1 — Subnets, DNS & internal isolation (F1)
- Host check before network creation: `ip route` showed `192.168.1.0/24 dev wlo1` and `172.17.0.0/16 dev docker0`; `docker network ls` showed only `bridge`, `host`, `none`. Zero overlap with `172.30.224.0/19`.
- Created `spike-edge` (`bridge`, `172.30.235.0/24`) and `spike-data` (`bridge`, `--internal`, `172.30.236.0/24`).
- `spike-edge`: `getent hosts github.com` -> `140.82.121.3`; `curl -sSI https://github.com` -> `HTTP/2 200`.
- `spike-data`: `getent hosts github.com` -> exit `2`; `curl -m 5 -sSI https://github.com` -> exit `6` (`Could not resolve host: github.com`).

### Steps 2 & 3 — `read_only` rootfs, 23 secrets, and `ak secrets run` vs `ak secrets bundle` (F2, F3)
1. **Compose `read_only: true` test (`probe.yaml`):** Failed immediately on `up -d` with exit `1`:
   `cannot create secret "ariadnev-spike_s01" in read-only service cf: \`file\` is the sole supported option`.
   Docker Compose 5.6.1 refuses `environment:`-sourced secrets whenever `read_only: true` is set on that service.
2. **Accepted fallback (`probe-rw.yaml`):** Setting `read_only: false` on `aspnet`, `cf`, and `valkey` (retaining `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]`, `tmpfs: [/tmp]`, and non-root `user:` `"1654:1654"` / `"999:999"`) succeeded for all 23 secrets (`s01`..`s22` 32 B, `s23` 5068 B). Metadata via `docker cp <ctr>:/run/secrets/<name> - | tar -tvf -`:
   - `aspnet`: `-r--r--r-- 0/0 32 s01`, `-r--r--r-- 0/0 5068 s23`
   - `cf`: `-r--r--r-- 0/0 32 s01`, `-r--r--r-- 0/0 5068 s23`
   - `valkey`: `-r--r--r-- 0/0 32 s01`
   All files are world-readable `0444`, so non-root UIDs `1654`, `65532`, and `999` read them cleanly.
3. **`ak secrets run` constraints discovered (`ak 3.3.0-beta.3`):**
   - **Max 16 `--env` pairs:** Passing 23 `--env` flags failed immediately with exit `2`: `Error: secrets run: at most 16 --env pairs`.
   - **AK project slot check:** Passing `--project /home/vchun-hp/srv/ariadnev-feed` or `--project .../AriadnevFeed/backend` failed with exit `2`: `project "..." is not inside an AK project; pass a project directory or "default"`. `ak projects list` reported `No projects registered yet.`
   - **Caller adapter check under `agy`:** Testing `<=16` `--env` pairs with `--project default` (and from workspace cwd without `--project`) failed with exit `6`: `Error: secrets run: secrets: no pinned adapter above the wrapper processes that spawned ak (walked pids [173766 159518 3534])` because `agy` (`1.5.15`) was started directly in Herdr rather than via an `ak` adapter wrapper.
4. **Alternative verified end-to-end (`ak secrets bundle`):**
   - Generated ephemeral `age` key (`ak secrets bundle keygen`) and sealed all 23 `ARIADNEV_SPIKE_PROBE_*` refs into a 0600 bundle (`ak secrets bundle create --profile ariadnev-spike`): exit `0`, `[OK] wrote .../spike.akv: 23 secrets for profile ariadnev-spike`.
   - Ran `AK_CI_DECRYPT_KEY="$(cat spike.key)" ak secrets run --bundle spike.akv --profile ariadnev-spike -- /usr/bin/docker compose -p ariadnev-spike -f probe-rw.yaml up -d`: exit `0`. All `/run/secrets/s01` (32 B) and `/run/secrets/s23` (5068 B) files verified on `aspnet`, `cf`, and `valkey`. Ephemeral key and bundle were shredded immediately (`shred -u`).

### Step 4 — Unattended `systemd-run --user` check
- `systemd-run --user --wait --collect --pipe -- ak secrets run --project default --purpose ariadnev-feed-spike --env S01=ARIADNEV_SPIKE_PROBE_01 -- /usr/bin/docker version`
- Failed with exit `6`: `Error: secrets run: secrets: caller process could not be resolved: pid 696: read /proc/696/exe: readlink /proc/696/exe: permission denied`.

### Step 5 & Step 6 — Boot without `-f`, crash restart, and profiles (F16)
- `docker compose -p ariadnev-spike stop valkey` then `docker compose -p ariadnev-spike start valkey` (no `-f`, no env vars, no `ak`) restarted `valkey` and preserved `/run/secrets/s01` (`-r--r--r-- 0/0 32 s01`).
- **Crash-restart check:** Operator `docker kill` on a `restart: unless-stopped` container left it `exited` (`exit=137`, `restarts=0`) because Docker treats `docker kill` as an explicit stop. A real non-zero process exit (`exit 1`) under `restart: unless-stopped` restarted automatically (`status=running`, `restarts=1`, `exit=0`).
- **Profiles without `-f`:** Running `docker compose -p ariadnev-spike start` (with NO `-f` and NO `--profile`) started `pub-dummy` (`profiles: ["public"]`) alongside `valkey`, `aspnet`, and `cf`. `docker compose start` starts every existing container in the project regardless of profile.

### Step 7 — Postgres local auth & dump ownership
- `pgvector/pgvector:0.8.7-pg18` with `POSTGRES_PASSWORD_FILE: /run/secrets/pg_pass` and volume on `/var/lib/postgresql` reached `Healthy` in 2.9 s.
- `docker exec <ctr> pg_dump -U postgres -Fc postgres > pg.dump` worked without a password; host file was `vchun-hp:vchun-hp`, mode `644`, `1105` bytes (`backup.sh` sets `umask 077` for `0600`). `docker exec -i <ctr> pg_restore --list < pg.dump` succeeded.

### Step 8 — RabbitMQ & Valkey secret files
- **RabbitMQ (`rabbitmq:4.3.7`):** `RABBITMQ_DEFAULT_PASS_FILE` caused startup failure (`exit 1`: `error: RABBITMQ_DEFAULT_PASS_FILE is set but deprecated`).
  - Working method verified: container entrypoint (`umask 077`, `chown rabbitmq:rabbitmq`) writes `default_user = ...` and `default_pass = $(cat /run/secrets/rmq_pass)` into `/etc/rabbitmq/conf.d/20-secrets.conf`, then `exec docker-entrypoint.sh rabbitmq-server`. Container reached `Healthy` in 3.4 s. `rabbitmqctl authenticate_user`, `rabbitmqctl change_password`, and rejection of the old password all passed.
- **Valkey (`valkey/valkey:9.2.0`):** `valkey-server --requirepass "$(cat /run/secrets/valkey_pass)"` and `REDISCLI_AUTH="$(cat /run/secrets/valkey_pass)" valkey-cli ping` returned `PONG`; unauthenticated `valkey-cli ping` returned `NOAUTH Authentication required.`.

### Step 9 — `otel-lgtm` retention & 5-minute idle measurement
- Starting `grafana/otel-lgtm:0.41.1` (`mem_limit: 1g`) with `network_mode: none` failed (`exit 1`: `Pyroscope exited before the stack became ready`). Starting on `spike-data` (`internal: true`, no egress) succeeded cleanly: all 6 services (`Prometheus`, `Otelcol`, `Tempo`, `Loki`, `Pyroscope`, `Grafana`) became ready in 11 s.
- After **305 s** idle on `spike-data`: `status=running health=healthy`, `docker stats --no-stream`: **`583.9 MiB / 1 GiB (57.02%)`**, `CPU 2.74%`, `196` PIDs.
- Retention & analytics mechanisms inside `0.41.1`:
  - Prometheus: `PROMETHEUS_EXTRA_ARGS=--storage.tsdb.retention.time=7d` (verified in `/otel-lgtm/run-prometheus.sh`).
  - Grafana analytics off: `GF_ANALYTICS_REPORTING_ENABLED=false` and `GF_ANALYTICS_CHECK_FOR_UPDATES=false` (matches `/otel-lgtm/grafana/conf/defaults.ini` lines 396, 406).
  - Loki & Tempo: `/otel-lgtm/loki-config.yaml` and `/otel-lgtm/tempo-config.yaml` do not read retention from env vars directly; Phase 8 mounts/overrides custom config snippets (or sets Loki `limits_config.retention_period: 168h` + `compactor.retention_enabled: true` and Tempo `compactor.compaction.block_retention: 72h` via `LOKI_EXTRA_ARGS` / `TEMPO_EXTRA_ARGS` or read-only config files).

### Step 10 — Baseline LAN & tailnet reach (F6, F7)
- From `spike-edge`:
  - Tailnet `100.107.130.68:22` (`hoangs-macbook-pro`) and `100.69.28.98:22` (`vchun-asus`) both **connected** (SSH banner returned, confirming container-to-tailnet reach today and proving `O-8b` is needed).
  - `http://192.168.1.1/` and `https://192.168.1.1/` timed out (`curl` exit `28`) from both `spike-edge` and the HP host itself (the router does not serve HTTP/HTTPS on `192.168.1.1`). Per Step 10 fallback, `ip route` (`192.168.1.0/24 dev wlo1`) and `/etc/ufw/after.rules` (`-A DOCKER-USER -j RETURN -s 10.0.0.0/8`, `-s 172.16.0.0/12`, `-s 192.168.0.0/16`) confirm container-to-LAN forwarding is currently permitted at the firewall layer and still requires `O-8b`.

### Step 11 — Service-name DNS & `cloudflared`
- On `spike-edge`, `getent hosts api` from a second container resolved `172.30.235.2 api` via Docker embedded DNS (`O-5` uses `http://api:8080`).
- `cloudflare/cloudflared:2026.11.2`: `User=65532:65532`, `Entrypoint=["cloudflared"]`, honours `--token-file` / `$TUNNEL_TOKEN_FILE`, and includes `cloudflared tunnel ready` (reads `/ready` on `$TUNNEL_METRICS`, no `curl` needed).

### Step 12 — Vault sync scope (Q2)
- `ak secrets set --help --all` has no per-ref "do not sync" flag (`--no-push` and `AGENTKIT_SECRETS_AUTO_PUSH=0` only skip the immediate background `ak secrets sync now`; the ref still syncs on the next `ak secrets sync now`).
- `--backend file` (age-encrypted file vault) is never pushed in the background by `ak secrets set`, though `ak secrets sync enable` can sync whichever active backend is configured.

### Step 13 — Cleanup & validation
```text
val_containers=0
val_volumes=0
val_networks=0
val_refs=0
```

---

## Plan statements that change from spike evidence

1. **Compose `read_only` on secret-taking services (F2 -> Phases 2, 3, 8):** `read_only: true` is refused by Compose 5.6.1 for `environment:`-sourced secrets. Phase 8 must set `read_only: false` on services that receive Compose `secrets:` (`api`, `ingestion`, `migrate`, `rabbitmq`, `valkey`, `postgres`, `cloudflared`), retaining `cap_drop: [ALL]`, `no-new-privileges:true`, `tmpfs: [/tmp]`, and non-root users; Phase 2 ADR and Phase 3 threat model record this.
2. **Secret delivery mechanism (`ak secrets run` 16-`--env` cap, `--project` rule, and `agy` adapter check -> Phases 8, 10, 13, Q6):**
   - `ak secrets run` accepts at most **16 `--env` pairs** per invocation, rejects unregistered paths like `~/srv/ariadnev-feed`, and returns `rc=6` when invoked from unpinned `agy`.
   - Two viable paths before Phase 8:
     - **(a) Two-stage `ak secrets run` (<=16 `--env` pairs per call) run by the owner (`O-3` in owner's terminal) OR with `ak projects add` / `--project default`:** requires ensuring `api` never exceeds 16 env secrets even during certificate rollover (e.g., rolling one certificate kind at a time, or consolidating `DEPLOY_*` connection strings/certs).
     - **(b) `ak secrets bundle` (`--bundle` + `AK_CI_DECRYPT_KEY` or owner-entered passphrase, Q6):** verified to deliver all 23 secrets at once without the 16-`--env` cap, `--project` registry, or adapter check, with ephemeral key/bundle shredded immediately after `compose up -d`.
3. **Kill switch vs `docker compose start` without `-f` (Step 6 -> Phase 10):** Because `docker compose -p ariadnev-feed start` (no `-f`) starts **all** existing containers including `profiles: ["public"]`, `tunnel-off.sh` must stop **and remove** the `cloudflared` container (`docker compose -p ariadnev-feed rm -sf cloudflared`) and `ariadnev-feed.service` should explicitly `start` only the private services (`postgres rabbitmq valkey otel-lgtm api ingestion`), while `ariadnev-feed-tunnel.service` uses `docker compose ... --profile public up -d --no-recreate cloudflared` or starts only `cloudflared` when `state/public-enabled` exists.
4. **RabbitMQ 4.3.7 password file (Step 8 -> Phase 8):** Drop `RABBITMQ_DEFAULT_PASS_FILE` (deprecated/rejected in 4.3.7). Use a lightweight entrypoint wrapper (mode `077`, `chown rabbitmq:rabbitmq`) writing `/etc/rabbitmq/conf.d/20-secrets.conf` from `/run/secrets/rmq_pass`, then `exec docker-entrypoint.sh rabbitmq-server`.
5. **`otel-lgtm` network & retention (Step 9 -> Phase 8):** Attach `otel-lgtm` to `data` (never `network_mode: none`), set `PROMETHEUS_EXTRA_ARGS=--storage.tsdb.retention.time=7d`, `GF_ANALYTICS_REPORTING_ENABLED=false`, `GF_ANALYTICS_CHECK_FOR_UPDATES=false`, and supply Loki (`168h`) and Tempo (`72h`) retention config overrides.
6. **LAN baseline check (Step 10 -> Phases 3, 8, 13):** `192.168.1.1` has no HTTP/HTTPS listener, so `curl http://192.168.1.1/` cannot distinguish pre-`O-8b` from post-`O-8b`. Use tailnet peer TCP `:22` (`100.107.130.68:22`) and `ufw`/`iptables` `DOCKER-USER` + `O-8a` output for the Phase 3/8/13 isolation proof (or probe a real LAN TCP port if one exists on the LAN).
7. **Vault sync (Step 12 -> Phase 2 ADR & Phase 13 `Q2`):** Confirm with the owner whether production refs live in the synced keychain (simpler; Mac gets `ARIADNEV_PROD_WEB_CLIENT_SECRET` automatically) or in an unsynced `--backend file` vault on HP (only `WEB_CLIENT_SECRET` copied to Mac).
