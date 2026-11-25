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
| 9 | Production readiness | Before opening the product to the public. | The backend runs in production on the owner's machine behind a Cloudflare Tunnel ([ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md)), with verified backups and monitoring, approved IaC is applied, representative load scenarios pass, and qualified legal review is complete. |
| Optional | Reddit, Product Hunt and Lobsters | Written permission from each provider before starting that integration. | Each approved integration works within the provider's written terms. See [ADR 0019](../adr/0019-define-product-scope-and-sources.md). |

## Current stage status

- **Stage 0**: Complete (`2026-11-23`; all four repositories released `v0.1.0`).
- **Stage 1A**: Backend released `v0.2.0` on `main` (`2026-11-24`); one acceptance item open: the frontend contract sync (API-09) — see [slice-evidence.md](../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/slice-evidence.md) and [release-0.2.0.md](../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/release-0.2.0.md).
- **Backend hosting on HP**: live since 2026-11-25 (`v0.3.3`, initial release `v0.3.0`, [ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md), [hosting-evidence.md](../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/hosting-evidence.md)); Stage 9 launch gates (approved IaC, load scenarios, legal review) still open.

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
