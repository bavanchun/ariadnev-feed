---
phase: 2
title: "Phase 2: Hosting decision records"
status: completed
priority: P1
effort: 0.75d
dependencies: [1]
repo: workspace
branch: docs/host-backend-on-hp
pr_title: "docs(adr): host the backend on the owner's machine behind a Cloudflare Tunnel"
---

# Phase 2: Hosting decision records

## Overview

Record the owner's decision and its consequences as an ADR, and amend the documents it changes: ADR 0008 (managed PostgreSQL), ADR 0013 (production containers), ADR 0027 (key ring and certificate rotation), Stage 9 of the roadmap, the architecture overview and the DEP-04 table. Everything is in English with Vietnamese translations (CORE-07, DOC-02). The PR also commits this plan and the reports written so far.

## Context

- Read: `AGENTS.md`, `docs/rules/{documentation,dependencies-and-licences,security,git-workflow,data-and-messaging}.md`, ADRs `0001`, `0008`, `0012`, `0013`, `0016`, `0027`, `docs/roadmap/{roadmap,cost-and-limits}.md`, `docs/architecture/overview.md`, this plan, `reports/runtime-spike.md` and `reports/red-team-review.md`.
- Entry conditions: the owner has answered **Q1** (hostname) and **Q11** (synced vault on an Internet-facing host), because the ADR states both.
- ADR number: `0032` (`0031` is taken on `origin/develop` by `0031-name-the-git-agent-as-the-only-main-merger.md`; PM confirmed `0032` on 2026-11-24 11:56 rather than backfilling `0029`).
- Approval: the owner's decision of 2026-11-24 10:22 (`"Host công khai luôn"`), owner answers of 2026-11-24 11:39 (`Q1–Q18` recommendations accepted and `C1`/`C2` agreed), and PM decisions under the owner's 11:55 delegation (`Q2` and `Q6`). The lead approves the text under them. The PR body quotes the owner order line, the answers to Q1–Q18 and O-15 (C1 and C2), and the Q2/Q6 delegation record.

## Skills

`ak-docs`, `ak-docs-seeker` (only to re-check a cited fact), `ak-code-review`.

## Requirements

1. **New ADR** `docs/adr/0032-host-the-backend-on-the-owners-machine.md`, with sections Status, Context, Decision, Consequences, Residual risks, Rejected alternatives and Sources.
   - **Runtime:** the owner's HP notebook runs standard containers under Docker Compose and systemd user units. No AppHost, no Kubernetes. Images are built from release tags. One shared compose file has per-project overrides. Production uses project `ariadnev-feed`; tests and rehearsals use other project names, and the safety rules from `plan.md` apply.
   - **Exposure:** only through a remotely managed Cloudflare Tunnel to `api:8080`. No inbound port on the home network. The hostname is the Q1 answer (recommended `feed-api.ariadnev.com`) and the issuer is `https://<host>/v1/`. The trusted proxy is cloudflared's fixed address `/32`. All stack networks have fixed subnets in `172.30.224.0/19`, because of the host's DNS firewall rules.
   - **Database:** self-hosted PostgreSQL 18 from the pgvector image on a named volume, with a non-superuser application role. Nightly and pre-migration verified dumps, retention, a weekly restore test. Managed PostgreSQL stays the option for a VPS move.
   - **Secrets:** values live in the ak vault. Production values are created only from a reviewed release tag, after the owner answered the sync and docker-group questions. They are read only by attended deploys (`ak secrets run` with a fixed project and purpose), into Compose secrets (files under `/run/secrets`). Boot and crash recovery reuse existing containers and never read the vault. Record the spike evidence, including whether `read_only` had to be relaxed on secret-taking services.
   - **Certificates:** signing, encryption and Data Protection certificates are kept in the vault. Each accepts a current and a previous entry, and previous Data Protection certificates only decrypt. Validity 730 days, an alarm 60 days before expiry, and a rehearsed rollover procedure in the runbook.
   - **Rate limits:** the keying decided in Q14 (recommended: browser navigations by client IP; token, revoke and userinfo by authenticated `client_id`, with IP limits for unauthenticated attempts; REST by token subject or IP; IPv6 keyed by `/64`), to be re-measured when the BFF is live.
   - **Telemetry:** otel-lgtm internal, Grafana on loopback, memory limit 1 GiB, retention 7 days for logs and metrics and 3 days for traces. Docker logs use the `local` driver with size caps.
   - **Releases:** tags only. `v0.3.0` first (Q5).
   - **Later VPS:** the same compose stack and images. A move means restoring a dump and running the connector on the new host. Stage 9's IaC, load scenarios and legal review still gate public launch.
   - **Residual risks:** each is either accepted by the owner's decision or cites its owner question.
     - Availability: LUKS passphrase at every reboot; power, ISP, Wi-Fi only (no wired link) and battery (F22).
     - One disk without an off-site copy (Q9).
     - `docker` group membership is root-equivalent, and agents run as the same user (Q3).
     - Secret values in Docker's root-only container storage.
     - Vault sync copies production values to the owner's other devices (Q2).
     - HP holds the owner's whole synced vault (428 items) in a passwordless keyring, readable by any process of the user, on an Internet-facing host (F14; the owner's Q11 answer quoted).
     - Container egress to the LAN and tailnet is blocked by the O-8b rules. If the owner declined them, the ADR says plainly that a container compromise exposes the home network (F6).
     - The LocalSend port is open on the LAN unless closed (Q12).
     - Arch has no unattended upgrades (Q4).
     - otel-lgtm is a development-grade bundle.
     - A revoked access token stays valid for up to 15 minutes (from the smoke; ADR 0027).
     - The tunnel, route, DNS record and cache and redirect rules are created by hand, not through OpenTofu (ADR 0016; Stage 9 still requires approved IaC) (F24).
     - Rate limits are measured without the BFF (F8).
   - **Rejected alternatives:**
     - A VPS now: the owner chose HP.
     - Router port forwarding: it exposes the home IP and needs a TLS origin.
     - Tailscale Funnel: the owner chose Cloudflare.
     - k3s or Kubernetes: too heavy.
     - Aspire publish: ruled out by ADR 0013.
     - Rootless Podman or a dedicated service user: better isolation, but needs sudo setup. Revisit (Q3).
2. **Amend accepted ADRs with one dated line each under Status:**
   - `0008`: production runs self-hosted PostgreSQL 18 on the owner's machine (ADR 0032); managed PostgreSQL remains the option for a VPS move.
   - `0013`: the production container runtime is Docker Compose on the owner's machine (ADR 0032).
   - `0027`: amend explicitly. The key ring is now encrypted with a certificate held in the vault. Certificate rotation is designed (current and previous entries, decrypt-only previous Data Protection certificates, expiry alarm, rehearsed rollover), which closes the "certificate rotation before production traffic" requirement of section 6; key protection by a KMS remains open. Cloudflare fronts the API with a cache-bypass rule, and bearer `401` responses send `Cache-Control: no-store`.
3. **Roadmap.**
   - Stage 9 row: "A VPS and managed PostgreSQL are operational" becomes "The backend runs in production on the owner's machine behind a Cloudflare Tunnel (ADR 0032), with verified backups and monitoring". Keep IaC, load scenarios and legal review.
   - Current status: "Backend hosting on HP: in progress (plan `261124-1030-host-backend-on-hp-behind-cloudflare-tunnel`)".
   - `cost-and-limits.md`: one row saying the VPS cost is deferred while HP hosts the backend.
4. **Architecture overview:** a "Production runtime" section with a mermaid flowchart (with `accTitle` and `accDescr`) showing the Cloudflare edge, the tunnel, cloudflared, the four networks with their subnets, the services, volumes, the firewall boundary and the backup timer. The system context says "Grafana stack (local, or internal on the production host)".
5. **DEP-04 table:** the seven images from `plan.md` (tag, digest, licence, use), the shellcheck 0.11.0 row (GPL-3.0-only, deploy script lint in backend CI, the `tar.xz` sha256), and the line "Container images are pinned by digest in `backend/Dockerfile` and `backend/deploy/hp/compose.yaml`; updated by hand (DEP-05)".
6. Vietnamese translations under `docs/vi/` with refreshed `source_sha256`.
7. Commit this plan directory: plan, phases, `reports/{runtime-spike,security-review,red-team-review,plan-writer-report}.md`.

## Files owned (workspace)

- `docs/adr/0032-host-the-backend-on-the-owners-machine.md`
- `docs/adr/{0008,0013,0027}-*.md` (the Status line only)
- `docs/roadmap/{roadmap,cost-and-limits}.md`
- `docs/architecture/overview.md`
- `docs/rules/dependencies-and-licences.md` (the DEP-04 table and its line)
- the matching `docs/vi/` files
- `plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/**`

## Implementation steps

1. Worktree from workspace `develop` (`ak-worktree`), branch `docs/host-backend-on-hp`.
2. Confirm the ADR number and that Q1 and Q11 are answered.
3. Write the ADR. Every factual claim links to its source (spike report, red-team review, Cloudflare docs, the smoke milestone).
4. Apply the amendments, roadmap, overview and DEP-04 edits. Translate and refresh hashes.
5. Validation, `ak-code-review`, hand-off with the PR body draft.

## Roles and hand-off

The worker leaves changes uncommitted. HP-BE-Git opens the PR into workspace `develop` and squash-merges after CI. End with the status block, validation output, changed files and the PR body draft.

## Validation

```bash
bash .policy/check-docs-parity.sh .
bash scripts/check-docs.sh
lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| ADR number collides with a Mac plan | Step 2 |
| Parallel Mac PRs edit the roadmap or overview | HP-BE-Git rebases, re-applies the edit and refreshes every affected `source_sha256` |

## Rollback

Revert the squash commit. Docs only.
