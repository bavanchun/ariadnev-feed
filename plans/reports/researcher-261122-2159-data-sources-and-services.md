# Data sources and managed services: feasibility, limits and terms

Date: 2026-11-22 (Asia/Saigon). Scope: research only, no code. Decided architecture is not re-litigated.

Marking: **VERIFIED** means a live official source (or a live probe) was opened today. **UNVERIFIED** means memory or secondary sources only. Prices are USD unless shown in EUR and exclude tax.

## Summary

- GitHub star tracking is cheap. One GraphQL `nodes(ids:)` call takes at most 100 IDs and costs 1 point, so 50,000 repos per day is 500 points against a budget of 5,000 points per hour. Hourly snapshots of the hot subset are also negligible. This was probed live today.
- GH Archive is no longer a complete event source. Hourly files shrank from about 171 MB (Nov 2024) to 4-10 MB (Nov 2026), and a sampled hour held only 244 WatchEvents. Use it as a discovery hint only, never for star counts.
- `github.com/trending` has no API. The page itself is not disallowed by robots.txt, but any `?since=` variant is. Treat it as an optional, fragile seed and build trending from own snapshots plus the Search API.
- Reddit and Product Hunt are the two sources with terms that block a public product by default. Reddit needs approval and a commercial agreement; Product Hunt forbids commercial use without written permission. Both should sit behind a late, optional stage.
- Lobsters publishes public RSS and JSON but its robots.txt disallows all unlisted agents and signals `ai-input=no`. Ask the admins before shipping, and keep Lobsters items out of AI features until answered.
- Workers AI free allocation (10,000 neurons per day) covers roughly 46,000-93,000 short texts per day on `bge-m3`. Embedding cost is not a constraint; model deprecation with two weeks of notice is.
- No free Postgres tier holds a year of snapshots (estimated 2-5 GB). Budget about 20-25 USD per month for the database from the stage where snapshots start accumulating.
- Vietnam's Personal Data Protection Law (91/2025/QH15) and Decree 356/2025 are in force since 2026-01-01 and replaced Decree 13/2023. Behaviour tracking is classed as sensitive data, which removes the small-business exemption from impact-assessment duties.

## 1. GitHub API

| Item | Value | Status | Source |
|---|---|---|---|
| REST, personal access token | 5,000 requests/hour per user | VERIFIED | docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api |
| REST, GitHub App installation | 5,000/hour minimum; +50 per repo above 20 and +50 per org user above 20; cap 12,500 | VERIFIED | same |
| REST, unauthenticated | 60/hour per IP | VERIFIED | same |
| GraphQL, user token | 5,000 points/hour | VERIFIED | docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api |
| GraphQL, App installation | 5,000 points/hour, same scaling, cap 12,500 | VERIFIED | same |
| GraphQL point formula | Sum requests per connection assuming `first`/`last` is filled, divide by 100, minimum 1 | VERIFIED | same |
| GraphQL node limits | `first`/`last` 1-100; 500,000 total nodes per call; 10 s timeout | VERIFIED | same |
| Secondary limits | 100 concurrent requests; 2,000 GraphQL points/min; 900 REST points/min; 60 s GraphQL CPU per 60 s | VERIFIED | REST rate-limit page |
| `nodes(ids:)` maximum | 100 IDs. 101 IDs returns `ARGUMENT_LIMIT` | VERIFIED | live probe with `gh api graphql` today |
| Cost of 100 repos in one `nodes` call | 1 point (`stargazerCount`, `forkCount`) | VERIFIED | live probe, `rateLimit.cost` |
| Cost of 100 `repository(owner,name)` aliases | 1 point | VERIFIED | live probe |
| Search API | 30 requests/min authenticated, 10 unauthenticated; 1,000 results per query; 100 per page; query at most 256 chars and 5 boolean operators | VERIFIED | docs.github.com/en/rest/search/search |

Arithmetic for star snapshots (GraphQL, 100 repos per call, 1 point each):

- Daily sweep: 50,000 / 100 = 500 calls = 500 points per day. That is 10% of a single hour's budget and 0.4% of the daily budget (5,000 x 24 = 120,000).
- Hourly hot subset of N repos: ceil(N / 100) points per hour. N = 2,000 gives 20 points/hour (480/day). N = 5,000 gives 50 points/hour (1,200/day).
- Worst case, all 50,000 hourly: 500 points/hour, still 10% of the budget.
- Rows produced: 50,000 x 365 = 18.25M daily rows per year. Hourly adds N x 8,760. N = 2,000 adds 17.5M (total about 36M). N = 3,600 reaches about 50M.
- REST comparison: one call per repo means 50,000 calls per day, which is ten full hours of a token's budget. Do not use REST for the sweep.
- Pacing: 1-2 concurrent calls at about one per second finishes the daily sweep in under ten minutes and stays far below secondary limits. (UNVERIFIED as a measured duration.)

Notes that affect design:

- Store each repository's GraphQL node ID. Deleted or renamed repositories come back as `null` entries with partial errors, so the batch must tolerate partial results. (UNVERIFIED behaviour detail.)
- A GitHub App installation gains nothing over a personal token for reading public repositories it is not installed on. Its benefits are short-lived tokens and no dependence on a personal account. (Scaling rule VERIFIED; conclusion is inference.)
- Release tracking can ride in the same `nodes` query with `releases(first: 1)`. By the point formula this is (1 + 100) / 100, about 1 point. (UNVERIFIED by probe.) Do not poll `releases.atom`: robots.txt disallows `/*.atom$`. (VERIFIED, github.com/robots.txt)

Terms (GitHub Terms of Service, effective 2026-04-27, and Acceptable Use Policies):

- "You may not share API tokens to exceed GitHub's rate limitations." Do not pool tokens from several accounts. (VERIFIED, docs.github.com/en/site-policy/github-terms/github-terms-of-service)
- Excessive API use can lead to suspension at GitHub's discretion. (VERIFIED, same)
- Collecting data through the API is not treated as scraping. Data may not be used for spam, and personal information may not be sold. (VERIFIED, docs.github.com/en/site-policy/acceptable-use-policies/github-acceptable-use-policies)
- Section D.8 states public repository content is accessible to everyone and the Terms do not restrict lawful third-party use. (VERIFIED)

Recommendation: go. Star counts, names, descriptions, topics and languages are non-personal repository metadata. Avoid storing or republishing more owner profile data than the login and avatar URL.

## 2. github.com/trending

| Claim | Status | Source |
|---|---|---|
| No official trending endpoint exists in REST or GraphQL | UNVERIFIED (absence not provable; none found in the docs opened today) | docs.github.com |
| robots.txt has no rule for `/trending` under `User-agent: *` | VERIFIED | github.com/robots.txt |
| robots.txt disallows `/*?since=*` and `/*&since=*`, so `/trending?since=weekly` and `?since=monthly` are disallowed | VERIFIED | same |
| robots.txt opens with "If you would like to crawl GitHub contact us" | VERIFIED | same |
| Anonymous GET of `/trending` returned HTTP 200 today | VERIFIED | live probe |
| The Acceptable Use Policies name researchers and archivists as permitted scraping uses; a public product is not named | VERIFIED | Acceptable Use Policies, section 7 |

Fragility: the page is server-rendered HTML with no contract, markup can change without notice, and anonymous requests can be throttled. (UNVERIFIED)

Safer alternatives:

- Own snapshots: rank by star delta over 24 hours and 7 days. This is the only source the product fully controls.
- Search API for candidates: `created:>YYYY-MM-DD stars:>N` and `pushed:>YYYY-MM-DD stars:>N`, sorted by stars. Each query yields at most 1,000 results, so slice by date and star ranges. At 30 requests/min one sliced pass of 50 queries x 10 pages takes about 17 minutes. (Limits VERIFIED; qualifiers UNVERIFIED on the page opened, which defers to the web search syntax.)
- GH Archive WatchEvents as a hint for repositories not yet tracked (see section 3).

Recommendation: go with caution. Fetch only the default daily page (and per-language pages without `since`) a few times per day, with an identifying User-Agent, behind a feature flag, and never as the sole discovery source.

## 3. GH Archive

| Item | Value | Status | Source |
|---|---|---|---|
| Hourly files | `https://data.gharchive.org/YYYY-MM-DD-H.json.gz`, UTC hour, gzip JSON lines, since 2011-02-12 | VERIFIED | gharchive.org |
| BigQuery | Public dataset `githubarchive` with `day`, `month`, `year` tables, updated hourly | VERIFIED | same |
| BigQuery free quota | 1 TB of query processing per month | VERIFIED (as stated on gharchive.org) | same |
| WatchEvent payload | `{"action": "started"}` only. A star is recorded; an unstar is not | VERIFIED | sampled file today |
| File size, 15:00 UTC hour | 171 MB (2024-11-20), 94 MB (2025-06-18), 38 MB (2025-10-15), 28 MB (2026-03-18), 21 MB (2026-06-17), 4.2 MB (2026-11-18), 6.3 MB (2026-11-20) | VERIFIED | HTTP HEAD on data.gharchive.org |
| Content of 2026-11-20 15:00 UTC | 15,155 events, 29.8 MB uncompressed: 9,018 PushEvent, 1,622 PullRequestEvent, 244 WatchEvent, 230 ReleaseEvent, 57 ForkEvent | VERIFIED | downloaded and counted |
| Completeness | Google's open source blog (Sept 2026) estimates retention near 50% since 2025 and possibly 20% for some event types in 2026 | VERIFIED | opensource.googleblog.com/2026/09/how-much-should-you-trust-your-oss-data.html |
| Events API payload trim | Took effect 2025-10-07; explains part of the size drop, not the event-count drop | VERIFIED | github.blog/changelog/2025-08-08-upcoming-changes-to-github-events-api-payloads |
| Events API latency | "anywhere from 30s to 6h", not built for real-time use | VERIFIED | docs.github.com/en/rest/activity/events |

Volume: at today's sizes a full day is roughly 100-250 MB compressed. Download and parsing cost on a VPS is trivial.

Recommendation: partial go. Use hourly files as a free signal for "repositories gaining stars that are not tracked yet". Do not compute star growth from WatchEvents: the archive is incomplete, uneven by hour, and blind to unstars. Star truth must come from the API snapshots in section 1.

## 4. GitLab API (gitlab.com)

| Item | Value | Status | Source |
|---|---|---|---|
| Unauthenticated API | 500 requests/min per IP (header `ratelimit-limit: 500` confirmed) | VERIFIED | docs.gitlab.com/user/gitlab_com/rate_limits and live probe |
| Authenticated API | 2,000 requests/min per user | VERIFIED | same docs page |
| `GET /projects` (list) | 2,000 per 10 min authenticated; 400 per 10 min unauthenticated per IP | VERIFIED | same |
| `GET /projects/:id` | 400 requests/min | VERIFIED | same |
| Proposed plan-based limits (not in effect) | Free: 5,000/hour sustained, 100/min burst; unauthenticated 60/hour per IP | VERIFIED as "proposed" | same |
| List by stars | `order_by=star_count&sort=desc` works with offset pagination | VERIFIED | docs.gitlab.com/api/projects and live probe |
| Keyset pagination with `order_by=star_count` | Rejected (HTTP 405) | VERIFIED | live probe |
| Offset pagination ceiling | 50,000 projects | VERIFIED | docs.gitlab.com/api/projects |
| Star filter | No minimum-stars filter exists | VERIFIED | same |
| Auth for public projects | Not required; `star_count` is returned without a token | VERIFIED | live probe |

Recommendation: go. A personal access token with `read_api` is advisable because the proposed unauthenticated limit (60/hour per IP) would break anonymous polling. There is no batch endpoint, so GitLab costs one request per project; a few thousand projects per day fit easily. GitLab GraphQL batching was not checked.

## 5. News sources

| Source | Auth | Limits | Terms notes | Status | Go/no-go |
|---|---|---|---|---|---|
| Hacker News Firebase API | None | "There is currently no rate limit." Lists return up to 500 (top, new) or 200 (ask, show, job) IDs; one request per item | Repo is MIT licensed; commercial use not addressed | VERIFIED, github.com/HackerNews/API | Go |
| Algolia HN Search | None | 10,000 requests/hour per IP; at most 1,000 hits per query | Blacklisting for abuse | VERIFIED via search excerpt of hn.algolia.com/api (page body did not render in fetch) | Go |
| Lobsters | None | No documented API limit. robots.txt: `User-agent: *` gets `Crawl-delay: 1` and `Disallow: /`; listed search bots get `Content-Signal: ai-input=no, ai-train=no` | About page says RSS feeds "are available to the public". `/rss` and `/hottest.json` returned 200 today | VERIFIED, lobste.rs/robots.txt, lobste.rs/about, live probe | Conditional go |
| dev.to (Forem API v1) | `api-key` header for private endpoints; `GET /api/articles` is public | Not documented. `per_page` up to 1,000 | Returns `description`, `url`, `published_at`, reactions | VERIFIED, developers.forem.com/api/v1 | Go |
| Reddit Data API | OAuth required; new apps need approval | 100 queries/min per OAuth client; 10/min without OAuth | Commercial use needs written approval and a contract | UNVERIFIED. Reddit domains refused automated fetch today; figures come from consistent third-party articles | No-go for early stages |
| Product Hunt API v2 | OAuth client credentials or developer token; GraphQL | 6,250 complexity points per 15 min; 450 requests per 15 min elsewhere | "must not be used for commercial purposes" by default; contact hello@producthunt.com. Attribution requested | VERIFIED, api.producthunt.com/v2/docs | Conditional no-go |
| GitHub Releases | Token | Rides the GraphQL batch (section 1) | As section 1 | Partly VERIFIED | Go |

Notes:

- Hacker News: the Firebase API has no excerpt field for link posts, so the excerpt must come from the linked site's own feed or be omitted. (VERIFIED field list.) Polling `topstories` every 5-10 minutes and fetching only unseen items is polite. (UNVERIFIED practice.)
- Lobsters: a feed reader is not a crawler in the usual reading, and the site advertises public RSS. The robots.txt text is still an explicit preference. Ask the administrator before launch, poll no more than every 10-15 minutes with a contact URL in the User-Agent, and exclude Lobsters items from embeddings and BYOK AI features until the answer arrives.
- Reddit: treat as a separate stage that starts only after the application is approved. A per-user Reddit OAuth login does not remove the commercial-use requirement. (UNVERIFIED)
- Product Hunt: go only with written permission, or if the product is strictly non-commercial. A product with paid plans or ads counts as commercial on any plain reading.

## 6. RSS etiquette and legal notes

All points below are UNVERIFIED general practice unless a source is named.

- Send `If-None-Match` and `If-Modified-Since` and store `ETag` and `Last-Modified` per feed. Treat 304 as success.
- Poll every 30-60 minutes by default and back off for quiet feeds. Honour `Cache-Control`, the feed's `ttl`, and `Retry-After` on 429 or 503.
- Use one connection per host and a User-Agent that names the product and gives a contact URL.
- Check each publisher's robots.txt and terms once at onboarding and keep the result with the feed record. Lobsters and GitHub show today that robots rules do target feed paths. (VERIFIED for those two.)
- Show the title, source name, publication time, an excerpt of about 200-300 characters and a link to the original. Do not hotlink images or store full text.
- Provide a removal and opt-out contact, and remove a publisher on request without argument.
- Vietnamese news sites often carry footer notices forbidding republication without written consent. Title plus link is the low-risk baseline; add excerpts for Vietnamese sources only after reading each site's notice. This is not legal advice.

Recommendation: go, with a per-feed "terms checked" field and a per-feed switch for excerpt display.

## 7. Cloudflare Workers AI embeddings

| Model | Dimensions | Max input | Price per M tokens | Neurons per M tokens | Status |
|---|---|---|---|---|---|
| `@cf/baai/bge-m3` | 1,024 | 60,000-token context on the model page; 512 tokens per chunk in the AI Search table | 0.012 | 1,075 | VERIFIED |
| `@cf/qwen/qwen3-embedding-0.6b` | 1,024 | 8,192 | 0.012 | 1,075 | VERIFIED |
| `@cf/google/embeddinggemma-2` (released 2026-11-12) | 768, or 128/256/512 | 8,192 | 0.0017 | 154 | VERIFIED |
| `@cf/google/embeddinggemma-300m` | 768 | 512 | n/a | n/a | VERIFIED as removed on 2026-11-20 |
| `@cf/baai/bge-small/base/large-en-v1.5` | 384/768/1,024 | 512 | 0.020/0.067/0.204 | 1,841/6,058/18,582 | VERIFIED (English only) |

Sources: developers.cloudflare.com/workers-ai/platform/pricing, the model pages, the AI Search supported-models table, and changelog posts dated 2026-11-05 and 2026-11-12.

- Pricing: 0.011 USD per 1,000 neurons. Free allocation is 10,000 neurons per day on both Workers Free and Workers Paid, resetting at 00:00 UTC. On Workers Free, requests fail once the allocation is spent. Workers Paid starts at 5 USD per month. (VERIFIED)
- Rate limit: 3,000 requests/min for text embeddings. (VERIFIED, developers.cloudflare.com/workers-ai/platform/limits)
- REST from outside Workers: `POST https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/run/@cf/baai/bge-m3` with `Authorization: Bearer <token>` and body `{"text": ["...", "..."]}`. The token needs Workers AI Read and Edit permissions. `embeddinggemma-2` takes `{"input": [...]}` instead. (VERIFIED)
- Vietnamese: `embeddinggemma-2` is described as understanding "more than 100 languages" (VERIFIED, changelog) but Vietnamese is not named. `bge-m3` is described only as multilingual on Cloudflare's page; its support for Vietnamese is UNVERIFIED here and comes from the upstream model card.

Free-allocation capacity for short texts (title plus excerpt):

- `bge-m3` or `qwen3`: 10,000 / 1,075 = 9.3M tokens per day. At 100 tokens per text that is about 93,000 texts per day; at 200 tokens, about 46,500.
- `embeddinggemma-2`: 10,000 / 154 = 64.9M tokens per day, about 649,000 texts per day at 100 tokens.
- Expected load of a few thousand new items per day plus search queries uses a few percent of the allocation. Even a full re-embed of 1M items at 150 tokens costs about 1.80 USD on `bge-m3`.

Recommendation: go. Use `bge-m3` (1,024 dimensions, fits the pgvector 2,000-dimension HNSW limit) as the stable default and evaluate `embeddinggemma-2` on Vietnamese queries before committing. Store model ID and dimension with every vector and keep a re-embedding job ready, because `embeddinggemma-300m` was withdrawn with about two weeks of notice.

## 8. Managed PostgreSQL: Supabase and Neon

| Item | Supabase Free | Supabase Pro | Neon Free | Neon Launch | Status |
|---|---|---|---|---|---|
| Price | 0 | From 25/month (includes 10 of compute credit) | 0 | Usage only: 0.106 per CU-hour, 0.35 per GB-month | VERIFIED |
| Storage | 500 MB | 8 GB disk, then 0.125 per GB | 1 GB per project | Pay per GB | VERIFIED |
| Compute | Shared, 0.5 GB RAM | Micro, 1 GB RAM (Small 2 GB at about 15, Medium 4 GB at about 60) | Up to 2 CU, 100 CU-hours per project per month | Up to 16 CU | VERIFIED |
| Connections | 60 direct, 200 pooled | 60 direct, 200 pooled on Micro | 112 at 0.25 CU; pooler up to 10,000 clients | Same | VERIFIED |
| Pooling | Supavisor: session 5432, transaction 6543, IPv4 | Plus dedicated PgBouncer | PgBouncer, transaction mode, `-pooler` hostname | Same | VERIFIED |
| Backups | None | Daily, 7 days; PITR 100/month per 7 days | 6-hour history | Up to 7 days history, 0.20 per GB-month | VERIFIED |
| Inactivity | Paused after 1 week | Never paused | Scales to zero after 5 min, cannot be disabled | Scale to zero can be disabled | VERIFIED |
| pgvector | Supported | Supported | Supported on every plan, HNSW up to 2,000 dimensions | Same | Neon VERIFIED; Supabase UNVERIFIED |
| Singapore | `ap-southeast-1` | Same | `aws-ap-southeast-1` | Same | VERIFIED |

Sources: supabase.com/pricing, supabase.com/docs/guides/platform/compute-and-disk, supabase.com/docs/guides/platform/regions, supabase.com/docs/guides/database/connecting-to-postgres, neon.com/pricing, neon.com/docs/introduction/regions, neon.com/docs/connect/connection-pooling, neon.com/docs/extensions/pgvector.

Sizing for the snapshot table (UNVERIFIED estimate): a narrow row (repo ID, timestamp, stars, forks) with one composite index is about 60-100 bytes. 20-50M rows per year is therefore about 2-5 GB per year before vectors and news tables.

- Neither free tier holds one year of data. Supabase Free (500 MB) fills in one to three months and has no backups. Neon Free allows 100 CU-hours, which is 400 hours at 0.25 CU, about 55% of a month, so an hourly ingestion job plus public traffic exhausts it.
- Supabase Pro costs a flat 25 USD and covers the first 8 GB with no cold starts. The 1 GB Micro compute is tight for building an HNSW index.
- Neon Launch with 0.25 CU always on costs 0.25 x 730 x 0.106 = 19.35 USD, plus 5 GB x 0.35 = 1.75 USD, about 21 USD per month. Storage is 2.8 times dearer per GB than Supabase, and compute cost scales with load.

.NET notes: the Supabase direct connection is IPv6 by default and the IPv4 add-on is Pro-only (VERIFIED). A VPS without IPv6 must use the pooler. Transaction-mode pooling on both providers forbids session state (`SET`, `LISTEN/NOTIFY`, advisory locks); use a direct or session-mode connection for migrations (VERIFIED). Npgsql settings for transaction pooling are UNVERIFIED.

Recommendation: develop on either free tier, then move to Supabase Pro in Singapore when snapshots start, for predictable cost and included backups. Reduce growth by partitioning the snapshot table by month and rolling hourly rows up to daily after 30-90 days.

## 9. Transactional email

| Provider | Free tier | Paid entry | Per 1,000 | Digest-style mail | Status |
|---|---|---|---|---|---|
| Resend | 3,000/month, 100/day, 3 domains | Pro 20/month for 50,000 | 0.90 overage (0.40 effective inside Pro) | Marketing is a separate "Broadcasts" product priced by contacts (1,000 contacts free). The acceptable-use policy requires opt-in and an unsubscribe link for bulk mail and does not say whether the transactional API may carry digests | VERIFIED, resend.com/pricing, resend.com/legal/acceptable-use |
| Postmark | 100/month | Basic 15/month for 10,000 | 1.80 overage | Bulk mail must use a separate Broadcast message stream | VERIFIED, postmarkapp.com/pricing |
| Amazon SES | No standing free tier; new accounts get up to 200 USD in credits | Pay as you go | 0.10 | Transactional and marketing both allowed at the same rate | VERIFIED, aws.amazon.com/ses/pricing |
| Brevo | 300/day, marketing and transactional combined | Starter about 9/month for 5,000 | About 1.80 | Both allowed | UNVERIFIED (official page did not render; third-party figures) |
| MailerSend | 500/month | Hobby 7/month for 5,000 | 1.50 overage | "Bulk emailing" listed from Hobby upward | VERIFIED, mailersend.com/pricing |
| Cloudflare Email Service | Sending needs Workers Paid (5/month); 3,000/month included | Same | 0.35 | Positioned as transactional. Pricing and limits pages do not forbid bulk mail but require unsubscribe handling; daily quota starts "conservative" | VERIFIED, developers.cloudflare.com/email-service |

Cloudflare Email Sending exists: public beta since 2026-04-16, reachable from a VPS through a REST API or SMTP at `smtp.mx.cloudflare.net:465`, and it requires the domain to use Cloudflare DNS. (VERIFIED)

Arithmetic for a daily digest: U subscribers send 30 x U emails per month. 100 subscribers is 3,000 per month, which is exactly Resend's free monthly cap and its 100-per-day cap. 1,000 subscribers is 30,000 per month: SES about 3 USD, Cloudflare 5 + 27 x 0.35 = 14.45 USD, Resend Pro 20 USD, Postmark 15 + 20 x 1.80 = 51 USD.

Recommendation: go. Send magic links through Resend Free or Cloudflare. Send digests through SES or Cloudflare from a separate subdomain, with double opt-in and one-click unsubscribe from the first version. Confirm in writing with the chosen provider that opt-in digests are acceptable on its transactional product before building on it.

## 10. BYOK AI providers

| Provider | Base URL | Auth and headers | API shapes | Status |
|---|---|---|---|---|
| Anthropic | `https://api.anthropic.com`, `POST /v1/messages` | `x-api-key: <key>` or `Authorization: Bearer <key>`; `anthropic-version` required (docs example `2026-10-21`); `anthropic-workspace-id` needed for keys not scoped to one workspace | Native Messages. An OpenAI-compatible Chat Completions layer exists at `https://api.anthropic.com/v1/` but is described as not production-ready | VERIFIED, platform.claude.com/docs/en/api/overview |
| OpenAI | `https://api.openai.com/v1` | `Authorization: Bearer <key>` | Responses is recommended; Chat Completions "remains supported"; Assistants API was shut down 2026-08-26 | VERIFIED, developers.openai.com migration guide |
| Google Gemini | OpenAI-compatible: `https://generativelanguage.googleapis.com/v1beta/openai/` | `Authorization: Bearer <key>` on the compatible endpoint | Chat completions, embeddings, models. Native endpoint with `x-goog-api-key` is UNVERIFIED | VERIFIED for the compatible endpoint |
| OpenRouter | `https://openrouter.ai/api/v1` | `Authorization: Bearer <key>`; optional `HTTP-Referer`, `X-OpenRouter-Title` | Responses (preferred) and Chat Completions | VERIFIED, openrouter.ai/docs |

"OpenAI-compatible" in practice means `POST {base}/chat/completions` with a Bearer key and server-sent-event streaming, plus `GET {base}/models` on most servers. The Responses API is not implemented by many third-party servers (UNVERIFIED). Build one Chat Completions adapter for OpenAI, Gemini, OpenRouter and arbitrary endpoints, and one native Messages adapter for Anthropic.

Terms on key storage by a third-party app:

- OpenAI: the help centre says "The sharing of API keys is against the Terms of Use." The Services Agreement (effective 2026-01-01) forbids buying, selling or transferring API keys and makes the customer responsible for all account activity. (VERIFIED)
- Anthropic: the Commercial Terms contain no explicit key-sharing clause; the customer is responsible for all activity under the account. (VERIFIED)
- OpenRouter: the user must keep keys confidential and is responsible for activity; no clause forbids entering a key into another app. (VERIFIED)
- Google: not checked. (UNVERIFIED)

No provider text opened today forbids the app itself from storing a user's key, but OpenAI's wording puts the risk on the user. Encrypt keys at rest, never log them, show only the last four characters, offer instant deletion, and state the risk in the settings screen.

SSRF considerations for user-supplied base URLs (UNVERIFIED engineering practice):

- Allow `https` on port 443 only, and reject bare IP literals.
- Resolve the host and reject loopback, private ranges, link-local (including `169.254.169.254`), carrier-grade NAT `100.64.0.0/10` (this also covers tailnet addresses), IPv6 unique-local and link-local, and IPv4-mapped IPv6.
- Connect to the validated IP address rather than resolving again, to defeat DNS rebinding.
- Disable automatic redirects, or validate every hop.
- Docker service names such as `redis` and `rabbitmq` resolve inside the compose network. Run BYOK calls from a container on a network that cannot reach internal services.
- Apply timeouts, response-size caps and per-user rate limits, and do not echo raw upstream error bodies to the browser.

Recommendation: go, with the SSRF guard and encrypted key storage treated as entry criteria for the BYOK stage.

## 11. Vietnam personal data law (not legal advice)

This section summarises law-firm and policy sources and is not legal advice. Sources: dlapiperdataprotection.com (Vietnam), tilleke.com PDPL analysis, FPF issue brief (January 2026), EY legal alert (March 2026).

- The Law on Personal Data Protection, No. 91/2025/QH15, was passed on 2025-06-26 and has been in force since 2026-01-01. (VERIFIED)
- Decree 356/2025/ND-CP, issued 2025-12-31 and effective 2026-01-01, guides the law and replaces Decree 13/2023/ND-CP. Decree 13 is no longer the governing text. (VERIFIED)
- Consent is the main legal basis. It must be clear, specific, recorded and given per purpose; silence is not consent; it cannot be bundled with unrelated purposes; withdrawal must be possible. (VERIFIED)
- Data about a person's behaviour and activity on online services is classed as sensitive personal data. Cookies and similar tracking generally need prior acceptance. Recommendations built on reading history fall under this. (VERIFIED)
- Controllers must file a processing impact assessment with the Ministry of Public Security (department A05) within 60 days of starting processing and keep it updated. (VERIFIED)
- Storing Vietnamese users' data abroad, for example in Singapore, is a cross-border transfer and needs its own transfer impact assessment filed within 60 days. (VERIFIED)
- Small enterprises and start-ups get a five-year grace period and micro-enterprises and household businesses an exemption for the assessment and data-protection-officer duties, but not when they directly process sensitive data or data of many people. Because behaviour tracking is sensitive, the exemption probably does not apply. (VERIFIED as stated by Tilleke; application to this product is inference)
- Violations must be reported within 72 hours of detection. Fines reach 3 billion VND in general and 5% of prior-year revenue for cross-border violations; the sanctioning decree was still in draft in 2026. (VERIFIED)

Recommendation: record behaviour only after explicit opt-in that is separate from account creation, keep an auditable consent log, offer withdrawal and deletion, and book a short consultation with a Vietnamese lawyer before the recommendations stage.

## 12. VPS options

Minimum RAM (UNVERIFIED estimate from typical footprints): .NET API 150-300 MB, worker 150-300 MB, Valkey 50-150 MB, RabbitMQ 150-400 MB, Grafana 100-200 MB, Prometheus 200-500 MB, Loki 200-500 MB, reverse proxy 30 MB, operating system 300 MB. That totals 1.5-2.7 GB. 4 GB is the realistic minimum with memory limits set per container; 8 GB is comfortable. 2 GB works only without the metrics and logs stack.

| Provider and plan | vCPU / RAM / disk | Price per month | Region | Status |
|---|---|---|---|---|
| Hetzner CPX22 | 2 / 4 GB / 80 GB | 26.99 EUR, 1 TB traffic | Singapore | VERIFIED, hetzner.com/cloud/regular-performance |
| Hetzner CPX32 | 4 / 8 GB / 160 GB | 49.49 EUR, 2 TB traffic | Singapore | VERIFIED, same |
| Hetzner CX23 / CX33 | 2 / 4 GB and 4 / 8 GB | 5.99 EUR / 8.99 EUR | Germany and Finland only | VERIFIED, hetzner.com/cloud/cost-optimized |
| DigitalOcean Basic | 2 / 4 GB / 80 GB; 4 / 8 GB / 160 GB | 24 / 48 | Singapore listed as a location | VERIFIED price; plan-by-region UNVERIFIED |
| AWS Lightsail | 2 / 4 GB / 80 GB; 2 / 8 GB / 160 GB | 24 / 44 | Singapore | VERIFIED price; region UNVERIFIED on the page |
| Vultr Regular | 2 / 4 GB / 80 GB | 20 (High Performance 24) | Singapore | UNVERIFIED (official page refused fetch) |
| Contabo Cloud VPS 4 | 4 / 8 GB / 100 GB | 4.40 EUR on a 24-month term | Singapore offered, surcharge not shown | VERIFIED price; Singapore surcharge UNVERIFIED |
| OVHcloud VPS-1 / VPS-2 | 2 / 4 GB / 40 GB; 4 / 8 GB / 75 GB | 4.54 / 8.50 | Singapore not confirmed | VERIFIED price; region UNVERIFIED |

Hetzner's plan pages showed "This product is currently unavailable" on every order button today. (VERIFIED) Oracle Cloud's free tier could not be opened. (UNVERIFIED)

Recommendation: keep the VPS and the database in the same region, since a Singapore database with a European VPS adds a long round trip to every query. Lowest cost in Singapore is Contabo or OVHcloud if the checkout confirms the region and price; the predictable middle option is Vultr or DigitalOcean at 20-24 USD for 4 GB. If Europe is acceptable for the first stages, Hetzner CX33 at 8.99 EUR with a Frankfurt database is the cheapest sound pairing.

## Unresolved questions

1. Is the product commercial (paid plans, ads, sponsorship)? This decides Product Hunt and Reddit, and the reading of several terms above.
2. Will the Lobsters administrator permit feed polling and AI processing of story titles? An email is needed before the Lobsters stage.
3. Reddit's current primary terms and limits could not be opened. Someone must read the Data API Terms and Responsible Builder Policy in a browser before any Reddit work is planned.
4. How large is the hourly "hot" subset N? It drives row growth (N x 8,760 rows per year) far more than API cost.
5. Does the target VPS have working IPv6? This decides whether Supabase direct connections are usable without the paid IPv4 add-on.
6. Does `bge-m3` or `embeddinggemma-2` retrieve better on Vietnamese tech headlines? A small evaluation set is needed before the embedding dimension is fixed in the schema.
7. Will the chosen email provider confirm that opt-in daily digests may be sent on its transactional product?
8. Does the small-enterprise exemption in the Personal Data Protection Law apply when the only sensitive data is opt-in reading behaviour? This needs a Vietnamese lawyer.
9. Singapore availability and surcharges for Contabo, OVHcloud, Lightsail and Vultr need a check at checkout; Hetzner showed all plans as unavailable today.
10. GitLab GraphQL batching, GitHub Search qualifiers through GraphQL, and Google's Gemini API terms on key sharing were not checked.
