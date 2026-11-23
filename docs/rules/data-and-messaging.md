# Data and messaging rules

Group DATA. Applies to the `backend` repo.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| DATA-01 | Use one PostgreSQL database. Each module owns one schema, and only the owning module writes to it. Multiple module `DbContext`s share one scoped connection and enlist in one transaction (`UnitOfWork`) so cross-schema writes commit or roll back atomically. | Shared layers need one database; schema ownership keeps modules separable while preserving atomic state and outbox/inbox commits. | `SchemaOwnershipTests` and `FeedModuleTests` in `AriadnevFeed.ArchitectureTests`; `SharedTransactionTests` in `AriadnevFeed.Ingestion.IntegrationTests`; review of migrations and raw SQL. |
| DATA-02 | Primary keys are UUID v7, generated in the application. | Time-ordered keys index well and need no database round trip. | Key convention in the `DbContext`; review. |
| DATA-03 | Change the schema with EF Core migrations. Partitioned tables are written as SQL inside the migration. | The model stays the source of truth; partitioning is something EF cannot express. | `tools/check-migrations.sh` in the `build` CI job; review. |
| DATA-04 | Back up the database before any schema or data change. | A bad migration is recoverable only if a backup exists. | Review; runbook step in the release checklist. |
| DATA-05 | Publish events through the outbox, written in the same transaction as the state change, with bounded retries and parking of unpublishable rows (after 10 attempts) so later rows keep flowing. Consumers are idempotent through the inbox table, dead-letter poison messages immediately on first delivery, and bound transient retries through `platform.events.retry` before dead-lettering to `platform.events.dead` (after 5 deliveries). | Delivery is at least once; bounded retries, dead-lettering, and outbox parking stop one bad message from wedging the pipeline, while the inbox makes processing exactly once in effect. | `MessagingTests`, `InboxDeliveryTests`, `OutboxDeliveryTests`, `SharedTransactionTests`, and `FeedReadModelIntegrationTests` in `AriadnevFeed.Ingestion.IntegrationTests`. |
| DATA-06 | Give every `.proto` package a version (for example `ingestion.v1`) and never reuse a field number. | Old and new services must keep reading each other's messages. | Review; proto breaking-change check when added to CI. |

Review-only parts, and why: DATA-04 cannot be seen by a tool because a backup is an act on a database, not a file in the repo; DATA-06 has a proper tool (a proto breaking-change linter) that is not yet chosen.
