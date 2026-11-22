# AriadnevFeed workspace

AriadnevFeed is a public, bilingual (Vietnamese/English) developer feed at `feed.ariadnev.com`. The product lives in four git repos. This repo is the workspace: it holds the rulebook, the shared policy bundle, the plans and the cross-repo tooling. AI agents write the code; the project owner reviews it.

## Repo map

| Path | What it is |
|---|---|
| `AGENTS.md`, `CLAUDE.md` | Agent instructions (this file; `CLAUDE.md` imports it) |
| `docs/rules/` | The rulebook, English source. Start at `00-core.md` |
| `docs/vi/` | Vietnamese translations of everything under `docs/` and of the root `README.md` and `AGENTS.md` (`docs/vi/_root/`) |
| `docs/adr/`, `docs/roadmap/`, `docs/architecture/` | Decisions, phases, system description |
| `policy/` | Source of the shared policy bundle; `policy/sync.sh` builds `.policy/` |
| `.policy/` | The generated bundle. Never edit by hand |
| `.github/workflows/policy.yml` | Reusable policy workflow every repo calls |
| `plans/` | Plans and reports (stateful records, not evergreen docs) |
| `backend/`, `frontend/`, `infra/` | Sibling repos cloned here, each its own git repo, ignored by this one |

## Read before you change anything

1. This file.
2. `.policy/core.md` (the sixteen core rules below, in full).
3. The topic files your task touches in `docs/rules/` (the task brief names them).
4. `docs/rules/enforcement-matrix.md` to see which mechanism checks which rule.

## Core rules

Full text, reasons and mechanisms are in `docs/rules/00-core.md`.

- CORE-01 Two-tier licences: permissive for linked libraries, any OSI licence for standalone tools, never commercial, BSL, SSPL or non-commercial. Denied package names are banned at every version.
- CORE-02 GitFlow branch names; kebab-case after the prefix; PRs into `main` come only from `release/*` or `hotfix/*`.
- CORE-03 Conventional Commits and PR titles, in English, no mention of AI tools.
- CORE-04 No direct push to `main` or `develop`. Squash into `develop`; merge commit into `main`; merge `main` back with a merge commit.
- CORE-05 Merge into `main` only after the owner agrees in the session; paste the agreement in the PR.
- CORE-06 No secrets, dotenv files, private keys or personal data. Docs name variables, never values.
- CORE-07 Code, comments, commits in English. Docs are English source plus Vietnamese translation; English prevails.
- CORE-08 No plan IDs, phase numbers or rule codes in code file names, test names, comments, migration names or commits.
- CORE-09 Exact version pins, including tools and package managers. Read current docs before adding or bumping a dependency. Read and checksum any downloaded script before running it.
- CORE-10 No TODOs, placeholders, fake data or mocks just to pass a check.
- CORE-11 Change only files in your task scope. Cross-repo contract changes follow `docs/rules/api-contract.md`.
- CORE-12 Done = local checks green, CI green, affected docs updated in both languages.
- CORE-13 Never disable, skip or loosen a check. An exception needs an owner-approved ADR.
- CORE-14 Pin every GitHub Action to a full commit SHA.
- CORE-15 `.policy/` comes only from `policy/sync.sh`; never edit it by hand.
- CORE-16 Keep CI inside the CI contract: a `policy` job calling the shared workflow at a pinned SHA, and a `required` job gathering all others. Changing an existing workflow or a ruleset needs the owner's agreement.

## Topic rules

| File | Group | Covers |
|---|---|---|
| `git-workflow.md` | GIT | Branch lifecycle, versions, changelog, CI contract, policy bundle process |
| `backend-architecture.md` | BE | Layers, hosts, modules, dispatcher and outbox |
| `api-contract.md` | API | `/v1`, HAL-FORMS, errors, pagination, OpenAPI, change process |
| `data-and-messaging.md` | DATA | Schemas, UUID v7, migrations, outbox, inbox, proto |
| `frontend.md` | FE | TanStack Start, BFF, generated client, tokens, motion |
| `testing.md` | TEST | Six test layers and where they run |
| `security.md` | SEC | Secrets, user keys, SSRF, cookies, consent, IaC tokens |
| `observability.md` | OBS | OTLP, logging, health checks, span names |
| `dependencies-and-licences.md` | DEP | Licence lists, pinning, tooling versions |
| `documentation.md` | DOC | Docs layout, translation header, ADR triggers |
| `agent-workflow.md` | AGENT | Skills, reporting, scope, guard limits |

## Before you finish

Run what applies to your change, and fix failures; never weaken a check.

```bash
bash .policy/check-docs-parity.sh .          # translations present and current
lefthook run pre-commit                      # secret scan on staged files
shellcheck policy/*.sh policy/hooks/*.sh policy/hooks/pre-push/*.sh scripts/*.sh   # shell sources
bash scripts/doctor.sh                       # tools and checkouts the workspace needs
bash scripts/check-conformance.sh            # rule-by-rule conformance of all four repos
bash scripts/check-docs.sh                   # document links and length
```

After a change to a policy hook or to `scripts/check-conformance.sh`, also run `bash scripts/test-policy-hooks.sh` and `bash scripts/test-conformance-rulesets.sh`.

After a change under `policy/` or `docs/rules/00-core.md`: commit, run `bash policy/sync.sh .`, then update `POLICY_BUNDLE_SHA256` in `.github/workflows/policy.yml` (see GIT-06).

## Skills

| Work | Skill |
|---|---|
| Worktree for parallel work | `ak-worktree` |
| Docs, `AGENTS.md`, `CLAUDE.md` | `ak-docs`, `ak-folder-context` |
| Current library or tool versions | `ak-docs-seeker` (always before pinning) |
| Failure with unknown cause | `ak-debug` (always before fixing) |
| Review before merge | `ak-code-review` |
| Commit, push, PR | `ak-git`, `ak-github` |
| Secrets, hooks, security | `ak-security`, `ak-vault` |

Fuller map: `docs/rules/agent-workflow.md`.

## When blocked

Stop and report what you tried, what failed and what you need. Do not work around a rule, a missing prerequisite or a failed check (AGENT-03). Report improvements outside your task as suggestions; do not make them (AGENT-04).

## Tool limits

The Claude Code guard in `.claude/settings.json` asks or denies on risky commands, but only in Claude Code. Other tools are bound by the git hooks, CI and the conformance gate. Install hooks once with `lefthook install`.
