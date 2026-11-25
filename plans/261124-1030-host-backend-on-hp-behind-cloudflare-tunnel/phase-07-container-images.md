---
phase: 7
title: "Phase 7: Container images"
status: completed
priority: P1
effort: 0.75d
dependencies: [6]
repo: backend
branch: feature/container-images
pr_title: "build(docker): add pinned container images for the api and ingestion hosts"
---

# Phase 7: Container images

## Overview

Add one multi-stage `Dockerfile` with two final targets, `api` and `ingestion`. The SDK and runtime base images are pinned by digest. The images run as non-root on the chiseled runtime, and their healthcheck is the probe mode from phase 4. CI builds both targets on every PR (CORE-16 item C1, agreed by the owner in O-15). Nothing is pushed to a registry: HP builds from the release tag in phase 13.

## Context

- Read: `AGENTS.md`, `.policy/core.md` (CORE-09, CORE-14, CORE-16), workspace `docs/rules/{dependencies-and-licences,git-workflow}.md` (CI contract), backend `.github/workflows/ci.yml`, `global.json` (SDK band `10.0.400`, CI uses `10.0.404`), `Directory.Build.props`, `nuget.config`.
- Digests: `plan.md` "Pinned versions". Re-check both MCR digests on the day with `ak-docs-seeker` (`curl -sI` on the MCR manifest with the OCI index `Accept` header) and record the check in the PR body.
- The API build generates `api/openapi/v1.json` through `Microsoft.Extensions.ApiDescription.Server`. Inside the image build that must not run, or must not write outside the build stage.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (.NET container images, chiseled `extra` variant contents, `APP_UID`, `docker build` with `--target`), `ak-devops`, `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. `Dockerfile` at the backend root:
   - Stage `build`: `FROM mcr.microsoft.com/dotnet/sdk:10.0.404@sha256:8c6edfb26c85153f236d26efebd9ad349aec403583f343f201ee67838b23658d`. First copy only the files restore needs (solution, props, `global.json`, `nuget.config`, project files, lock files), then `dotnet restore --locked-mode` for the two host projects, then the sources. `dotnet publish` each host with `-c Release --no-restore -p:UseAppHost=false` and OpenAPI document generation off, into `/out/api` and `/out/ingestion`.
   - Targets `api` and `ingestion`: `FROM mcr.microsoft.com/dotnet/aspnet:10.0.15-noble-chiseled-extra@sha256:cae5b962bfb786606def03d250c6a645cc98839095c89e806e4bd8978a68115b`. Copy the publish output, set `USER $APP_UID`, `ENTRYPOINT ["dotnet", "AriadnevFeed.Api.dll"]` (or the Ingestion DLL), and OCI labels `org.opencontainers.image.{source,revision,version,licenses}` from build arguments `REVISION` and `VERSION`. No `HEALTHCHECK` in the Dockerfile; compose defines it with the right port.
2. `.dockerignore`: exclude `**/bin`, `**/obj`, `.local`, `TestResults`, `.git`, `tests/**` except what restore of the two hosts needs (none), `load`, `docs`.
3. The test projects, the AppHost and the GitHub stand-in are not in any image.
4. **CI job `images` (C1, needs owner agreement CORE-16):** checkout pinned by SHA (same as the other jobs), `docker build --target api` and `--target ingestion` with `REVISION=${{ github.sha }}`. For each image, run three checks: the image user is not root (`docker inspect -f '{{.Config.User}}'` is not empty and not `0`); `docker run --rm <image> --health-probe http://192.0.2.1/` exits `2` (proves the runtime starts and refuses a non-loopback URL); and the image holds no key or dotenv file (export the filesystem with `docker create` and `docker export`, then assert that no path matches `*.pfx`, `*.p12`, `*.key` or `*.env`). `timeout-minutes: 20`, `permissions: contents: read`. Add `images` to `required.needs`. The job has no job-level `if:` and no `continue-on-error` (CI contract).
5. README section "Container images": how to build both targets locally, the pins and how to update them by hand (DEP-05), and the image user. Vietnamese copy.

## Files owned (backend)

`Dockerfile`, `.dockerignore`, `.github/workflows/ci.yml` (new `images` job and its entry in `required.needs`, nothing else), README section "Container images" and `docs/vi/_root/README.md`.

## Implementation steps

1. Worktree, branch `feature/container-images`.
2. Check that O-15 (agreement to C1) is recorded. If not, do everything except the CI job, report `DONE_WITH_CONCERNS`, and the lead escalates.
3. Write the Dockerfile and `.dockerignore`. Build both targets locally and record the image sizes and the build peak memory (`docker stats` and `free -m` during the build). Phase 10 sets the `MemAvailable` threshold of `preflight.sh` from this number. Keep one build at a time, with no AppHost running.
4. Run each image once against throwaway Postgres, Valkey and RabbitMQ containers on a scratch network `images-check` (subnet `172.30.237.0/24`, never the production project), with `ASPNETCORE_ENVIRONMENT=Development` and the stand-in disabled, to prove it starts and `/v1/health` answers. Then remove them.
5. Add the CI job and run `actionlint` and `zizmor` locally (the policy job runs them too).
6. README and translation, validation, `ak-code-review`, hand-off.

## Roles and hand-off

Worker leaves changes uncommitted. HP-BE-Git opens the PR with the phase's title; the PR body quotes O-15 for the `ci.yml` change. End with the status block, validation output, image sizes, changed files and the PR body draft.

## Validation

```bash
cd backend
docker build --target api -t ariadnev-feed-api:check --build-arg REVISION="$(git rev-parse HEAD)" --build-arg VERSION=check .
docker build --target ingestion -t ariadnev-feed-ingestion:check --build-arg REVISION="$(git rev-parse HEAD)" --build-arg VERSION=check .
docker inspect -f '{{.Config.User}}' ariadnev-feed-api:check ariadnev-feed-ingestion:check
docker run --rm ariadnev-feed-api:check --health-probe http://192.0.2.1/; test $? -eq 2
git diff --exit-code -- api/openapi/v1.json
actionlint .github/workflows/ci.yml
bash .policy/check-ci-contract.sh .github/workflows/ci.yml dotnet
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
docker image rm ariadnev-feed-api:check ariadnev-feed-ingestion:check
```

## Risks

| Risk | Mitigation |
|---|---|
| A build on HP takes RAM from a running worker | One build at a time, at the start of a phase. The build peak is recorded in step 3 and in the runbook |
| Chiseled `extra` lacks something the hosts need (for example `libgssapi` for Npgsql Kerberos, which is not used) | Step 4 runs both hosts against real dependencies |
| `--locked-mode` restore inside Docker differs from CI | Same lock files and SDK version as CI; the build fails loudly |

## Rollback

Revert the squash commit. Removing the `images` job also needs the owner's agreement (CORE-16).
