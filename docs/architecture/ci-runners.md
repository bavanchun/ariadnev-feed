# CI runners runbook

Operational runbook for the self-hosted ephemeral GitHub Actions runners hosted on the owner's ASUS Arch/Omarchy workstation (`vchun-asus`). See [ADR 0033](../adr/0033-run-ci-on-self-hosted-runners.md) for the architectural decision and trade-offs.

## Layout on ASUS (`vchun-asus`)

The host (`vchun-asus`, 8 CPU cores, 31 GiB RAM) runs CI workloads alongside existing workstation workloads on system Docker using strict two-user separation:

- **Dispatcher (`vchun`):** Runs `ariadnev-runner-dispatcher.service` under `systemd --user`. Polls queued workflow runs across the four repositories (`bavanchun/ariadnev-feed`, `bavanchun/ariadnev-feed-backend`, `bavanchun/ariadnev-feed-frontend`, and `bavanchun/ariadnev-feed-infra`) via `gh` using conditional `ETag` (`If-None-Match`) requests. When a repository has a queued run and a slot is free, the dispatcher requests a single-use registration token and pipes it over stdin through a localhost-restricted SSH key (`from="127.0.0.1,::1",no-pty`) to `/home/gh-runner/bin/run-slot.sh`.
- **Isolated runner user (`gh-runner`):** Unprivileged user excluded from `docker` and `wheel`, with home mode `0700`, `subuid`/`subgid` `165536:65536`, and systemd `linger` enabled. Runs its own rootless Docker daemon (`docker-rootless-extras 29.9.2`, `slirp4netns`) under `gh-runner`'s user systemd session.
- **Ephemeral slots (`slot-1`..`slot-3`):** Up to 3 concurrent slots run containers built from the digest-pinned Ubuntu 24.04 runner image (`actions/runner v2.338.2`, `docker 29.9.2` static CLI, `docker/buildx v0.39.1`, `shellcheck 0.11.0`, `.NET`, and Chromium OS libraries). Each runner registers with `--ephemeral` and label `ariadnev` (`runs-on: [self-hosted, ariadnev]`), mounts `gh-runner`'s rootless `docker.sock` with `--network host` (`TESTCONTAINERS_HOST_OVERRIDE=127.0.0.1`) and an identical host/container slot work path for sibling containers, runs one job, and exits.

## Host paths

| Path | Owner | Purpose |
|---|---|---|
| `/home/vchun/.local/share/ariadnev-runners/` | `vchun` | Dispatcher script (`dispatcher.py`) and source staging directory for the runner bundle |
| `/home/vchun/.ssh/ariadnev_gh_runner_ed25519` | `vchun` | Localhost-only SSH private key used to invoke `run-slot.sh` as `gh-runner` |
| `/home/vchun/.config/systemd/user/ariadnev-runner-dispatcher.service` | `vchun` | `systemd --user` unit for the ETag-polling dispatcher |
| `/home/gh-runner/.local/share/ariadnev-runners/` | `gh-runner` | `Dockerfile` build context, `runner-entrypoint.sh`, and rootless setup script |
| `/home/gh-runner/bin/run-slot.sh` | `gh-runner` | Ephemeral slot launcher; reads registration token from stdin and starts one runner container |
| `/home/gh-runner/.config/systemd/user/docker.service.d/10-ariadnev.conf` | `gh-runner` | `systemd --user` drop-in for `gh-runner`'s rootless Docker daemon |
| `/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf` | `root` | Systemd cgroup v2 resource limits for `gh-runner`'s user slice (`<uid>` is `id -u gh-runner`) |

## Resource limits and safety rules

`gh-runner`'s user slice (`/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf`) bounds total CI resource consumption across all slots and sibling containers:

- `MemoryMax=12G`
- `MemorySwapMax=2G`
- `CPUQuota=600%`
- `TasksMax=4096`

Each slot container additionally enforces `--memory=4g --cpus=2` (at most 3 concurrent slots: `slot-1` through `slot-3`).

**System Docker isolation rule:** Existing workstation workloads run on system Docker (`/var/run/docker.sock`). **Never** run `docker system prune` or any container, image, or volume cleanup against system Docker, and **never** mount or point runner tools at `/var/run/docker.sock`. Always inspect, clean, or build images exclusively against `gh-runner`'s rootless Docker socket (`/run/user/<uid>/docker.sock`).

## Operator commands

### Inspect dispatcher and slice limits

Run as `vchun` on `vchun-asus`:

```bash
systemctl --user status ariadnev-runner-dispatcher.service
journalctl --user -u ariadnev-runner-dispatcher.service -n 100 --no-pager

GH_UID=$(id -u gh-runner)
systemctl status "user-${GH_UID}.slice"
cat "/etc/systemd/system/user-${GH_UID}.slice.d/50-ariadnev-limits.conf"
```

### Inspect `gh-runner` rootless Docker and active slot containers

Target `gh-runner`'s user session and rootless socket explicitly:

```bash
GH_UID=$(id -u gh-runner)
sudo machinectl shell gh-runner@ /usr/bin/systemctl --user status docker.service
sudo machinectl shell gh-runner@ /usr/bin/env \
  DOCKER_HOST="unix:///run/user/${GH_UID}/docker.sock" \
  docker ps -a
```

To prune stopped containers or dangling images strictly inside `gh-runner`'s rootless daemon:

```bash
sudo machinectl shell gh-runner@
# Inside the gh-runner shell (verify socket before pruning):
export DOCKER_HOST="unix:///run/user/$(id -u)/docker.sock"
docker info --format '{{.SecurityOptions}}'
docker container prune -f
docker image prune -f
```

### Restart services

```bash
# Restart the ETag polling dispatcher (as vchun)
systemctl --user restart ariadnev-runner-dispatcher.service

# Restart gh-runner's rootless Docker daemon (terminates active runner slots)
sudo machinectl shell gh-runner@ /usr/bin/systemctl --user restart docker.service
```

### Rebuild the runner image

Update digests and SHA-256 checksums in [Dependencies and licences](../rules/dependencies-and-licences.md) first (CORE-09, DEP-05), update `/home/gh-runner/.local/share/ariadnev-runners/Dockerfile`, and build strictly against `gh-runner`'s rootless Docker daemon (passing only the build context directory, never host SSH keys):

```bash
GH_UID=$(id -u gh-runner)
sudo machinectl shell gh-runner@ /usr/bin/env \
  DOCKER_HOST="unix:///run/user/${GH_UID}/docker.sock" \
  docker build --pull -t ariadnev-gh-runner:24.04 /home/gh-runner/.local/share/ariadnev-runners
```

### Manual single-slot registration

Use this only when debugging a single slot outside the dispatcher. Verify the exact SSH key path in `/home/vchun/.config/systemd/user/ariadnev-runner-dispatcher.service`, and pipe the registration token directly over stdin without printing, logging, or storing it in exported variables or CLI arguments (CORE-06):

```bash
# <repo> is one of: ariadnev-feed, ariadnev-feed-backend, ariadnev-feed-frontend, ariadnev-feed-infra
# <slot> is 1, 2, or 3
gh api -X POST "repos/bavanchun/<repo>/actions/runners/registration-token" --jq '.token' \
  | ssh -T -i /home/vchun/.ssh/ariadnev_gh_runner_ed25519 gh-runner@127.0.0.1 \
    "/home/gh-runner/bin/run-slot.sh <slot> bavanchun/<repo>"
```
