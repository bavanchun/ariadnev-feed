# Delivery roadmap

Stage 0 creates the foundation. Each later stage gets its own implementation plan. Entry conditions identify when work can start, and exit conditions give the evidence that closes the stage. Stage 9 gates public launch.

| Stage | Scope | Entry | Exit |
|---|---|---|---|
| 0 | Foundation scaffold and governance | No prerequisite stage. | The four repositories pass the [foundation conformance gate](../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md). The owner approves the milestone and all four repositories release `v0.1.0` on `main`. |
| 1A | First backend slice and GitHub sign-in | Stage 0 complete. | One RSS item traverses the transactional outbox, RabbitMQ and Ingestion into PostgreSQL, then appears in the REST HAL-FORMS API. A trace is visible in Grafana. GitHub sign-in works through OpenIddict. Renovate is enabled after the owner installs its app. |
| 1B | Design prototypes and design system | Stage 0 complete. Can run alongside 1A. | The team compares two or three interactive HTML prototypes and selects one direction. The design system demonstrates Vietnamese and English typography, colours, bento components and motion in light and dark modes. |
| 2 | Repository growth rankings | Stage 1A complete. | Candidate discovery and star snapshots produce daily, weekly and monthly rankings. Repository pages show star history, and SSE delivers ranking changes. |
| 3 | Web shell | Stages 1A and 1B complete. | The SSR web shell uses the BFF and supports both locales. The PWA is installable and can read a cached digest offline once one is available. The bento dashboard supports dragging, resizing and saved layouts. A web-to-API end-to-end journey passes. |
| 4 | News feed | Stage 2 complete. | Hacker News, approved English and Vietnamese RSS, GitHub Releases and dev.to populate the feed with source attribution and original links. |
| 5 | Account features and administration | Stage 3 complete. | Users can save repositories, import GitHub stars, manage collections and issue API keys. The admin area enforces role-based access. |
| 6 | Search, personalisation and optional AI | Stages 4 and 5 complete. | Full-text and embedding search work on ingested content. Personalisation requires recorded consent and supports withdrawal and deletion. Users can supply an AI key for optional features. |
| 7 | Agent interfaces | Stage 5 complete. | The public API enforces rate limits, a remote MCP client can connect, and `llms.txt`, Markdown representations and WebMCP are available. |
| 8 | Daily digest and email | Stage 4 complete. | Each daily digest has its own dated URL. Subscribed readers receive the email and can unsubscribe. |
| 9 | Production readiness | Before opening the product to the public. | The backend is planned to run in production on the owner's machine behind a Cloudflare Tunnel ([ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md)), with verified backups and monitoring, approved IaC is applied, representative load scenarios pass, and qualified legal review is complete. |
| Optional | Reddit, Product Hunt and Lobsters | Written permission from each provider before starting that integration. | Each approved integration works within the provider's written terms. See [ADR 0019](../adr/0019-define-product-scope-and-sources.md). |

## Current stage status

- **Stage 0**: Complete (`2026-11-23`; all four repositories released `v0.1.0`).
- **Stage 1A**: Complete (`2026-12-13`). Backend released `v0.2.0` on `main` on `2026-11-24`. The frontend contract sync (API-09) landed in frontend [#53](https://github.com/bavanchun/ariadnev-feed-frontend/pull/53) on `2026-11-25`, and the conformance gate reports API-09 passing for both repositories on `2026-12-13`. Evidence: [slice-evidence.md](evidence/backend-first-slice-evidence.md) and [release-0.2.0.md](evidence/backend-release-0-2-0.md).
- **Stage 1B**: Design system delivered in the frontend from the selected Depth v2 prototype; closure open (status on `2026-12-14`): it waits for the owner's real sign-in ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)) and the closure approval. The plan is [close-stages-1a-to-3](../../plans/261213-0712-close-stages-1a-to-3/plan.md). Evidence: the prototype ([#23](https://github.com/bavanchun/ariadnev-feed-frontend/pull/23)), tokens, self-hosted fonts with Vietnamese subsets, light and dark themes and motion settings ([#26](https://github.com/bavanchun/ariadnev-feed-frontend/pull/26)), the living kit and the comparisons with the prototype ([#27](https://github.com/bavanchun/ariadnev-feed-frontend/pull/27)), components and charts ([#29](https://github.com/bavanchun/ariadnev-feed-frontend/pull/29), [#30](https://github.com/bavanchun/ariadnev-feed-frontend/pull/30), [#31](https://github.com/bavanchun/ariadnev-feed-frontend/pull/31), [#36](https://github.com/bavanchun/ariadnev-feed-frontend/pull/36)) and the bento dashboard ([#46](https://github.com/bavanchun/ariadnev-feed-frontend/pull/46)).
- **Stage 3 web shell**: Frontend `v0.2.1` released on `main` on `2026-12-14` through [#99](https://github.com/bavanchun/ariadnev-feed-frontend/pull/99) (tag `v0.2.1`) and merged back into `develop` through [#101](https://github.com/bavanchun/ariadnev-feed-frontend/pull/101). Stages 1B and 3 are still **open** (status on `2026-12-14`): the one remaining item is the owner's real GitHub sign-in through the web app ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)), after which the closure is reviewed and approved. The web app has no production deploy. The plan is [close-stages-1a-to-3](../../plans/261213-0712-close-stages-1a-to-3/plan.md). Evidence: [web-shell-evidence.md](evidence/web-shell-evidence.md).
  - Server rendering through the BFF in Vietnamese and English: [#28](https://github.com/bavanchun/ariadnev-feed-frontend/pull/28), [#39](https://github.com/bavanchun/ariadnev-feed-frontend/pull/39), [#61](https://github.com/bavanchun/ariadnev-feed-frontend/pull/61), [#62](https://github.com/bavanchun/ariadnev-feed-frontend/pull/62). The language-switch fix in [#61](https://github.com/bavanchun/ariadnev-feed-frontend/pull/61) is measured only in Chromium.
  - Installable app with an offline page: [#50](https://github.com/bavanchun/ariadnev-feed-frontend/pull/50). No digest route marks its pages as cacheable yet, so the offline digest check supplies that response header itself.
  - Bento dashboard with drag, resize and saved layouts: [#46](https://github.com/bavanchun/ariadnev-feed-frontend/pull/46). Layouts are saved on the device only.
  - Web-to-API journey through the BFF: [#62](https://github.com/bavanchun/ariadnev-feed-frontend/pull/62), [#64](https://github.com/bavanchun/ariadnev-feed-frontend/pull/64). It ran locally against the backend's development sign-in (results in [#64](https://github.com/bavanchun/ariadnev-feed-frontend/pull/64)); CI has no backend and does not run it.
  - **Pending**: the owner's one real GitHub sign-in through the web app has not been recorded ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)). The closure review and approval follow it.
  - Known limits, listed in the [evidence](evidence/web-shell-evidence.md#standing-exceptions): admin frames ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)), first load of `/` ([#72](https://github.com/bavanchun/ariadnev-feed-frontend/issues/72)) and the deferred 404 end-to-end check ([#63](https://github.com/bavanchun/ariadnev-feed-frontend/issues/63)).
- **Stage 2**: In progress (status on `2026-12-15`). Backend `v0.5.0` was released on `2026-12-15` ([release evidence](evidence/backend-release-0-5-0.md)): candidate discovery, daily star snapshots and day, week and month rankings, with no API change. It is not deployed yet, so data collection has not started: it waits for the GitHub token and the ASUS host. The API, live updates and frontend pages follow. The plan is [repository-growth-rankings](../../plans/261214-2002-repository-growth-rankings/plan.md).
- **Backend host migration**. HP hosted the backend from 2026-11-25. Its [deployment evidence](evidence/hp-hosting-evidence.md) is historical. ASUS is the approved destination under [ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md). Backend `v0.4.0`, which carries the ASUS host bundle, was released on `2026-12-14` and is not deployed yet ([release evidence](evidence/backend-release-0-4-0.md)).

## Test layers by stage

| Starts in | Test layer | What it demonstrates |
|---|---|---|
| 0 | Unit | Isolated application behaviour and dispatch. |
| 0 | Integration | Backend components work with real dependencies, including the outbox and inbox path. |
| 0 | Architecture | Project and module dependency boundaries hold. |
| 0 | Contract | Generated OpenAPI and the frontend client stay aligned, and breaking changes are detected. |
| 0 | End-to-end smoke | A browser can load the built web status page and switch locale. |
| 0 | Load smoke | The k6 scenario meets its thresholds on the scaffold at the release gate. |
| 3 | Full web-to-API end-to-end | The rendered web application can complete a journey through the BFF and the backend API. |
| 9 | Production-like load | Realistic traffic scenarios meet their defined targets with production-like services. |

Use the [cost and limits snapshot](cost-and-limits.md) when sizing rankings, search and production work.
