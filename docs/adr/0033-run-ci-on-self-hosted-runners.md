# 0033 Run CI on self-hosted ephemeral runners on ASUS

## Status

Accepted on 2026-11-24 under the project owner's agreement (`"Ừ nhỉ hợp lý đặt gh-runner trên máy asus đi"`, 2026-11-24 14:11 +07). Updates [ADR 0003](0003-use-gitflow-and-github-pro.md).

Superseded by [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) on 2026-12-13: the reinstall of the ASUS host on 2026-12-04 removed the runner fleet, and CI moved to GitHub-hosted `ubuntu-24.04` runners in public repositories. The runner runbook and the runner image pins this record cited are retired.

## Context

The GitHub Actions hosted runner budget on the shared personal account (`bavanchun`) was exhausted across the four repositories (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend`, and `ariadnev-feed-infra`). Because `bavanchun` is a personal GitHub user account rather than a GitHub Organization ([ADR 0003](0003-use-gitflow-and-github-pro.md)), GitHub Actions runner registrations are scoped per repository rather than pooled across an organization.

The owner chose to run CI on the owner's ASUS Arch/Omarchy workstation (`vchun-asus`, 8 CPU cores, 31 GiB RAM) alongside existing workstation workloads on system Docker, keeping zero cloud CI spend while isolating CI jobs from the workstation's primary Docker daemon and user environment.

## Decision

### Isolated host account and rootless Docker

- Provision a dedicated unprivileged user `gh-runner` on ASUS (`vchun-asus`), excluded from the `docker` and `wheel` groups, with home directory permissions `0700`, subordinate UID/GID ranges (`subuid`/`subgid` `165536:65536`), and systemd `linger` enabled.
- Run a dedicated rootless Docker daemon (`docker-rootless-extras 29.9.2`, `slirp4netns`) inside `gh-runner`'s `systemd --user` session, completely isolated from system Docker (`/var/run/docker.sock`) used by existing workstation workloads.

### Resource limits and concurrent slots

- Enforce cgroup v2 limits on `gh-runner`'s user slice (`/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf`): `MemoryMax=12G`, `MemorySwapMax=2G`, `CPUQuota=600%`, and `TasksMax=4096`.
- Run up to 3 concurrent ephemeral runner slots (`slot-1` through `slot-3`), capping each runner container at `--memory=4g --cpus=2` so full CI saturation leaves CPU and memory headroom for existing workstation workloads.

### Digest-pinned runner image and ephemeral execution

- Build a digest-pinned Ubuntu 24.04 runner container image from `ubuntu:24.04@sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b` containing checksum-verified `actions/runner v2.338.2` (`actions-runner-linux-x64-2.338.2.tar.gz`), `docker 29.9.2` static CLI (`docker-29.9.2.tgz`), `docker/buildx v0.39.1` (`buildx-v0.39.1.linux-amd64`), `shellcheck 0.11.0`, plus the `.NET` and Chromium OS libraries required by backend and frontend checks. All image digests, versions, licences, and checksums are recorded in [Dependencies and licences](../rules/dependencies-and-licences.md) (CORE-09, DEP-04).
- Register each runner instance per job with `--ephemeral` and label `ariadnev` (`runs-on: [self-hosted, ariadnev]`) so the container tears down immediately after completing a single job.
- Mount `gh-runner`'s rootless `docker.sock` into each runner container with `--network host` (`TESTCONTAINERS_HOST_OVERRIDE=127.0.0.1`) and an identical host/container slot work path so sibling job containers (including Testcontainers for backend integration tests under TEST-03) resolve bind mounts and mapped loopback ports consistently.

### Per-repository ETag dispatcher

- Run `ariadnev-runner-dispatcher.service` as a `systemd --user` unit under `vchun`, polling queued workflow runs across all four repositories via `gh` with conditional `ETag` (`If-None-Match`) requests to respect GitHub API rate limits.
- When a job is queued and a slot is free, fetch a single-use runner registration token and pipe it strictly over stdin (never logged and never passed in CLI arguments or environment variables, per CORE-06 and SEC-01) over a localhost-restricted SSH key (`from="127.0.0.1,::1",no-pty`) into `/home/gh-runner/bin/run-slot.sh`.

### Workflow rollout and CI contract

- Replace `runs-on: ubuntu-latest` with `runs-on: [self-hosted, ariadnev]` across all four repositories, starting with the workspace reusable policy workflow (`.github/workflows/policy.yml`) and `.github/workflows/ci.yml`, and update the CI contract example in [Git workflow rules](../rules/git-workflow.md).
- Preserve all required job names, pinned Action commit SHAs (CORE-14), and the `policy`/`required` CI contract structure (CORE-16).

## Consequences

- CI runs across all four repositories resume immediately without hosted GitHub Actions minute exhaustion or recurring runner fees.
- Existing workstation workloads on system Docker remain separated from CI execution by OS user isolation, a separate rootless Docker socket, cgroup v2 slice and per-container resource caps, and ephemeral single-job runner containers.
- Short-lived registration tokens stay scoped to a single job registration and never touch disk logs, process argument lists, or container environment variables.
- All repositories retain their existing `policy` and `required` workflow contracts and pinned Action SHAs without loosening CI enforcement (CORE-13, CORE-14, CORE-16).

## Residual risks

- **Shared workstation power and network availability:** CI availability depends on ASUS (`vchun-asus`) remaining powered on, awake, and online; reboots, sleep, or ISP outages pause queued runs until the dispatcher resumes.
- **Per-repository personal-account dispatching:** Because `bavanchun` is a personal GitHub user account, the dispatcher polls each of the four repositories individually with `ETag` (`If-None-Match`) rather than using an organization-wide runner pool; concurrent PR bursts across repositories contend for the 3 shared slots.
- **Container-out-of-container inside the isolated rootless daemon:** Runner containers mount `gh-runner`'s rootless `docker.sock` (`--network host`) to support Testcontainers and container builds. A job executing untrusted code from a repository branch can interact with sibling containers inside `gh-runner`'s rootless daemon, bounded by the unprivileged `gh-runner` account, per-slot `--memory=4g --cpus=2` limits, user-slice cgroup caps, and separation from system Docker and `vchun`'s account.
- **Manual Arch host package updates:** Arch Linux does not provide unattended upgrades; `docker-rootless-extras`, `slirp4netns`, host packages, and the digest-pinned runner container image require manual owner-run host updates (`sudo pacman -Syu`) and periodic image rebuilds per DEP-05.

## Rejected alternatives

- **Increasing the GitHub Actions hosted billing limit:** Avoids operating local runner hardware, but incurs recurring usage charges whenever backend Testcontainers and frontend Playwright suites run across all four repositories.
- **Running the runner directly on the host OS or on system Docker:** Simpler initial wiring, but exposes `/var/run/docker.sock` (root-equivalent) and shares the host daemon directly with existing workstation workloads on system Docker, creating interference and destructive cleanup risks.
- **Migrating `bavanchun` to a GitHub Organization:** Would allow organization-level runner registration and pooling without per-repo dispatching, but disrupts repository URLs, personal GitHub Pro governance ([ADR 0003](0003-use-gitflow-and-github-pro.md)), and established tooling across all four repositories.

## Sources

- [ADR 0003 Use GitFlow and GitHub Pro with a shared account](0003-use-gitflow-and-github-pro.md)
- [ADR 0032 Host the backend on the owner's machine behind a Cloudflare Tunnel](0032-host-the-backend-on-the-owners-machine.md)
- [Dependencies and licences rules](../rules/dependencies-and-licences.md)
- [Git workflow rules](../rules/git-workflow.md)
