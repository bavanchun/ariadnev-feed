# Security rules

Group SEC. Applies to every repo unless a row says otherwise.

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| SEC-01 | Scan for secrets with gitleaks in the pre-commit hook (staged files) and in the shared policy job (full history). | A secret caught before the push never reaches the remote (CORE-06). | `.policy/gitleaks.toml`; pre-commit hook; policy job. |
| SEC-02 | A user's AI provider key is stored encrypted, never written to logs and never returned by any API. | The key spends the user's money; a leak is theirs to pay for. | Review; integration test asserts the key is absent from responses and logs once the feature exists. |
| SEC-03 | A URL typed by a user is untrusted. Block internal and loopback addresses (SSRF), and limit connect time, total time and response size. | A custom AI endpoint lets a user aim the server at our private network. | Review; integration test with blocked addresses once the feature exists. |
| SEC-04 | The session cookie is `HttpOnly`, `Secure`, `SameSite=Lax` and uses the `__Host-` prefix. | Closes the usual theft and cross-site request paths (FE-03). | e2e test on cookie attributes once login exists. |
| SEC-05 | Collect behavioural data only while a consent record exists for the current terms version; withdrawing consent stops collection and deletes the data. | Personal data law and the user's expectation. | Review; integration test once the feature exists. |
| SEC-06 | Tokens used for infrastructure as code have the narrowest scope and an expiry. They are passed by environment variable name and never printed. | An IaC token can change production; limit what a leak can do. | Review of the infra stack; secret scan (SEC-01). |

SEC-02 to SEC-06 describe features that do not exist in the foundation stage, so no test can run yet. Each is review-only until its feature lands, and the feature's pull request must add the test named in its row.
