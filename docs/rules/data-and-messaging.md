# Data and messaging rules

Group DATA. Applies to the `backend` repo.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| DATA-01 | Use one PostgreSQL database. Each module owns one schema, and only the owning module writes to it. | Shared layers need one database; schema ownership keeps modules separable. | Architecture test project; review of migrations. |
| DATA-02 | Primary keys are UUID v7, generated in the application. | Time-ordered keys index well and need no database round trip. | Key convention in the `DbContext`; review. |
| DATA-03 | Change the schema with EF Core migrations. Partitioned tables are written as SQL inside the migration. | The model stays the source of truth; partitioning is something EF cannot express. | Migration check in the `build` CI job; review. |
| DATA-04 | Back up the database before any schema or data change. | A bad migration is recoverable only if a backup exists. | Review; runbook step in the release checklist. |
| DATA-05 | Publish events through the outbox, written in the same transaction as the state change. Consumers are idempotent through the inbox table. | Delivery is at least once; the inbox makes processing exactly once in effect. | Integration tests for outbox and inbox. |
| DATA-06 | Give every `.proto` package a version (for example `ingestion.v1`) and never reuse a field number. | Old and new services must keep reading each other's messages. | Review; proto breaking-change check when added to CI. |

Review-only parts, and why: DATA-04 cannot be seen by a tool because a backup is an act on a database, not a file in the repo; DATA-06 has a proper tool (a proto breaking-change linter) that is not yet chosen.
