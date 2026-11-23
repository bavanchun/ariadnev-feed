# Documentation rules

Group DOC. Builds on CORE-07 (languages) and CORE-12 (docs are part of done).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| DOC-01 | Documentation lives under `docs/` and is organised as: `docs/rules/` (rules), `docs/adr/` (decisions), `docs/roadmap/` (phases), `docs/architecture/` (system description), `docs/vi/` (Vietnamese translations). Plans and their reports live under `plans/`, outside the evergreen docs. | One place per kind of document, so nobody guesses. | Review; conformance gate checks required files. |
| DOC-02 | Every English file `docs/<path>` has a Vietnamese translation at `docs/vi/<path>`. The root files `README.md` and `AGENTS.md` are translated to `docs/vi/_root/README.md` and `docs/vi/_root/AGENTS.md`. `CLAUDE.md` and `.policy/` are not translated. Each translation starts with a front-matter block holding `source` (the English path) and `source_sha256` (the SHA-256 of that English file). | English is the source; the hash shows exactly when a translation is stale. | `check-docs-parity.sh` in the shared policy job and the `docs` CI job. |
| DOC-03 | Write an ADR when a decision changes an architecture boundary, picks or drops a technology, accepts a licence exception (CORE-13) or accepts a residual risk. | Later readers need the reason, not only the outcome. | Review. Whether a change is architectural is a judgement. |
| DOC-04 | Keep each documentation file under 800 lines; split by topic when it grows. | Long files stop being read and stop fitting into an agent's context. | `docs` CI job in the workspace repo. |

## Translation header

```text
---
source: docs/rules/00-core.md
source_sha256: <sha256 of the English file>
---
```

When an English file changes, update its translation, then refresh `source_sha256` with `shasum -a 256 <file>`. The parity check reports a stale hash, a missing translation, and a translation whose English source no longer exists.

## Docs impact

Update docs only when the change touches user-visible behaviour, setup, commands, configuration, architecture, security, public contracts or a decision a maintainer will need later. Internal edits do not need docs churn.
