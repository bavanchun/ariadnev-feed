# API contract rules

Group API. Applies to the `backend` repo (producer) and the `frontend` repo (consumer).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| API-01 | Every route path starts with `/v1`. A breaking change ships as `/v2`; `/v1` keeps working until the roadmap retires it. | Clients pin a version and are not broken by a deploy. | Contract test; OpenAPI diff. |
| API-02 | Respond with `application/prs.hal-forms+json` or `application/hal+json` and honour content negotiation between them, except the `liveUpdates` relation, which answers `text/event-stream` as [ADR 0038](../adr/0038-deliver-ranking-changes-over-server-sent-events.md) describes. | Agents and generated clients discover actions from the media type. | Contract test; integration test. |
| API-03 | Resources carry `_links`; related resources go in `_embedded`; available actions with their input fields go in `_templates`. Every resource has a `self` link. | Hypermedia level 3 lets a client follow links instead of hard-coding paths. | Contract test on the root resource; review for new resources. |
| API-04 | Errors use Problem Details as defined in RFC 9457 (`application/problem+json`). | One error shape for every client. | Integration test; review. |
| API-05 | Collections paginate with an opaque cursor, never with offsets. | Offsets drift and get slow on large tables. | Integration tests (`FeedApiTests`, `FeedReadModelIntegrationTests`); review of new collection endpoints. |
| API-06 | Cacheable resources send an `ETag` and honour `If-None-Match`. | Cheap revalidation at the edge and in the browser. | Integration tests (`HypermediaTests`, `FeedApiTests`); review. |
| API-07 | Rate-limited routes send the IETF rate-limit header fields, and `Retry-After` on a 429 response. | Clients can back off without guessing. | Integration test; review. |
| API-08 | The OpenAPI 3.1 document is generated at build time and committed at `api/openapi/v1.json` in `backend`. Nobody writes it by hand. | The document is the contract; generating it keeps it equal to the code. | `contract` CI job in `backend` (regenerate and diff). |
| API-09 | Change the contract in this order: backend first; `oasdiff breaking` checks the new document against the target branch; then `frontend` runs `api:sync` and regenerates its client. The frontend client is generated, never written by hand. | One direction of change stops the two repos from drifting. | `contract` CI jobs in both repos; `check-conformance.sh` compares the two copies. |

A problem type specific to this API is an absolute URI of the form `https://feed.ariadnev.com/problems/<slug>`, for example `https://feed.ariadnev.com/problems/ranking-not-published`. Clients branch on `type`, never on `title` or `detail`, so a published type is never renamed within `/v1`.

The `.policy/contracts/openapi-seed-v1.json` file is the starting contract: it describes only `GET /v1`. `frontend` begins from it, and the first `api:sync` against a real backend replaces it.

OpenID Connect protocol endpoints under `/v1/connect` and `/v1/.well-known` are described by the OpenID Connect discovery document (`/v1/.well-known/openid-configuration`), not by OpenAPI.
