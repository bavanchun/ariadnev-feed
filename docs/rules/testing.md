# Testing rules

Group TEST. Applies to `backend` and `frontend`.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| TEST-01 | Run six layers of tests, each where its table row says. | Each layer catches a different class of defect at a different cost. | CI jobs named in the table; conformance gate. |
| TEST-02 | Never weaken a test to make it pass: do not delete an assertion, widen a tolerance, skip a case or mark it ignored. Fix the code or record an ADR (CORE-13). | A weakened test hides the defect it was written to catch. | Review; CI runs the full suite. |
| TEST-03 | Integration tests use real services (Postgres, Valkey, RabbitMQ) in containers through Testcontainers. They do not mock the database or the broker. | Mocks pass while the real service fails. | Integration test projects; review. |
| TEST-04 | Run the k6 load script at every release gate from `v0.1.0` on. | Performance regressions are found before users find them. | Release checklist; `load/smoke.js` thresholds fail the run. |

| Layer | Where it runs | When |
|---|---|---|
| Unit | `backend`, `Domain.Tests` and `Application.Tests` | every pull request |
| Integration (Testcontainers) | `backend`, `Api.IntegrationTests` and `Ingestion.IntegrationTests` | every pull request |
| Architecture | `backend`, `ArchitectureTests` | every pull request |
| Contract | `backend`, `Api.ContractTests`; `frontend`, `contract` job | every pull request |
| End to end (Playwright) | `frontend`, `e2e` job | every pull request |
| Load (k6) | `backend`, `load/` | each release gate from `v0.1.0` |

TEST-02 is review-only because "weaker" is a judgement about meaning, not about a diff line count. The `required` check at least guarantees the whole suite runs on every change.
