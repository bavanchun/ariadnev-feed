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
