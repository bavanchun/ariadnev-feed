# Red-team review: host the backend on HP behind a Cloudflare Tunnel

Date: 2026-11-24 (Asia/Saigon). From hp-fable-review-public-host to vchun-lead-hp.
Reviewed: `plan.md`, `phase-01` to `phase-11`, `reports/plan-writer-report.md`, against the owner order, the smoke milestone, the rules, backend `develop` (`2c32419`) and read-only checks of the HP host. Nothing was changed on the host or in any repo.

## Verdict

**READY_AFTER_FIXES** — 1 blocker, 13 major, 12 minor.

The design is sound: tunnel-only exposure, an internal data network, attended vault reads, boot without the vault, tag-only deploys, verified backups. The findings are mostly wrong host facts, an untested core mechanism, and operations details that would fail late (in phase 10, with the owner waiting) or damage production after go-live. All are fixable in the plan text and the phase 1 spike; none needs a new design.

## Findings

### Blocker

**F1. The `edge` subnet `10.250.0.0/24` cannot resolve DNS on this host, so cloudflared never connects and the API cannot reach GitHub.**
- Where: `plan.md` Target runtime; `phase-05` requirement 1 (networks, `Hosting__TrustedProxyNetworks__0=10.250.0.0/24`); `plan.md` fact row "ufw installed but its state is unreadable without root".
- Problem: the fact is wrong, and the real state breaks the design. ufw is already enabled with default `DROP` on INPUT. Docker on this host sends container DNS to the host at `172.17.0.1`, and ufw allows that only from `172.16.0.0/12` and `192.168.0.0/16`. A container whose only (or default) network is `10.250.0.0/24` has its DNS queries dropped. cloudflared is only on `edge`; the API's default route is `edge` because `data` is internal. Phase 5's private run would not notice (no tunnel token, no GitHub credentials, ingestion is on a `172.x` network), so this fails in phase 10 after the owner has done O-4 and O-7.
- Evidence (all world-readable): `/etc/docker/daemon.json` has `"dns": ["172.17.0.1"]`; `/etc/systemd/resolved.conf.d` has `DNSStubListenerExtra=172.17.0.1`; `/etc/ufw/ufw.conf` `ENABLED=yes`; `/etc/default/ufw` `DEFAULT_INPUT_POLICY="DROP"`; `/etc/ufw/user.rules` tuples `allow udp 53 172.17.0.1 any 172.16.0.0/12 in` and `... 192.168.0.0/16 in` (comment `allow-docker-dns`).
- Fix:
  1. Replace the fact row with the real ufw state above.
  2. Give all four networks fixed subnets inside `172.16.0.0/12` (for example `edge` `172.30.250.0/24`), checked against `ip route` and Docker's default pools, and change `Hosting__TrustedProxyNetworks__0` with it. Fixed subnets also stop Docker from later picking a `192.168.x` pool that overlaps the LAN (`192.168.1.0/24`).
  3. Add a spike step in phase 1: from a container on the planned `edge` subnet, resolve and reach a public name; from a container on an `internal` network, show it cannot.
  4. Add to phase 5 step 6 an explicit DNS and outbound check from inside the `edge` network (`curl -sI https://github.com` with the SDK image), so the failure cannot hide until phase 10.

### Major

**F2. Compose secrets from the environment were not tested in the container shape the plan uses, and probably fail with `read_only: true`.**
- Where: `phase-01` steps 1 and 3; `phase-05` requirement 1 ("`read_only: true`" for api, ingestion, migrate, valkey, cloudflared; secrets with an `environment:` source).
- Problem: Compose does not mount environment-sourced secrets; it copies them into the container's filesystem after create. A read-only root filesystem refuses that copy ("container rootfs is marked read-only"). The spike probes only a default, writable, root-user valkey container, so it would report "confirmed" for a mechanism the real services cannot use. The whole secrets design rests on this.
- Evidence: [Docker forum: secrets with read-only rootfs](https://forums.docker.com/t/feature-request-ability-to-use-secrets-with-read-only-rootfs/145002); [docker/compose#10663](https://github.com/docker/compose/issues/10663) (environment secrets and the container user).
- Fix: phase 1 step 1 must run the probe with the exact production shape: `read_only: true`, `cap_drop: [ALL]`, `no-new-privileges`, a non-root `user:`, on the pinned chiseled `aspnet` image and on the cloudflared image (both have no shell: use the secret as a file the entrypoint must read, or check with `docker cp`/`docker inspect`, never by printing). Record file owner and mode as seen by the non-root user. If the copy fails, state the fallback in the plan now: drop `read_only` on the services that take secrets (and say so in the threat model), rather than letting phase 5 improvise. Also probe with 17 secrets at once, one of them 5 KB (a base64 PKCS#12), not one short value.

**F3. Owner step O-3 is wrong about how `ak` grants work; deploys will stop for approval far more often than "once".**
- Where: `plan.md` O-3 ("once; again after a pacman update of docker"), risk row 2; `phase-05` requirement 4; `phase-07` requirement 1.2 and context.
- Problem and evidence (`ak secrets grant --help`, `approve --help`, `run --help`, ak 3.3.0-beta.3):
  - "An allow expires after 24h unless --ttl or --persist says otherwise", and the default answer in `ak secrets approve` is "Allow for a while". A deploy next week needs approval again.
  - A grant is keyed by secret, **project**, **caller binary fingerprint** and purpose. "Two git worktrees of one repository are two projects." Phase 5, phase 7 and every `releases/<tag>` worktree are different projects (or the shared `default` slot), so approvals do not carry over. The caller fingerprint is the agent binary, which changes when the agent CLI updates, not only when docker does.
  - 17 refs means 17 approval prompts, each answered with one of four keys. Exit 9 exists: "the caller raised too many approval requests and is in its cool-down". The spike tests one ref.
  - O-3 is therefore not "exactly one command or click path": it does not say which answer to give, for how many requests, or that `/usr/bin/curl` also needs a grant (the plan-writer report says so, `plan.md` does not).
- Fix: phase 1 must test a 17-ref run and record the cool-down behaviour, the project slot used from `~/srv/...`, and what happens when the same command runs from a second directory. Scripts pass a fixed `--project` and `--purpose`. Rewrite O-3 with the exact answer per prompt (see owner question 4), and state the true re-approval triggers: expiry, a new release directory if the slot is per worktree, an agent CLI update, a docker update. Split the curl grant for `sign-in-check.sh` into its own owner step.

**F4. Production secrets are created and used in phase 5, from an unreviewed script, with unreviewed images, before the owner has answered Q2 and Q3.**
- Where: `phase-05` steps 4 to 7; `plan.md` O-2 (script path inside the phase 5 worktree); `plan.md` Open questions ("Q2, Q3 and Q5 must be answered before phase 10"); `phase-07` step 3.
- Problem: O-2 has the owner run `provision-secrets.sh` from an uncommitted worktree, before the lead's PR review and before CI. It generates the production signing keys and passwords. Those values are then injected into `dev-<sha>` images built from the same unmerged worktree, twice (phases 5 and 7). With sync on, the values leave HP at O-2, although the plan lets the sync question (Q2) wait until phase 10. This also contradicts the order's "updates only from tags" for anything that holds production values.
- Fix: phases 5 and 7 use a rehearsal set (`provision-secrets.sh --prefix ARIADNEV_REHEARSAL_ --environment development`, compose project `ariadnev-feed-rehearsal`), deleted at the end of phase 7. Move O-2 for the production refs to phase 10, run from `~/srv/ariadnev-feed/source` at the `v0.3.0` tag. Move the Q2 and Q3 deadline to "before O-2".

**F5. After go-live, the plan's own clean-up and rollback commands delete the production database.**
- Where: `phase-05` step 7 and Rollback (`docker compose -p ariadnev-feed down -v`); `phase-07` step 4 and Rollback; `phase-11` risk row 1 (a failed reboot test sends a worker back to a backend bugfix); `plan.md` "each stops every container it started".
- Problem: rehearsal and production share the project name `ariadnev-feed`. Any rerun of a phase 5 or 7 step after phase 10 (a bugfix, a hotfix, the reboot-test failure path) runs `down -v` on the live volumes. Nothing mechanical stops it: `policy/hooks/agent-guard.sh` has no docker rule at all. Workers also habitually prove "0 containers left", which now conflicts with a stack that must stay up.
- Fix: the project name `ariadnev-feed` is used only by `deploy-release.sh`, `rollback.sh` and the units. Every test, rehearsal and worker run uses another project name, and the scripts refuse `down -v` on the production project. Add a line to the runbook and to `PROTOCOL-HP.txt`: never run `docker compose down`, `docker volume rm/prune` or `docker system prune --volumes` on HP without the lead. Ask the owner for a guard rule (owner question 6).

**F6. The threat model says a compromised container cannot reach beyond the stack; on this host it can reach the home LAN and probably the tailnet.**
- Where: `plan.md` risk row "A compromised API container reaches host services through the bridge gateway"; `phase-08` requirement 1 "attacker reach" table ("not the host, given ufw and no published ports"; cloudflared "edge network only").
- Problem: ufw INPUT protects the host only. Forwarded traffic from containers is governed by `DOCKER-USER`, and the rules installed here return (allow) everything whose source is private. So `api`, `ingestion` and `cloudflared` can open connections to `192.168.1.0/24` (the router's admin page at `192.168.1.1`, every other home device) and, through `tailscale0`, likely to the owner's other machines as node HP. The same path lets anyone who controls the Cloudflare account publish a LAN device through the tunnel by adding a route. The application SSRF guard (`AddressGuard.cs`, which does block these ranges) does not help once code runs in the container.
- Evidence: `/etc/ufw/after.rules`: `-A DOCKER-USER -j RETURN -s 10.0.0.0/8`, `-s 172.16.0.0/12`, `-s 192.168.0.0/16`; route `192.168.1.0/24 dev wlo1`.
- Fix: add an owner step (sudo, one command the lead writes after the spike confirms it) that inserts `DOCKER-USER` drops for new connections from the stack's subnets to `192.168.0.0/16`, `10.0.0.0/8`, `100.64.0.0/10` and `169.254.0.0/16`, with the DNS exception to `172.17.0.1:53`. Add a phase 5 check from inside each network (`curl -m 3 http://192.168.1.1/` must fail). Correct the reach table and the ADR's residual risks. If the owner declines the rule, the ADR must say plainly that a container compromise exposes the home network.

**F7. The host firewall step O-8 is built on wrong facts and misses what is actually open.**
- Where: `plan.md` O-8, fact row 4; `phase-08` requirements 2 and Validation.
- Problem: ufw is already on with default deny (see F1), and there is no rule allowing port 22, so SSH is already closed on the LAN. O-8 mostly repeats the current state. What is open to everyone on the LAN is LocalSend (`allow tcp/udp 53317 0.0.0.0/0`, also in `user6.rules`), which the plan never mentions. Tailscale normally accepts all tailnet traffic in its own chain ahead of ufw, so "SSH on `tailscale0` only" is decided by the tailnet ACL, not by the ufw rule; nobody has checked this. Phase 8 also depends only on phase 1 but its worker checks need "the private stack from phase 5 started", which phase 5 has already removed.
- Fix: make the first owner step read-only: `sudo ufw status verbose && sudo iptables -S INPUT | head -20 && sudo iptables -S DOCKER-USER`. Write O-8 from that output (likely: delete the two 53317 rules if LocalSend is not needed, keep the DNS rules, add the F6 rules). State in the review who can reach HP over the tailnet. Split phase 8: threat model and owner steps after phase 1; the container and network checks move into phase 10 (or phase 8 depends on phase 7's rehearsal stack).

**F8. Rate limits keyed by client IP do not fit a backend that is called by a BFF.**
- Where: `plan.md` decision "Rate limits in the API (per client IP …)"; `phase-03` requirement 7 (public 120 per 60 s, sign-in 20 per 60 s covering `/v1/connect/token`).
- Problem: FE-02 says the browser never calls the backend; the Workers BFF does, including every code exchange and every 15-minute token refresh. What address the API sees for a Worker subrequest is not established: Cloudflare documents a fixed shared address for cross-zone subrequests and a client address taken from a header the Worker can alter for same-zone ones. Either all users share one bucket (20 token calls per minute for the whole product), or the key is a value the BFF controls. The plan tests only direct curl traffic.
- Evidence: `docs/rules/frontend.md` FE-02; [Cloudflare HTTP headers reference](https://developers.cloudflare.com/fundamentals/reference/http-headers/) (CF-Connecting-IP in Worker subrequests).
- Fix: decide the keying now and record it in the ADR. Recommended: `/v1/connect/authorize` and the GitHub callback (browser navigations) by client IP; `/v1/connect/token`, `/revoke` and `/userinfo` by authenticated `client_id` with a much higher limit; REST routes by token subject when a valid bearer token is present, by IP otherwise. Key IPv6 clients by `/64`. Add a phase 10 note that the limits must be re-measured when the BFF goes live, and put the open point in the frontend hand-over note.

**F9. Rotation is not designed: "rotation is a redeploy" is false for five of the secrets, and the certificates expire with no path forward.**
- Where: `plan.md` risk row 3 ("Rotation is a redeploy"); `phase-05` requirement 3 (`--rotate`, validity 730 days); `phase-02` requirement 2 ("certificate rotation is still open"); `phase-03` requirements 3 and 4.
- Problem:
  - Postgres superuser and app passwords and the RabbitMQ user are applied only when the data volume is first initialised. Changing the vault value and redeploying leaves the old password in the database and breaks the connection string.
  - A new Data Protection certificate cannot decrypt the existing key ring unless the old one is still registered for decryption; a new encryption certificate invalidates every outstanding refresh token; a new signing certificate breaks ID token validation until the old key leaves the JWKS overlap.
  - OpenIddict refuses to start when no registered signing or encryption certificate is currently valid. In 730 days the API stops at the next restart or reboot.
  - ADR 0027 line 54 requires certificate rotation before production traffic; the plan defers it without amending that sentence.
- Evidence: `IdentityServiceExtensions.cs` `ApplyCredentials` (one certificate each, no previous-certificate support); `IdentityServices.cs` (`PersistKeysToDbContext`, single key ring); ADR 0027 section 6.
- Fix: phase 3 accepts a list for each certificate (current plus previous) and registers previous Data Protection certificates for decryption only. `provision-secrets.sh --rotate` for a database or broker password runs the matching `ALTER ROLE` / `rabbitmqctl change_password` first. The runbook gets a tested rotation section per secret class; phase 10 rehearses one password rotation and one certificate rollover on the rehearsal stack. Add certificate expiry to the weekly host-audit timer (fail 60 days before expiry). Amend ADR 0027 explicitly.

**F10. Deploy and rollback can run a migration without a backup, and rollback after a migration rests on a convention that no rule states.**
- Where: `phase-07` requirement 1.4 ("If the stack runs, call `backup.sh`"), 1.5, 1.8, requirement 2, risk row 2.
- Problem:
  - If the stack is stopped (kill switch drill, after a failed deploy, after `systemctl --user stop`), the backup is skipped and the migration still runs on a volume full of data. DATA-04 requires a backup before any schema change.
  - Automatic rollback restarts the old release on the new schema. "Migrations are additive by convention" appears in no rule (`data-and-messaging.md` DATA-03 does not say it) and nothing checks it.
  - On the first deploy there is no previous tag, so the automatic rollback itself fails with an unclear state.
  - Nothing stops the API during a restore decision, and rollback never restores the pre-deploy dump by itself, which is right, but the operator is not told how to decide.
- Fix: back up whenever the `pg-data` volume exists (start postgres alone if needed); refuse to migrate without a verified dump from this run. Record in `state/` whether the deploy applied migrations. Rollback then prints one of two explicit paths: "no migration applied: safe" or "migration applied: old release runs on the new schema only if the release notes say the migration is backward compatible; otherwise run `restore.sh <pre-deploy dump>`". Define first-deploy failure as "stop the stack, keep the volume, exit non-zero". Add the expand-then-contract expectation to the runbook and propose it as a DATA rule to the owner.

**F11. Phase 3 turns the workspace conformance gate red until the frontend re-syncs, and the plan treats that as later work.**
- Where: `phase-03` requirement 7 and hand-off; `phase-10` step 13; `phase-11` Validation (`bash scripts/check-conformance.sh`).
- Problem: the gate compares the frontend's `openapi/v1.json` byte for byte with backend `origin/develop`. Declaring `429` changes the document, so from the phase 3 merge every workspace and frontend finish check fails with "Frontend OpenAPI bytes differ", including phase 11's own validation and the Mac team's unrelated work.
- Evidence: `scripts/check-conformance.sh` lines 211 to 240; `frontend/openapi/SOURCE` has `source=backend`.
- Fix: make the frontend `api:sync` PR an explicit step right after the phase 3 merge (API-09 order), owned by Vchun-Lead, and a listed dependency of phases 9 and 11. Tell Vchun-Lead before phase 3 starts.

**F12. The CI job C2 cannot run the tests the plan puts in it.**
- Where: `phase-07` requirement 7; `phase-05` requirement 7; `phase-06` requirement 6 and Validation; `phase-07` Validation.
- Problem: `deploy/hp/tests/run.sh` calls `provision-secrets.sh --backend memory`, which needs the `ak` binary; GitHub runners do not have it, and installing it would be a new pinned tool with a licence row. The backup tests pull and run the pgvector image, which contradicts "no network". `systemd-analyze --user verify` fails on any unit whose `ExecStart` path does not exist (`%h/srv/ariadnev-feed/current/...`), which is the case in CI and on HP in phases 6 and 7 after clean-up.
- Fix: split the suite: `run.sh --static` (shellcheck, `compose config`, digest and port assertions, the fixture-repository tag tests) runs in CI; `run.sh --host` (ak, containers, units) runs on HP only and its output goes in the PR body. Verify units against a temporary root with stub executables. Say this in C2's description before the owner agrees to it.

**F13. The public kill switch is silently undone by the next deploy or rollback.**
- Where: `phase-05` requirement 4 ("`--profile public` if the tunnel token exists"); `phase-07` requirement 3 (`install-units.sh` enables the two stack units), requirement 4.
- Problem: after `systemctl --user disable --now ariadnev-feed-tunnel.service`, any `deploy-release.sh` or `rollback.sh` starts cloudflared again (the token still exists) and re-enables the unit. An automatic rollback does the same. The owner believes the API is offline and it is not.
- Fix: one state file, `state/public-enabled`, written only by two commands in the runbook (`tunnel-on`, `tunnel-off`). `compose-up.sh`, the tunnel unit and `install-units.sh` all read it. Add the case to the phase 10 drill: kill switch, then redeploy, public health still fails.

**F14. Making HP an Internet-facing host exposes the owner's whole synced vault, which the plan does not weigh.**
- Where: `plan.md` fact row 3; plan-writer report Q2 (considers only production values flowing out to other devices).
- Problem: sync runs both ways. HP already holds 428 synced items in a passwordless keyring, readable by any process of the user, and that user is in `docker`. A compromise that reaches the host user (container escape, a malicious feed exploiting a parser plus F6, a poisoned agent task) takes every secret of every project the owner has, not only this product's.
- Evidence: `ak secrets sync status --json`: `enabled: true`, `items: 428`.
- Fix: put it in the ADR's residual risks and the threat model's assets, with the owner's explicit choice (owner question 1). It strengthens the case for the dedicated service user in Q3.

### Minor

**F15. The API healthcheck URL is rejected by host filtering.** `phase-05` sets `AllowedHosts=feed-api.ariadnev.com;localhost` and probes `http://127.0.0.1:8081/...`; the Host `127.0.0.1` is not allowed, so the probe gets `400` and the service never becomes healthy. `HealthEndpoints`/`MapReadinessEndpoint` also require the Host port to be the management port. Fix: probe `http://localhost:8081/v1/health/ready` (phase 3 requirement 9 already assumes `localhost`).

**F16. Unit and first-deploy details.** `install-units.sh` enables but never starts, so `is-active` in phase 10 step 5 fails; add `start` after `compose-up.sh`. The stack unit hard-codes two `-f` files while `compose-up.sh` generates a third override for optional secrets; let the spike test `docker compose -p ariadnev-feed start` with no `-f` at all (project from labels), which removes the file and environment question from the boot path.

**F17. Phases 3 and 7 are too large for one worker.** Phase 3 has nine requirements and thirteen integration tests across both hosts in 1.5 days, including an API contract change. Split into proxy and hosting (1, 5, 6, 9), secrets and certificates (2, 3, 4, plus F9), rate limits and challenge headers (7, 8). Phase 7: move `sign-in-check.sh` and the host-audit timer to their own phase.

**F18. Owner steps that are not exact.** O-6 changes zone-wide settings ("Always Use HTTPS", minimum TLS) that affect every hostname on `ariadnev.com`; say so or scope it with a rule for the one hostname. O-14 may race the live BFF if `feed.ariadnev.com/auth/callback` already exists (it would see the code first); use a one-off check against a fresh code and say what a failure means. O-1 names no exact request. The table lists O-16 before O-15, and O-15 (needed before phase 4) is attached to phase 2 without a deadline.

**F19. Trust only cloudflared, not the whole `edge` subnet.** Give cloudflared a fixed address and set `Hosting:TrustedProxyNetworks` to that `/32`. With a `/24`, any process on the host (through the bridge gateway) can forge `X-Forwarded-For` and `X-Forwarded-Proto`.

**F20. Compose settings missing for a database host.** `stop_grace_period` for postgres (Docker's 10 s default then SIGKILL at every stop and shutdown), `shm_size` for postgres (64 MB default), `oom_score_adj` so the kernel does not pick postgres first when a worker's build exhausts memory, and `DOTNET_gcServer=0` for a 384 MiB ingestion container.

**F21. Disk growth has one unbounded item.** Every deploy builds two images; the BuildKit cache is never pruned. Add `docker builder prune --filter until=…` to step 1.9. Disk is not a near-term risk (201 GB free of 237 GB).

**F22. Laptop facts are missing.** HP is a notebook (battery `BAT0`, chassis type 10) on Wi-Fi only (`wlo1`). Today the lid switch is ignored, no idle daemon runs and Wi-Fi power save is off, so it will not sleep; but nothing in the plan checks or keeps that. Add the three checks to `preflight.sh` and the host-audit timer, and name Wi-Fi and the battery in the ADR's availability risks.

**F23. Memory headroom after go-live is thin and swap hides it.** Now: 4.1 GiB available with agents running and no stack; swap is zram plus a swapfile (14 GiB, swappiness 150). With the stack (1.6 GiB expected) a worker's Testcontainers run or the phase 9 style gate (AppHost, about 1.5 GiB more) pushes the machine into swap, and the public API's latency goes with it. The plan says "still fits" without a number. Fix: record measured `MemAvailable` in phase 10, set the HP rule "no AppHost or image build while a release gate or deploy runs", and raise preflight's 1.5 GiB if the phase 4 build peak says so.

**F24. Two residual risks from the baseline are not carried into the ADR.** The smoke's hosting note (a revoked access token works for up to 15 minutes) and the Cloudflare tunnel, route and cache rule being created by hand rather than through OpenTofu (ADR 0016; Stage 9 still says "approved IaC is applied").

**F25. Rollback depends on images that any `docker image prune -a` removes.** `rollback.sh` requires the previous images to exist; make it rebuild from the release worktree when they are missing.

**F26. Small scope additions nobody asked for.** `CREATE EXTENSION vector` at init (the smoke says nothing needs it), `Vary: Authorization` on challenges, and the 2FA check O-16. All are cheap and defensible; list them in the PR bodies so the owner sees them.

## Claims verified as correct

- All seven image pins: tag and index digest match MCR and Docker Hub today. .NET `10.0.15` / SDK `10.0.404` (released 2026-11-10) is the latest; shellcheck `v0.11.0` asset digest matches.
- `v0.2.0` cannot run behind a proxy: no forwarded headers, OpenIddict transport security is disabled only in Development, ingestion gRPC and health bind to loopback (`Program.cs`, `IdentityServiceExtensions.cs`, `IngestionHost.cs`).
- The Data Protection key ring is unencrypted today (`IdentityServices.cs`); the GitHub provider is removed when its credentials are absent; the web client secret is required outside Development.
- Production redirect URIs are already the defaults in `appsettings.json`; no CORS is needed.
- The sign-in cookie is `__Host-`, `Secure` always, `SameSite=Lax`; it works behind TLS termination because the browser only sees HTTPS.
- Readiness is served only on the management listener and answers 404 elsewhere; OpenAPI and Scalar are mapped only in Development.
- The SSRF guard blocks private, CGNAT (tailnet), link-local and reserved ranges at connect time and disables redirects and proxies (`AddressGuard.cs`, `IngestionServices.cs`).
- Migration history tables are `__ef_migrations` per schema, as phase 6 assumes.
- Cloudflare appends the connecting address to `X-Forwarded-For`, so "right-most, one hop" is the real client for direct traffic. Universal SSL covers one subdomain level. The dashboard path "Networking > Tunnels" and "Routes > Add route > Published application" is current.
- `ak` supports `--value=-`, `--expires-at`, `--kind`, `--environment`, `--force`, `--backend memory`, sets no value size limit, rebuilds the child environment, and refuses shells.
- Linger is on; `docker.service` is enabled; the user is in `docker`; LUKS root.
- Branch names, PR titles (all under 100 characters, no codes), squash and merge-commit rules, CORE-05 and GIT-04 handling in phase 9, EN+VI docs, and the two CORE-16 items are stated correctly. The roadmap already links plans, so the phase 2 status line follows precedent.
- Coverage: every bullet of the order and each of the seven smoke gaps maps to a phase. The three deviations (hostname, `v0.3.0` first, manual updates instead of unattended) are flagged as Q1, Q5 and Q4.

## Not verified

- Whether the Compose secret copy really fails under `read_only` on Compose 5.6.1, whether containers reach tailnet peers, and how Tailscale orders its rules against ufw. No containers and no sudo were allowed in this review. F1, F2, F6 and F7 name the spike or owner check that settles each.
- What address the API sees for a Worker subrequest (F8). It needs the deployed BFF.

## Questions only the owner can answer

1. **HP holds your whole synced vault (428 items) and becomes an Internet-facing host. Keep it that way?** Recommendation: accept for the private phase, record it in the ADR, and before public launch move hosting to a dedicated service user (Q3) whose account has no synced vault.
2. **Q2, production values syncing out to your other devices.** Recommendation: decide before O-2, not before phase 10. Accept sync for the web client secret (the Mac needs it for the BFF); keep the rest HP-only if the spike finds a way, otherwise accept and record.
3. **A firewall rule that stops the stack's containers from reaching the home LAN and the tailnet (F6), and closing the LocalSend port (F7).** Recommendation: yes to both; the lead writes the single command after the read-only status output.
4. **How to answer the 17 approval prompts (F3).** Recommendation: "Allow for a while" at each deploy. It keeps you in the loop for every release and avoids standing access; "Allow until revoked" is convenient but gives every agent session permanent use of the production values.
5. **Rate-limit keying once the BFF is live (F8).** Recommendation: the split in F8's fix.
6. **A guard rule that asks before any docker command that can remove the production project's containers or volumes (F5).** It is a policy bundle change (GIT-06). Recommendation: yes, as a separate workspace PR after phase 2.
7. **Certificate lifetime and rotation (F9).** Recommendation: 730 days with a tested rollover procedure and an expiry alarm, done in this plan, because ADR 0027 already requires it before production traffic.
8. **O-6 changes HTTPS settings for the whole `ariadnev.com` zone.** Recommendation: agree if nothing on the zone needs plain HTTP; otherwise scope it to the one hostname.
9. **Q1, Q3, Q4, Q5, Q8, Q9, Q10 of the plan-writer report.** I agree with its recommendations. Q9 (off-site backup copy) and Q10 (external uptime check) should be scheduled before public launch, not left open-ended.
