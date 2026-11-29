# Cost and limits snapshot

Figures come from the [2026-11-22 data source and services research](../../plans/reports/researcher-261122-2159-data-sources-and-services.md). Prices are the research snapshot, exclude tax and do not represent a provider commitment. Estimates are labelled below.

## GitHub GraphQL and snapshot storage

| Item | Evidence or estimate |
|---|---|
| Primary GraphQL limit | 5,000 points/hour for an authenticated user token, verified in the research. |
| Batch size and measured cost | Up to 100 IDs in one `nodes(ids:)` call. A live probe measured one point for a batch retrieving star and fork counts. |
| Daily sweep at 50,000 repositories | Estimated 500 calls and 500 points/day at the measured batch cost. |
| Hourly hot set | Estimated 20 points/hour for 2,000 repositories or 50 points/hour for 5,000. |
| Rows | Estimated 18.25 million/year for the 50,000-repository daily sweep. A 2,000-repository hourly hot set adds about 17.5 million rows/year. |
| Storage | The research estimates about 2–5 GB/year for 20–50 million snapshot rows and one composite index, before vectors and news tables. |

The hourly hot set drives storage growth. Account for retention and rollups when planning Stage 2.

## Managed PostgreSQL and VPS

| Item | Evidence or estimate |
|---|---|
| Free PostgreSQL storage | Verified at 500 MB for Supabase Free and 1 GB per project for Neon Free. Both fall below the estimated one-year snapshot volume. |
| Supabase Pro | Published starting price of USD 25/month, with 8 GB of disk included in the researched plan. |
| Neon Launch | Published rates were USD 0.106/CU-hour and USD 0.35/GB-month. The research estimated about USD 21/month at 0.25 CU continuously and 5 GB of storage. |
| VPS size | The research estimated 4 GB RAM as a practical minimum with container memory limits, and 8 GB as a more comfortable size. |
| VPS costs | Published examples for 4 GB were USD 24/month on DigitalOcean Basic and EUR 26.99/month on Hetzner CPX22 in Singapore. DigitalOcean availability for that plan in-region was unverified. The Hetzner order page showed unavailable at the time. |
| Production host (current) | VPS and managed PostgreSQL costs are deferred while the plan uses the owner's ASUS workstation to host the backend ([ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md)). |

Plan for roughly USD 20–25/month for the database once snapshot storage grows. Pick and price the VPS and database together in the same region at the production planning stage.

## Cloudflare Workers AI embeddings

| Item | Evidence or estimate |
|---|---|
| Free daily allocation | 10,000 neurons/day, resetting at 00:00 UTC. Requests on Workers Free fail once the allocation is spent. |
| Embedding request limit | Verified at 3,000 requests/minute. |
| Paid rate | USD 0.011 per 1,000 neurons. Workers Paid started at USD 5/month in the research. |
| `bge-m3` throughput | At 1,075 neurons per million tokens, the free allocation covers an estimated 46,500–93,000 short texts/day at 200–100 tokens per text. This is a token-budget estimate. |

Stage 6 needs a Vietnamese relevance evaluation and a plan for re-embedding when a model changes. The throughput estimate does not establish model quality.
