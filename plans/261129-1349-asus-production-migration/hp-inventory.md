# HP dependency inventory

Scope is the four Stage 1 checked-out commits. Paths below come from tracked text matches and the full backend deploy directory. Stable public contracts are summarized below. Existing worktrees and HP were left outside the inspection.

## Workspace

- `docs/adr/0032-host-the-backend-on-the-owners-machine.md`
- `docs/architecture/overview.md`
- `docs/roadmap/cost-and-limits.md`
- `docs/roadmap/evidence/backend-release-0-3-0.md`
- `docs/roadmap/evidence/hp-host-security-review.md`
- `docs/roadmap/evidence/hp-hosting-evidence.md`
- `docs/roadmap/evidence/hp-hosting-plan-red-team-review.md`
- `docs/roadmap/evidence/hp-hosting-plan-writer-report.md`
- `docs/roadmap/evidence/hp-runtime-spike.md`
- `docs/roadmap/roadmap.md`
- `docs/rules/dependencies-and-licences.md`
- `docs/vi/adr/0032-host-the-backend-on-the-owners-machine.md`
- `docs/vi/architecture/overview.md`
- `docs/vi/roadmap/cost-and-limits.md`
- `docs/vi/roadmap/evidence/backend-release-0-3-0.md`
- `docs/vi/roadmap/evidence/hp-host-security-review.md`
- `docs/vi/roadmap/evidence/hp-hosting-evidence.md`
- `docs/vi/roadmap/evidence/hp-hosting-plan-red-team-review.md`
- `docs/vi/roadmap/evidence/hp-hosting-plan-writer-report.md`
- `docs/vi/roadmap/evidence/hp-runtime-spike.md`
- `docs/vi/roadmap/roadmap.md`
- `docs/vi/rules/dependencies-and-licences.md`

## backend

- `.github/workflows/ci.yml`
- `.gitignore`
- `CHANGELOG.md`
- `README.md`
- `deploy/hp/backup.sh`
- `deploy/hp/compose-up.sh`
- `deploy/hp/compose.yaml`
- `deploy/hp/deploy-release.sh`
- `deploy/hp/host-audit.sh`
- `deploy/hp/install-units.sh`
- `deploy/hp/lib.sh`
- `deploy/hp/otel-lgtm/loki-config.yaml`
- `deploy/hp/otel-lgtm/tempo-config.yaml`
- `deploy/hp/postgres/init-app-role.sh`
- `deploy/hp/preflight.sh`
- `deploy/hp/projects/production.yaml`
- `deploy/hp/projects/rehearsal.yaml`
- `deploy/hp/provision-secrets.sh`
- `deploy/hp/rabbitmq/entrypoint.sh`
- `deploy/hp/rehearsal-teardown.sh`
- `deploy/hp/restore.sh`
- `deploy/hp/rollback.sh`
- `deploy/hp/secret-refs.txt`
- `deploy/hp/sign-in-check.sh`
- `deploy/hp/systemd/ariadnev-feed-backup.service`
- `deploy/hp/systemd/ariadnev-feed-backup.timer`
- `deploy/hp/systemd/ariadnev-feed-restore-check.service`
- `deploy/hp/systemd/ariadnev-feed-restore-check.timer`
- `deploy/hp/systemd/ariadnev-feed-tunnel.service`
- `deploy/hp/systemd/ariadnev-feed.service`
- `deploy/hp/systemd/ariadnev-host-audit.service`
- `deploy/hp/systemd/ariadnev-host-audit.timer`
- `deploy/hp/tests/run.sh`
- `deploy/hp/tunnel-off.sh`
- `deploy/hp/tunnel-on.sh`
- `deploy/hp/verify-restore.sh`
- `deploy/hp/wait-docker.sh`
- `deploy/hp/wait-healthy.sh`
- `docs/runbooks/hosting-on-hp.md`
- `docs/vi/_root/README.md`
- `docs/vi/runbooks/hosting-on-hp.md`
- `tests/AriadnevFeed.Api.IntegrationTests/Hosting/ProductionHostingTests.cs`

## frontend


## infra


Workspace active references are the architecture overview, roadmap, cost and limits and dependency pins, together with ADR 0032 and their translations. Evidence and release history retain their HP references. Backend deployment tests may match fixture proxy addresses rather than host names. Keep those tests when the address contract is retained. Backend CI lines 206 and 216, the two generated Compose overlays in its ignore file, and the linked systemd scripts are path consumers. Frontend and infra have no HP-specific operational references in the scanned commits. A broad HP match in frontend prototypes is incidental.

The old operational identifiers are `vchun-hp`, `ariadnev-feed-hp`, `deploy/hp`, `~/srv/ariadnev-feed`, `ARIADNEV_PROD_*`, HP's `wlo1`, its `ariadnev-container-tailnet-drop.service`, and HP-specific firewall, lid, sleep and SSH steps in the evidence and runbook. The deploy tree includes eight feed user unit/timer files, network project overrides, and release, secret, migration, backup, restore, tunnel and audit scripts. Reuse feed project identifiers only after checking ASUS for ownership collisions. The public API hostname, issuer and callbacks remain stable. Frontend Workers auth and the infra GitHub rules are cutover dependencies even though neither carries an HP-specific hostname.
