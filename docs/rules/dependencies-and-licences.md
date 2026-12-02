# Dependencies and licences rules

Group DEP. Builds on CORE-01 (two-tier licences) and CORE-09 (exact pins). The lists below are shipped in each repo under `.policy/`: `licences-allowed.txt`, `licences-denied.txt`, `packages-denied.txt`.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| DEP-01 | Check every dependency against the allow list and deny list by licence (SPDX identifier) and by package name. A package on the name deny list is refused at every version, even when an old release carries a permissive licence. | The licence of an old release does not make the maintained line usable. | `licences` CI job in `backend` and `frontend` (`check-packages.sh`, `check-licences.sh`). |
| DEP-02 | .NET: Central Package Management with lock files, and no `VersionOverride` in any project file. | One version per package, and a restore that cannot drift. | `check-packages.sh` fails on `VersionOverride`; `dotnet restore --locked-mode` in CI. |
| DEP-03 | pnpm is pinned through the `packageManager` field and installs run with a frozen lock file. | The same install on every machine and in CI. | `pnpm install --frozen-lockfile` in the `verify` CI job. |
| DEP-04 | Keep the table below current for dependencies that are not packages: container images, command-line tools, providers and actions, each with its licence. | Package tools do not see these, so nothing else would notice a licence problem. | Review. No machine-readable licence source exists for images, binaries or providers. |
| DEP-05 | Renovate proposes updates for NuGet, npm, GitHub Actions and OpenTofu providers from the shared preset, one group per pull request into `develop`; every Renovate PR passes the same checks and CORE-09 and is merged only with the owner's agreement (GIT-05); workflow updates need the owner's agreement (CORE-16); container images and checksum-pinned tools are updated by hand. | Automated updates keep packages and providers current without weakening exact pins, licence checks or owner review; if the hosted app cannot refresh NuGet lock files, the git agent regenerates them on the Renovate branch before merge. | Shared preset `renovate/default.json` and per-repo `renovate.json`, CI policy and licence checks, and review (GIT-05, CORE-16). |

## Licence lists

Library tier (linked into our code): MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC, PostgreSQL, MPL-2.0, Unlicense, Python-2.0, CC-BY-4.0, 0BSD, the pair Apache-2.0 WITH LLVM-exception, and OFL-1.1 for font files and the packages that only distribute them (ADR 0024; it does not open the tier to OFL-licensed code). Standalone tier (services and tools that run on their own, unmodified): any OSI-approved licence, plus BlueOak-1.0.0, CC0-1.0, CC-BY-4.0, 0BSD and the pair Apache-2.0 WITH LLVM-exception. Denied in both tiers: commercial, BUSL-1.1, SSPL-1.0, RSAL, SSAL and any licence that forbids commercial use. `licences-allowed.txt` carries a `[library]` and a `[standalone]` section; an `OR` expression passes only when one alternative is in the library tier. A licence with an exception (`X WITH Y`) passes only when that exact pair has its own line in the tier; `Apache-2.0` alone does not allow `Apache-2.0 WITH Made-Up-Exception`, and the pair does not allow `Apache-2.0` alone. The pair `Apache-2.0 WITH LLVM-exception` is owner-approved (2026-11-23) for the Bytecode Alliance WebAssembly toolchain packages the frontend build uses.

The name deny list has a NuGet section and an npm section. It holds MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer.CSharp and packages of the same family. The file has one name per line under a `[nuget]` or `[npm]` header; matching is case-insensitive; a name ending in `*` matches every package whose name starts with the text before the `*` (for example `@syncfusion/*` matches every package in that scope), and a name without `*` must match the whole package name.

## Policy tooling (not packages)

Versions and checksums were looked up on 2026-11-22 from the official release pages. Downloaded binaries are verified against the checksum shown before they run.

| Item | Version | Licence | Used for | Pin |
|---|---|---|---|---|
| lefthook | 2.2.2 | MIT | git hooks | Homebrew formula version |
| gitleaks | 8.30.1 | MIT | secret scan | CI: `gitleaks_8.30.1_linux_x64.tar.gz` sha256 `551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb` |
| actionlint | 1.7.12 | MIT | workflow lint | CI: `actionlint_1.7.12_linux_amd64.tar.gz` sha256 `8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8` |
| zizmor | 1.32.0 | MIT | workflow security lint | CI: `zizmor-x86_64-unknown-linux-gnu.tar.gz` sha256 `bb110cc765eca9cd7efb2e284a956be5974c60027b0970f16397d86208a9957b` |
| yq (mikefarah) | 4.54.3 | MIT | reading workflow YAML | CI: `yq_linux_amd64` sha256 `129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973` |
| jq | 1.8.2 | MIT | JSON in hooks and checks | preinstalled on runners and on the workstation |
| git-cliff | 2.14.2 | MIT OR Apache-2.0 | changelog | pinned where release tooling lands |
| actions/checkout | v7.0.1 | MIT | CI checkout | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| Renovate (hosted app) | 44.257.9 (config validator CLI); hosted GitHub App | AGPL-3.0-only | automated dependency updates (standalone service) | shared preset `renovate/default.json`; validator pinned to `renovate@44.257.9` |

The `policy.yml` workflow installs the four CI binaries itself from the pinned URL and checksum above; it does not use an install script.

## Container images and deploy tooling

Looked up on 2026-11-24 from the Docker Hub tag API, MCR manifests (`Docker-Content-Digest`), .NET release metadata (`10.0.15` / SDK `10.0.404`), and upstream GitHub releases.

| Item | Version | Licence | Used for | Pin |
|---|---|---|---|---|
| `shellcheck` | `0.11.0` | `GPL-3.0-only` | deploy script lint in backend CI (standalone) | `shellcheck-v0.11.0.linux.x86_64.tar.xz` sha256 `8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198` |
| `docker/compose` (CLI plugin) | `v5.6.1` | `Apache-2.0` | deploy script static compose validation in backend CI (standalone) | `docker-compose-linux-x86_64` sha256 `47737f4236e6d3ccea7291995203f8f018058783b4c3a9469119811a0b5db8c0` |
| `mcr.microsoft.com/dotnet/sdk` | `10.0.404` | `MIT` | .NET build and test stage (build and check tool) | `sha256:8c6edfb26c85153f236d26efebd9ad349aec403583f343f201ee67838b23658d` |
| `mcr.microsoft.com/dotnet/aspnet` | `10.0.15-noble-chiseled-extra` | `MIT` | API and Ingestion container runtime (standalone) | `sha256:cae5b962bfb786606def03d250c6a645cc98839095c89e806e4bd8978a68115b` |
| `pgvector/pgvector` | `0.8.7-pg18` | `PostgreSQL` | production and rehearsal PostgreSQL database (standalone) | `sha256:38681dc6eaf55308e2a4c6de392d131652dcfac70e1263e35cd9b5ea3fe39782` |
| `rabbitmq` | `4.3.7` | `MPL-2.0` | message broker (standalone) | `sha256:6c988780c85e08b7f12395973b89bda8fb3fe2f656498a74b1479a37f9903e48` |
| `valkey/valkey` | `9.2.0` | `BSD-3-Clause` | distributed cache (standalone) | `sha256:1c2b25b09f354c66fe994733acdf12fcfd4bdf6f3bd92b88a93a70378d884056` |
| `grafana/otel-lgtm` | `0.41.1` | `Apache-2.0` (bundles `AGPL-3.0-only` Grafana, Loki, Tempo) | internal observability stack (standalone, unmodified) | `sha256:1b852b77d7bcadb7699bfe7c78a51d059dff85168de674728cf7abf4474645e5` |
| `cloudflare/cloudflared` | `2026.11.2` | `Apache-2.0` | outbound Cloudflare Tunnel connector (standalone) | `sha256:55c7e3e8d89d5e8d20b75a82f3602cbf98e06db406e73e282073cfdc5a9a3af6` |

Container images are pinned by digest in `backend/Dockerfile` and `backend/deploy/host/compose.yaml`; updated by hand (DEP-05).

## CI runner image and host binaries

Looked up on 2026-11-24 from Docker Hub manifests, GitHub Releases (`actions/runner`, `docker/buildx`), and official static Docker tarballs (`download.docker.com`). Verified against checksums before building the runner image or installing on ASUS (CORE-09, DEP-04); updated by hand (DEP-05).

| Item | Version | Licence | Used for | Pin |
|---|---|---|---|---|
| `ubuntu` | `24.04` | `Multiple OSI (Ubuntu standalone container base)` | CI runner container base OS | `sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b` |
| `actions/runner` | `v2.338.2` | `MIT` | self-hosted GitHub Actions runner agent (standalone) | `actions-runner-linux-x64-2.338.2.tar.gz` sha256 `baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40` |
| `docker` (static CLI) | `29.9.2` | `Apache-2.0` | Docker CLI inside runner container (standalone) | `docker-29.9.2.tgz` sha256 `9ac259999fd5e863f7694c728ef23d480616b1e5639328fa309befd4243d69eb` |
| `docker-rootless-extras` | `29.9.2` | `Apache-2.0` | rootless Docker daemon tooling for `gh-runner` (standalone) | `docker-rootless-extras-29.9.2.tgz` sha256 `f2663b230a7afc13dea88fc589685331d01f5f3fc458b92ab40e2388db452ed2` |
| `docker/buildx` | `v0.39.1` | `Apache-2.0` | Docker Buildx CLI plugin inside runner container (standalone) | `buildx-v0.39.1.linux-amd64` sha256 `903090816da68f8bc1a2ff5346dd163a5adacfce4548d003c75df42cd47a9bf4` |
