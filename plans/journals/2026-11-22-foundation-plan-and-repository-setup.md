---
title: Foundation plan and repository setup
date: 2026-11-22
summary: "Four private repos created, foundation scaffold and governance plan written, red-teamed and validated"
---

# Foundation plan and repository setup

## What happened

- Ran a long interview to fix product, design, backend, frontend and infrastructure decisions for AriadnevFeed; the contract is in `plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md`.
- Created four private GitHub repositories under `bavanchun` (workspace root, `backend/`, `frontend/`, `infra/`), each with `main` and `develop`.
- Three research agents verified current versions and licences on 2026-11-22; reports are in `plans/reports/researcher-261122-2159-*.md`.
- Wrote the plan `plans/261122-1512-foundation-scaffold-and-governance/`: 7 phases in three parallel waves, 106 tasks.
- A four-reviewer red-team produced 38 findings, merged to 16; 15 were applied and 1 rejected. A validation interview recorded 10 answers.

## Findings that changed the design

- GitHub Free enforces nothing on private repositories of a personal account. The owner upgraded to GitHub Pro.
- Redis 8 and Terraform are no longer open source; the plan uses Valkey and OpenTofu.
- MediatR, MassTransit, AutoMapper and FluentAssertions went commercial; dispatcher, outbox and consumer are hand-written.
- Aspire is at 17 with a new AppHost shape and needs the Aspire CLI.
- OpenIddict supports neither Dynamic Client Registration nor Client ID Metadata Documents, which matters for the later MCP stage.
- OpenAPI 3.2 is emitted only from .NET 11; the backend targets .NET 10 LTS and emits 3.1.

## Mistakes in the first draft of the plan

- Parallel workspace phases shared one working tree. Fixed with one git worktree per phase and a pinned policy commit.
- The conformance gate ran before the API contract sync and compared files byte for byte, so it could never pass.
- The `.policy/` checksum check compared the bundle with itself. Fixed by pinning the bundle hash inside the shared workflow.
- The licence check could not catch banned packages, because older versions are permissively licensed. Fixed with a deny list by package name.
- The plan silently dropped the k6 load-test layer the owner had asked for.

## Decision

- Shared GitHub identity for owner and agents, zero required approvals. Residual risk: a pull request can weaken its own CI; this is only detected at the conformance gate. To be recorded in ADR 0003.
- The first plan commits went straight to `develop` because rulesets and CI did not exist yet.

## Next steps

- Owner prerequisites before implementation: R2 bucket with a bucket-scoped token, a GitHub token for infrastructure as code, a state passphrase.
- Implement with `/ak-cook --parallel` on the plan once the owner chooses to start.
- AgentWiki publish skipped.

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
