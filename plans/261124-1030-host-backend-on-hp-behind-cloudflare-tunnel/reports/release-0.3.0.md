# Release Report: `v0.3.0` (`bavanchun/ariadnev-feed-backend`)

- **Date:** 2026-11-25 (Asia/Saigon)
- **Tag:** `v0.3.0` (annotated tag SHA `7db1192e42a4dc83bcbfbfce516d622410595fc4`, pointing to `2a6fe6f221d6248da4b85bf20f5a8908574b4b24`)
- **Release PR:** [#45](https://github.com/bavanchun/ariadnev-feed-backend/pull/45) (`release/0.3.0 -> main`, merge commit `2a6fe6f221d6248da4b85bf20f5a8908574b4b24`)
- **Changelog commit:** `15ee67e77837c75cc8f7afcf428fb79445edb414` (`git-cliff --tag v0.3.0 -o CHANGELOG.md`)
- **Back-merge PR:** [#46](https://github.com/bavanchun/ariadnev-feed-backend/pull/46) (`main -> develop`, merge commit `82a6bfdc8e867f71cba2f09bce0d54aedb5faaaa`)
- **Source state:** `1ca544bded86448e191f044d62f8dc906d45914d` (`develop` head at release cut)

## Included PRs Since `v0.2.0`

### Features
- `#36` Trust the tunnel proxy and run the hosts in containers
- `#37` Load secrets from files and roll certificates over
- `#38` Rate-limit public and sign-in routes
- `#41` Add the production compose stack for the HP host
- `#42` Add PostgreSQL backups and restore checks
- `#43` Deploy tagged releases and supervise the stack with systemd
- `#44` Add the production sign-in check and the host audit timer

### Maintenance
- `#30` Update dependency dotnet-sdk to v10.0.404
- `#35` Pin the exact .NET SDK and read it from global.json
- `#39` Run workflows on self-hosted runners with draft PR gating
- `#40` Add pinned container images for the api and ingestion hosts

## Gate & Conformance Evidence

- **`develop` CI (`45416141889`) & Release PR #45 CI (`45476596175`):** All 8 jobs green (`build`, `integration`, `contract`, `licences`, `policy / policy`, `images`, `deploy-scripts`, `required`).
- **Build & formatting:** `dotnet restore AriadnevFeed.slnx --locked-mode`, `dotnet build AriadnevFeed.slnx --no-restore -warnaserror` (`0` warnings), and `dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes` passed.
- **Full test suite (`dotnet test --solution AriadnevFeed.slnx`):** `270/270` passed (`0` failed, `0` skipped, `4m 00s 775ms`).
- **OpenAPI contract:** `api/openapi/v1.json` byte-identical (`git diff --exit-code`); `oasdiff breaking` vs `origin/main` reported `0` breaking errors.
- **Packages & licences:** `217` NuGet packages (`check-packages.sh`) and `224` NuGet packages (`check-licences.sh`) passed.
- **Deploy scripts & container images:** `bash deploy/hp/tests/run.sh --static` and `bash deploy/hp/tests/run.sh --host` passed; sequential `docker build --target api` and `docker build --target ingestion` passed and temporary `:gate` images were removed (`0` containers/units left).
- **AppHost stand-in + `k6 run load/smoke.js`:** `PASS` (`3622` requests at `180.26/s`, `0.00%` failed, `7244/7244` checks `100.00%`, `avg=4.8ms`, `p(95)=14.23ms`, threshold `p(95)<100ms`; throwaway Aspire run/secret state cleaned up).
- **Cross-repo conformance (`bash scripts/check-conformance.sh`):** Exited `0` across all four repositories (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend`, `ariadnev-feed-infra`) after frontend PR #53 merged at `8afff77` (`API-09` `0 | PASS` on both `backend` and `frontend`).
- **Owner Agreement (`O-12`):** `"đồng ý release backend 0.3.0 vào main nha"` (recorded 2026-11-24 14:34 +07, pasted verbatim in PR #45).
