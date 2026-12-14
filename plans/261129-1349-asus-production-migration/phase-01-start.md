---
title: "Development and repository preparation"
status: in-progress
---

# Development and repository preparation

1. Activate the workspace pins on ASUS in an attended session. Resolve the missing .NET SDK 10.0.404, Aspire 17.0.0, k6 2.4.0, oasdiff 1.39.0, OpenTofu 1.13.9 and the gh resolution error. Use the existing helper for Node 24.22.3 and pnpm 12.21.0. Run doctor, locked backend restore and a focused unit build/test, and the frontend unit test/build. Before an approved local runtime test, inventory Aspire and frontend ports against live listeners. Use feed-only projects and available loopback ports.
2. Workspace owns the next ADR and its Vietnamese translation under `docs/vi/adr/`. Supersede the HP-specific host, firewall, vault and operations decisions in ADR 0032, cross-link both decisions and update the bilingual docs navigation and active hosting references identified in the inventory. Keep the historical evidence and release records. ADR 0033 remains the CI architecture reference.
3. Backend owns `deploy/hp/` and its consumers. Move the active bundle to `deploy/host/`. Update hardcoded paths in deploy/rollback scripts, existing systemd units, tests, generated overlay ignore entries, README and bilingual hosting runbook. Keep Compose IDs `ariadnev-feed`, `ariadnev-feed-rehearsal` and `ariadnev-feed-test`, runtime root `/home/vchun/srv/ariadnev-feed`, production ref prefix `ARIADNEV_PROD_`, and release/state conventions. Validate native Docker socket/project labels and resolve ASUS Wi-Fi and host-audit settings from actual interfaces. Review secret transport before execution. The present host audit passes vault JSON to Python via argv, so use an approved metadata-only route or pipe through stdin without emitting values. Verify noninteractive certificate-expiry monitoring independently of boot.
4. Obtain owner approval before updating the two `deploy/hp` references in backend `.github/workflows/ci.yml`. Keep all static checks, required jobs and rulesets intact. Test the install/deploy and rollback paths across the release layout change. First ASUS deployment has no previous tag. Confirm annotated backend release tag is reachable from `origin/main` and record the commit and resulting image IDs.
5. Frontend owns the Workers BFF. Verify `wrangler.jsonc`, server env and auth tests against the existing public URLs. The proposed same-hostname move needs no frontend source change. Only update the bilingual runtime runbook/README if its documented operator route changes. Workers secret changes are owner operations.
6. Infra owns `stacks/github` and its rule tests. The inventory found no HP coupling in infra. The tunnel remains a documented manual Cloudflare operation under ADR 0032, with any later IaC adoption governed by ADR 0016. Confirm rule and runner conformance before release, with existing rulesets and CI wiring.

Use GitFlow, English Conventional Commits and required CI checks. Quote current owner consent for any merge into `main`. Run shellcheck and hosting static tests, bilingual docs parity/link checks and workspace conformance. Stage 1 creates only this plan and reports.

## Step status on 2026-12-14

| Step | Status | Summary |
|---|---|---|
| 1 Local tooling | Open | Tools installed and doctor passes with them on `PATH`; build and test not run |
| 2 ADR and docs | Done | Workspace #46 |
| 3 Bundle move | Open | Code merged (backend #58, #62, #63); host validation open |
| 4 CI paths and release | Done | Backend `v0.4.0` tagged on `main`; image IDs not recorded yet |
| 5 Frontend check | Done | Repository side only; deployed Workers values are an owner check |
| 6 Infra check | Done | No HP coupling; rule and conformance checks pass |

### 1. Local tooling

- [x] Pinned tools are installed. `bash scripts/doctor.sh` exits 0 with `~/.dotnet` on `PATH` under `mise exec`: .NET SDK 10.0.404, Aspire 17.0.0, k6 2.4.0, oasdiff 1.39.0, OpenTofu 1.13.9, gh 2.106.0, Node 24.22.3, pnpm 12.21.0.
- [ ] Activate them in the shell. In a plain non-interactive shell doctor exits 1: `dotnet` is missing from `PATH` and `node` is 26.13.1.
- [ ] Locked backend restore and a focused unit build and test on ASUS. Not run; no record of a run was found. CI runs on GitHub-hosted runners and does not prove the local setup.
- [ ] Frontend unit test and build on ASUS. Not run.
- [ ] Port inventory before an approved local runtime test. A listener snapshot on 2026-12-14 showed 3000, 13000 and 13100 free, 8080 and 8081 taken by other work, and 18081 taken on a container bridge address only. Repeat it before the test.

### 2. ADR and docs

- [x] [ADR 0034](../../docs/adr/0034-host-ariadnevfeed-on-asus.md) and its translation exist, ADR 0032 links to it, and the docs navigation, architecture overview, roadmap, cost page and dependency pins were updated (workspace #46). The firewall sentence in the architecture overview still described the HP rules and is corrected with this status update.

### 3. Bundle move

- [x] The bundle is in `deploy/host/`; `develop` has no file under `deploy/hp/`. Scripts, units, tests, ignore entries, README and the bilingual runbook follow (backend #58). Compose IDs, the runtime root and the `ARIADNEV_PROD_` prefix are unchanged.
- [x] Secret transport: vault JSON reaches the parser on stdin (#58), and temporary secret files stay on tmpfs (#63).
- [x] Feed-scoped nftables rules, a system unit, and install and rollback scripts (backend #62). Nothing is installed on the host.
- [ ] Validate the Docker socket and project labels on ASUS. The current Docker context is `kiri`, not the native engine.
- [ ] Settle the Wi-Fi and host-audit settings on the host. The interface name `wlp4s0` matches, but `iw` is not installed.
- [ ] Verify noninteractive certificate-expiry monitoring independently of boot. The weekly timer and its static test exist; no certificate or unit exists on ASUS yet.

### 4. CI paths and release

- [x] Owner approval for the two `ci.yml` paths is quoted in backend #58. The required jobs passed on #58, #62 and #63.
- [x] Install, deploy and rollback across the release layout change are covered by `deploy/host/tests/run.sh`, run by the `deploy-scripts` CI job. No live deployment has run.
- [x] Annotated tag `v0.4.0` is on merge commit `2fb2c04` in `origin/main` (backend #76; `main` push run `49290271326` passed). It contains `ea47cbb` (#58). Back-merge #77 (`fbf191e`; `develop` push run `49291609820` passed). See the [release evidence](../../docs/roadmap/evidence/backend-release-0-4-0.md).
- [x] Record the release commit: `2fb2c046a7221862569c3a16c595614a9c1121c6`.
- [ ] Record the image IDs. No image has been built on ASUS.

### 5. Frontend check

- [x] `src/server/env.ts` reads `API_BASE_URL`, `PUBLIC_ORIGIN`, `OIDC_ISSUER`, `OIDC_CLIENT_ID` and `OIDC_CLIENT_SECRET`. `wrangler.jsonc` sets none of them, so the values belong to the Workers settings. Auth unit tests exist and CI passed on `develop` at `a490d6b`. No route change, so no runbook change.

### 6. Infra check

- [x] `infra` `develop` has no HP reference. CI passed on `develop` at `c5e0c47`, with the rule tests in `stacks/github/tests/`.
- [x] `bash scripts/check-conformance.sh` on 2026-12-14: every row PASS or N/A with the .NET SDK on `PATH`. A first run without it could not evaluate the backend denied-packages row.
