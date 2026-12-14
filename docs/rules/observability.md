# Observability rules

Group OBS. Applies to the `backend` repo.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| OBS-01 | Export traces, metrics and logs over OTLP. | One protocol feeds the whole Grafana stack and can change backends later. | `ServiceDefaults` project (`AddSource("AriadnevFeed.*")`, `AddMeter("AriadnevFeed.*")`); AppHost run. |
| OBS-02 | Log through `ILogger`. Never write personal data or secrets into a log line. | Logs travel to places with weaker access control than the database (SEC-02). | Review; `GitHubSignInFlowTests` asserts sign-in logs contain no secrets or profile data; analyzer rules for logging when chosen. |
| OBS-03 | Every service exposes a cheap public liveness endpoint (`/v1/health`, `/v1/alive`) with no dependency I/O, and puts dependency readiness checks (`/v1/health/ready`, cached briefly, returning status strings only) on an internal management or health listener only. | Orchestrators and the AppHost need a readiness signal without letting unauthenticated public traffic fan out into PostgreSQL, Valkey, or RabbitMQ or leak internal failure details. | `ApiHealthTests` in `AriadnevFeed.Api.IntegrationTests` and `HealthTests` in `AriadnevFeed.Ingestion.IntegrationTests`. |
| OBS-04 | Name spans by the OpenTelemetry semantic conventions. | Dashboards and queries rely on the standard names. | Review; `InboxDeliveryTests` and `FeedReadModelIntegrationTests` verify W3C trace propagation across `poll feed source`, `send platform.events`, and `process platform.events`. |

## Activity sources and meters

`AriadnevFeed.ServiceDefaults` subscribes to `AriadnevFeed.*` for both traces and metrics alongside ASP.NET Core, HTTP client, runtime, and Npgsql instrumentation (excluding duplicate `RabbitMQ.Client.*` spans):

- **`AriadnevFeed.Platform.Messaging`** (ActivitySource + Meter): spans `send platform.events` and `process platform.events`; metrics `ariadnevfeed.outbox.oldest_unpublished_age`, `ariadnevfeed.outbox.parked`, `ariadnevfeed.outbox.publish_failures`, `ariadnevfeed.inbox.retries`, and `ariadnevfeed.inbox.dead_lettered`.
- **`AriadnevFeed.Ingestion`** (ActivitySource + Meter): span `poll feed source`; metrics `ariadnevfeed.ingestion.fetches` (tagged by `outcome`: `updated`, `not_modified`, `failed`), `ariadnevfeed.ingestion.entries_discovered`, and `ariadnevfeed.ingestion.entries_skipped`.
- **`AriadnevFeed.Feed`** (Meter): metrics `ariadnevfeed.feed.items_created`, `ariadnevfeed.feed.items_revised`, and `ariadnevfeed.feed.revisions_ignored`.
- **`AriadnevFeed.Repositories`** (ActivitySource + Meter): GitHub client metrics `ariadnevfeed.repositories.github.requests` (tagged by `api`: `graphql`, `search`, and by `outcome`: `ok`, `rate_limited`, `failed`), `ariadnevfeed.repositories.github.points_remaining`, and `ariadnevfeed.repositories.github.token_expires_in_days` (only when GitHub sends the token expiry header). A single request gets the standard HTTP client span and no custom one (OBS-04). The collection jobs add the internal spans `discover repositories`, `import gh archive`, `collect star snapshots` and `maintain repositories` (tags `ariadnevfeed.job.run_key` and `ariadnevfeed.job.outcome`), and the metrics `ariadnevfeed.repositories.candidates` (tagged by `source`: `search`, `archive`, by `outcome`: `admitted`, `resumed`, `displaced`, `skipped`, and by `reason` when skipped), `ariadnevfeed.repositories.tracked` (gauge by `state`), `ariadnevfeed.repositories.snapshots_written`, `ariadnevfeed.repositories.sweep_coverage` (gauge, 0 to 1), `ariadnevfeed.repositories.sweep_duration` (seconds) and `ariadnevfeed.repositories.partition_failures`.
- **`Identity`** uses standard ASP.NET Core, HTTP client, and Npgsql telemetry plus structured `ILogger` categories under `AriadnevFeed.Api.Identity.*` (no custom activity source or meter yet).

OBS-02 and OBS-04 remain largely review-enforced: whether arbitrary log lines hold personal data, or whether every new span name follows semantic conventions, depends on meaning that no analyzer in the current stack checks.
