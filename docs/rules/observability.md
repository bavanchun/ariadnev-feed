# Observability rules

Group OBS. Applies to the `backend` repo.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| OBS-01 | Export traces, metrics and logs over OTLP. | One protocol feeds the whole Grafana stack and can change backends later. | `ServiceDefaults` project; AppHost run. |
| OBS-02 | Log through `ILogger`. Never write personal data or secrets into a log line. | Logs travel to places with weaker access control than the database (SEC-02). | Review; analyzer rules for logging when chosen. |
| OBS-03 | Every service exposes a health check. | Orchestrators and the AppHost need a signal to wait on and restart by. | Integration tests assert the health endpoint. |
| OBS-04 | Name spans by the OpenTelemetry semantic conventions. | Dashboards and queries rely on the standard names. | Review. |

OBS-02 and OBS-04 are review-only: whether a log line holds personal data, or whether a span name follows a convention, depends on meaning that no analyzer in the current stack checks.
