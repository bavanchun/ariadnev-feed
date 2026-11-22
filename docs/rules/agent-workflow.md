# Agent workflow rules

Group AGENT. Applies to every AI agent that works in any repo of the workspace. Humans may follow it too.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| AGENT-01 | Use the matching `ak-*` skill for the kind of work (table below). Look up current documentation with `ak-docs-seeker` before pinning any library version, and use `ak-debug` before fixing a failure whose cause is not yet proven. | The skills carry the checked procedure; guessing repeats old mistakes. | Review. A tool cannot see which skill an agent chose. |
| AGENT-02 | Read the rules before you change anything: `AGENTS.md`, then `.policy/core.md`, then the topic files your task touches (the task brief names them). | A rule read after the work is a rework. | Review. |
| AGENT-03 | When blocked, stop and report: what you tried, what failed, what you need. Do not look for a workaround around a rule, a missing prerequisite or a failed check. | A workaround hides the problem from the one who can fix it (CORE-13). | Agent guard denies bypass flags; review for the rest. |
| AGENT-04 | Stay inside the task. Do not widen scope, refactor nearby code or add features nobody asked for. Report improvements as suggestions (CORE-11). | Scope creep collides with parallel work and with review. | File ownership in the plan; review. |
| AGENT-05 | A tool without Claude Code hooks follows the same rules. Its only mechanical limits are the git hooks, CI and the conformance gate. | The agent guard is a Claude Code feature; the rules are not. | Git hooks, shared policy job, conformance gate. |

## Skill map

| Work | Skill |
|---|---|
| Isolated worktree | `ak-worktree` |
| Writing or updating docs, `AGENTS.md`, `CLAUDE.md` | `ak-docs`, `ak-folder-context` |
| Library or tool versions, current API docs | `ak-docs-seeker` |
| Failure with unknown cause | `ak-debug` |
| Bug fix | `ak-fix` |
| Running tests | `ak-test`, `ak-web-testing` |
| Review before merge | `ak-code-review` |
| Commit, push, pull request | `ak-git`, `ak-github` |
| Secrets, hooks, security review | `ak-security`, `ak-vault` |
| Planning | `ak-plan`, `ak-brainstorm` |
| Backend API, services, data | `ak-backend-development`, `ak-databases` |
| Frontend UI | `ak-frontend-development`, `ak-frontend-design`, `ak-ui-styling` |
| Deploy and infrastructure | `ak-devops`, `ak-deploy` |

The `ak` skill set has no .NET skill. Backend work leans on the backend rules and the official documentation.

## Limit of the agent guard

`.policy/hooks/agent-guard.sh` is wired into `.claude/settings.json` and asks or denies on risky commands (merge into `main`, force push, hook bypass, edits to `.policy/`, edits to an existing workflow). It works only in Claude Code. A command written so that the guard's patterns do not see it, or a different tool, is not stopped by it; CI and the conformance gate still catch the result afterwards. This limit is a recorded residual risk.

The guard denies ad-hoc pushes to `main` and `develop`. Agents may verify server-side refusal only through the [script approved in ADR 0021](../adr/0021-allow-scripted-direct-push-refusal-probe.md).
