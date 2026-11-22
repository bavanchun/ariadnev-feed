# AriadnevFeed

AriadnevFeed is a Vietnamese and English developer feed for discovering repositories, releases and technical articles. The product is being built for [feed.ariadnev.com](https://feed.ariadnev.com).

## Repositories

| Repository | Local path | Purpose |
|---|---|---|
| [Workspace](https://github.com/bavanchun/ariadnev-feed) | `.` | Shared rules, policy, plans and tooling |
| [Backend](https://github.com/bavanchun/ariadnev-feed-backend) | `backend/` | .NET API and ingestion |
| [Frontend](https://github.com/bavanchun/ariadnev-feed-frontend) | `frontend/` | TanStack Start web app |
| [Infrastructure](https://github.com/bavanchun/ariadnev-feed-infra) | `infra/` | OpenTofu and GitHub governance |

The [repository manifest](.policy/repos.txt) supplies the clone targets and local paths.

## Get started

Install Git, [GitHub CLI](https://cli.github.com/) and [Lefthook](https://lefthook.dev/). Use a GitHub account with access to all four repositories.

```bash
gh auth login
gh repo clone bavanchun/ariadnev-feed -- --branch develop
cd ariadnev-feed
bash scripts/bootstrap.sh
```

Bootstrap clones missing repositories on `develop` and installs hooks where `lefthook.yml` exists. It preserves existing checkouts. It ends by running [doctor](scripts/doctor.sh), which reports the tools to install or activate. See the [tool pins](docs/rules/dependencies-and-licences.md#policy-tooling-not-packages) and the version files named in the output.

## Verify the workspace

```bash
bash scripts/doctor.sh
bash scripts/check-conformance.sh
```

Both commands return `0` when checks pass, `1` when there is a violation, and `2` when a prerequisite is missing and there are no violations. Each conformance row has its own result. Restore child dependencies using their setup instructions. Fetch `origin` in each checkout before running conformance so the history and API checks use current remote-tracking refs. The gate also reads GitHub branch and ruleset metadata through `gh`.

The scripts default to the workspace containing them. From another checkout, set `WORKSPACE_ROOT` to the workspace you want to check.

Start with the [core rules](docs/rules/00-core.md), then use the [documentation index](docs/README.md) for topic rules, architecture, decisions and the roadmap.

[Tiếng Việt](docs/vi/_root/README.md)
