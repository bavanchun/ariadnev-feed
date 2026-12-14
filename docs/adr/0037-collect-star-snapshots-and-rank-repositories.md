# 0037 Collect star snapshots and rank repositories

## Status

Accepted on 2026-12-14 (Asia/Saigon) by the project owner. Builds on [ADR 0019](0019-define-product-scope-and-sources.md), which already approves GitHub API star snapshots for growth scores, and the Search API and GH Archive for candidate discovery.
Amended on 2026-12-15 (pending owner approval): a paused repository can resume, and an exclusion binds to the repository rather than to its listed name (see Discovery and tracking). The project lead decided both rules under the owner's delegation, which approves no ADR.

The choices below were settled in the validation session of the [repository growth rankings plan](../../plans/261214-2002-repository-growth-rankings/plan.md), under the owner's delegation. That delegation approves no ADR, grants no merge into `main` and creates no account.

## Context

Stage 2 of [the roadmap](../roadmap/roadmap.md) ranks GitHub repositories by star growth over a day, a week and a month, and shows their star history. GitHub does not give the history this needs from one reading, so the product has to store one star count per repository per day. That adds a module and schema, a partitioned table, an outbound credential and two outbound hosts.

Measurements on 2026-12-14 sized the candidate pool. The query `stars:>=500 pushed:>=2026-12-07` matched 27,200 repositories, `created:>=2026-11-14 stars:>=50` matched 5,469 and `stars:>=500` matched 127,638. GH Archive for UTC day 2026-12-12 held 117 MB compressed, with 4,685 `WatchEvent` records over 3,446 repositories, of which 4 had 25 or more and 79 had 5 or more.

## Decision

### Module and storage

- A `Repositories` module owns the `repositories` schema ([ADR 0026](0026-ingest-feeds-through-module-schemas-and-the-outbox.md)). Both hosts load it. Only the Ingestion host writes discovery rows, snapshots and rankings; the API only reads.
- `star_snapshots` is range-partitioned by month on `snapshot_date`, through SQL inside the EF migration. The collector creates partitions two months ahead, and there is no default partition.
- Snapshot rows keep a UUID v7 key as every table does. This costs about 25% more storage, and no exception is sought.
- Snapshots are kept daily for 13 months, then only the Monday rows.
- Stage 2 covers GitHub only. GitLab stays in the product scope of ADR 0019 and is deferred; no roadmap stage owns it yet.

### Discovery and tracking

- Candidates come from two Search API queries, `created:>=today-30d stars:>=50` and `stars:>=500 pushed:>=today-7d`, and from GH Archive behind its own switch.
- A GH Archive repository is resolved when it has at least 5 `WatchEvent` records in one UTC day, and admitted when it has at least 50 stars. GH Archive is a hint only and never a source of ranking figures.
- Forks, archived, disabled and mirror repositories are dropped. A manual exclusion list in configuration handles abuse and star-farming; Stage 2 has no automated detection. All thresholds are configuration values.
- At most 50,000 repositories are active. A repository pauses after 60 days with fewer than 10 net stars over 30 days and no top-1,000 place, and keeps its history. At the cap, a new candidate displaces the active repository with the lowest 30-day net gain among those tracked for at least 30 days with no top-1,000 place.
- A paused repository, whether paused after quiet days or displaced at the cap, returns through normal admission when it has gained at least `Eviction:PauseBelowGain` (10) stars since it was last read before the pause. The cap applies to it as to any new candidate, and its history is kept. The pause leaves a gap and nothing is interpolated: the repository enters the day ranking after one day, but the week and month rankings only once their window start has a snapshot. After a pause longer than 30 days, the upkeep measures the gain against the last snapshot taken before the pause. Meeting the admission criteria again is not enough, because a quiet 500-star repository that still pushes would undo its own eviction every day.
- An exclusion binds to the repository's GitHub node ID the first time the listed name meets a candidate or a tracked row. It is stored as an `excluded` row that takes no place under the cap, the daily upkeep also matches aliases, and an excluded row never resumes. Removing a name from the list does not lift an existing exclusion; that takes a manual, backed-up state change. Accepted residual risk: a listed repository renamed before it ever appears as a candidate under the listed name is not caught. Closing this gap would need the upkeep to resolve listed names through GitHub, which Stage 2 does not add.
- One sweep a day, starting at 00:00 UTC, reads every tracked repository. There is no hourly hot set.
- A renamed repository is followed by its node ID, and the old name resolves to the new resource. A repository is `gone` only when GitHub reports the node as not found, never on another error. It is read again each day for 30 days, returns to `active` if it answers, and otherwise has its snapshots deleted.

### Ranking

- Days are UTC days. 00:00 UTC is 07:00 in Asia/Saigon, and the interface shows times in the visitor's zone.
- Each period ranks by absolute net star gain over a rolling window of 1, 7 or 30 days, recomputed daily. Ties are broken by higher growth percentage, then `owner/name` ascending.
- A repository needs a gain of at least 1 and a snapshot at the window start. When GitHub created the repository at or after the window start, the missing baseline is 0 and the growth percentage is null, because zero was its true count. Otherwise the percentage is shown only from 100 stars at the start. No other missing value is filled in.
- The API lists the top 100 and each run stores the top 1,000. The previous rank is the place in the same period's run one day earlier.
- There is no backfill: history starts at the first snapshot and the page says since when. A period is published only when its baseline date has snapshots, so the month ranking appears after 30 days.
- Rankings are computed once the sweep covers at least 99% of active repositories. Until 06:00 UTC the job retries every 15 minutes; after that it publishes, records the coverage and raises a late counter.

### What the pages show

- Unstars and the added and removed star flow cannot be measured from count snapshots. They are optional in the view models; the page draws daily net change instead.
- Descriptions are shown as GitHub publishes them, with no translation before the Stage 6 AI features.
- Repository-page news stays empty until Stage 4. Related repositories are up to four tracked ones that share a topic, otherwise the language, ordered by week gain.
- The home tiles `top-repos`, `rising` and `languages` read the rankings; `pulse` and `live` stay in the no-data state.

### Credential and outbound hosts

- The token is a fine-grained personal access token, read-only for public repositories, with an expiry and a rotation runbook. It reaches the Ingestion host only, as `Repositories__GitHub__Token`, and is never logged, traced, returned or stored in the database.
- The owner creates the dedicated machine account and the token. Using a token on the owner's own account, or a classic token as a fallback, also needs the owner.
- The hosts `api.github.com` and `data.gharchive.org` go through `AddressGuard` with `UseProxy = false`, connect and total timeouts and response size caps.
- Each job run is claimed by a `job_runs` row with a unique key, so a second Ingestion instance cannot run the same sweep.

### Data collection and local development

- The 30 days of data accumulate on the ASUS production stack ([ADR 0034](0034-host-ariadnevfeed-on-asus.md)) if it is cut over when the first backend release ships, otherwise on the ASUS rehearsal stack. At cutover the `repositories` schema is carried into production by dump and restore after a backup, and the owner confirms that restore.
- Local journey data comes from a seeder that exists only in Debug builds and writes stand-in history through the real snapshot store.

## Provider limits

Checked against official documentation on 2026-12-14.

| Fact | State |
|---|---|
| GraphQL allows 5,000 points an hour for a user token. Secondary limits include 100 concurrent requests and 2,000 points a minute on the GraphQL endpoint. | Verified: [GraphQL rate limits](https://docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api) |
| Search allows 30 authenticated requests a minute (code search excluded) and returns up to 1,000 results per search. | Verified: [REST search](https://docs.github.com/en/rest/search/search) |
| A fine-grained token can read public repository data through GraphQL. | Verified from two pages read together: GraphQL accepts a [personal access token](https://docs.github.com/en/graphql/guides/forming-calls-with-graphql), and every [fine-grained token](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) includes read access to public repositories. Confirm with a live call before relying on it. |
| GitHub sends a response header with the token's expiry date. | `[UNVERIFIED]`: not found in the documentation pages checked. |

## GH Archive dataset terms

The GH Archive project [states](https://github.com/igrigorik/gharchive.org) that its code and documentation are MIT and its site content CC-BY-4.0, and that the dataset "includes material that may be subject to third party rights". Those licences therefore do not cover the data itself. AriadnevFeed only counts events and stores no archive content. On 2026-12-14 the owner accepted the use of GH Archive at the level of event counts only, with the legal review of the dataset terms at Stage 9. The owner can switch GH Archive off at any time.

## Consequences

- History cannot be rebuilt: it starts at first tracking, and lost snapshots cannot be refilled.
- A sweep that starts late shifts a window by hours.
- GitHub can change its point costs or secondary limits, and an expired token stops collection.
- The 50,000 cap means up to about 18.25 million rows a year, roughly 2.5 to 3.5 GB, which is an estimate to be measured. A daily sweep is about 500 GraphQL points of the 120,000 a day the hourly limit allows. The plan adds no spend and no runtime package.

## Rejected alternatives

- **GH Archive as the ranking truth:** ADR 0019 rejects it; the events omit unstars and are incomplete.
- **An hourly hot set:** it adds storage and request cost for no stated Stage 2 outcome.
- **A separate read-model module fed by events:** it adds a hop for data that has one writer.
- **Interpolating missing baselines:** it invents numbers.
- **Refusing new candidates at the cap:** fast-rising repositories would be locked out until the first pause.

## Sources

- [Repository growth rankings plan](../../plans/261214-2002-repository-growth-rankings/plan.md), Validation Log
- [ADR 0019 Define the product scope and source eligibility](0019-define-product-scope-and-sources.md)
- [Costs and limits](../roadmap/cost-and-limits.md)
