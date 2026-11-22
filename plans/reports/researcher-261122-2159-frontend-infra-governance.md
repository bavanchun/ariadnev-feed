# Research: frontend, infrastructure-as-code and repository governance (state on 2026-11-22)

Every row marked VERIFIED was checked against a live source on 2026-11-22 (npm registry, GitHub API, official docs, Context7, Cloudflare docs search). Rows marked UNVERIFIED come from memory or inference and need a spike or a second look. Versions are the npm `latest` tag or the latest GitHub release.

## Summary

1. TanStack Start is stable: 1.0 was announced on 2026-10-13 and `@tanstack/react-start` is at 1.169.7. It requires Vite 8 and Node 22.12 or later, and Cloudflare Workers is an official target through `@cloudflare/vite-plugin`.
2. GitHub Free does not enforce anything on private repositories of a personal account. Rulesets, protected branches, CODEOWNERS, auto-merge and environments in private repositories all require GitHub Pro. This is the most important finding for governance.
3. Terraform is under BSL 1.1 and fails the licence rule. OpenTofu 1.13.9 (MPL-2.0) passes, and both required providers are published in the OpenTofu registry.
4. TypeScript 7.0 (the Go port) is the npm `latest` and ships without a programmatic API. typescript-eslint does not support it, which pushes linting towards Biome 2.6.
5. Two of the three OpenAPI generators have slowed down: `@hey-api/openapi-ts` has had no stable release since 2026-06-22 and `openapi-typescript` none since 2026-02-11. Orval 8 is the actively released option.
6. PWA support has no first-party TanStack Start integration. It needs a post-build service-worker step and a spike.
7. Many popular fonts have no Vietnamese subset on Google Fonts (Sora, Figtree, Outfit, DM Sans, Instrument Sans, Urbanist, Rubik, Fira Code). The candidate list below only contains families whose metadata lists `vietnamese`.

## 1. TanStack Start on Cloudflare Workers

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| @tanstack/react-start | 1.169.7 (2026-11-19); peers `vite >=8`, `react >=18 or >=19`; Node >=22.12 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/@tanstack/react-start |
| Stability | "TanStack Start 1.0 is Stable", 2026-10-13; RSC is experimental | n/a | VERIFIED 2026-11-22 | https://tanstack.com/blog/tanstack-start-1-0 |
| Security fix | CVE-2026-102989 (reflected XSS in server-function responses), fixed in 1.168.60 | n/a | VERIFIED 2026-11-22 | https://tanstack.com/blog/tanstack-start-security-update-cve-2026-102989 |
| @tanstack/react-router | 1.170.46 (2026-10-22) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/@tanstack/react-router |
| react / react-dom | 19.3.1 (2026-10-14) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/react |
| vite | 8.3.8 (2026-11-11) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/vite |
| @cloudflare/vite-plugin | 1.70.1 (2026-11-19); 2.0.0-rc.3 on the `rc` tag | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/@cloudflare/vite-plugin |
| wrangler / create-cloudflare | 4.166.0 / 2.75.0 (2026-11-20) | MIT OR Apache-2.0 | VERIFIED 2026-11-22 | https://registry.npmjs.org/wrangler |
| Workers framework guide | Last updated 2026-11-05 | n/a | VERIFIED 2026-11-22 | https://developers.cloudflare.com/workers/framework-guides/web-apps/tanstack-start/ |

- Scaffold with `pnpm create cloudflare@latest <name> --framework=tanstack-start`. For an existing app, add `cloudflare({ viteEnvironment: { name: "ssr" } })` before `tanstackStart()` in `vite.config.ts` and set `main` to `@tanstack/react-start/server-entry` in `wrangler.jsonc`. (VERIFIED)
- BFF building blocks: `createServerFn().middleware([...]).handler(...)` for RPC, and `createFileRoute(path)({ server: { middleware, handlers: { GET, POST } } })` for server routes. (VERIFIED, Context7)
- Cookies: `getCookie`, `setCookie`, `deleteCookie` from `@tanstack/react-start/server`. The docs recommend a `__Host-` prefixed cookie with `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, and warn against `setResponseHeader('Set-Cookie', ...)` because it replaces other cookies. An iron-session 9.1.0 (MIT) adapter is documented. (VERIFIED)
- Bindings are read with `import { env } from "cloudflare:workers"` in server code. (VERIFIED)
- Limitations on Workers (VERIFIED unless noted): Rsbuild builds are not supported; a named environment must be selected at build time with `CLOUDFLARE_ENV`, not with `wrangler deploy --env`; CI builds need `CLOUDFLARE_INCLUDE_PROCESS_ENV=true` to see variables; prerendering uses local bindings; with pnpm 10 or later add `allowBuilds: { esbuild: true, workerd: true }` to `pnpm-workspace.yaml`. The two official guides disagree on `nodejs_compat` (the TanStack hosting guide lists it, the Cloudflare migration prompt says not to add it). Workers Free CPU and bundle-size limits were not checked (UNVERIFIED).

Recommendation: pin `@tanstack/*` packages to one exact version at or above 1.169.7, use Vite 8 and the 1.x Cloudflare Vite plugin, and keep all token handling in server functions and server routes.

## 2. Tailwind CSS v4 and shadcn/ui

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| tailwindcss / @tailwindcss/vite | 4.3.5 (2026-11-06); Vite 5 to 8 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/tailwindcss |
| shadcn (CLI) | 4.23.0 (2026-10-27) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/shadcn |
| radix-ui / @base-ui/react | 1.8.1 / 1.9.0 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/radix-ui |
| tw-animate-css | 1.4.0 (2025-09-24) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/tw-animate-css |
| lucide-react | 1.77.0 | ISC | VERIFIED 2026-11-22 | https://registry.npmjs.org/lucide-react |

- Init flow: `pnpm dlx shadcn@latest init -t start` for a new project, or plain `init` inside an existing TanStack Start project. `--base` accepts `base`, `radix` or `aria`; `--preset`, `--monorepo` and `--rtl` also exist. (VERIFIED, https://ui.shadcn.com/docs/cli and https://ui.shadcn.com/docs/installation/tanstack)
- Tokens are CSS-first: `@import "tailwindcss"`, semantic variables in `:root` and `.dark` (oklch values), and an `@theme inline` block that maps them to utilities (`--color-primary: var(--primary)`). No `tailwind.config` file is needed. Custom tokens follow the same three steps. (VERIFIED, https://ui.shadcn.com/docs/theming, https://tailwindcss.com/docs/theme)
- Dark mode: `@custom-variant dark (&:where(.dark, .dark *))`, or a `data-theme` attribute variant. Tailwind documents an inline head script for a light/dark/system toggle and notes the preference can also be stored server-side and rendered on the server. (VERIFIED, https://tailwindcss.com/docs/dark-mode)

Recommendation: because scaffolding comes from `create-cloudflare`, run `shadcn init` on the existing project, define the cyan-accent tokens in `:root` and `.dark`, and store the theme in a cookie read during SSR so the first paint has the right class.

## 3. OpenAPI to TypeScript client

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| orval | 8.49.0 (2026-11-22); Node >=22.18; fetch, React Query, Zod, MSW, Hono outputs | MIT | VERIFIED 2026-11-22 | https://github.com/orval-labs/orval |
| openapi-typescript | 7.13.0 (2026-02-11); docs state OpenAPI 3.0 and 3.1; peer `typescript ^5.x` | MIT | VERIFIED 2026-11-22 | https://openapi-ts.dev/introduction |
| openapi-fetch / openapi-react-query | 0.17.0 / 0.5.4 (2026-02-11) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/openapi-fetch |
| @hey-api/openapi-ts | 0.99.0 (2026-06-22); "in initial development", pin exact; last commit 2026-09-30 | MIT | VERIFIED 2026-11-22 | https://github.com/hey-api/hey-api |

- OpenAPI 3.2: openapi-typescript has open issues asking for it (#2577, #2683). Orval closed "support HTTP QUERY operations" in July 2026, which is a 3.2 feature, but full 3.2 coverage is UNVERIFIED for all three tools.
- openapi-typescript depends on the TypeScript compiler API and its peer range stops at 5.x, which conflicts with TypeScript 7 (see section 4). Orval has no `typescript` dependency. (VERIFIED from package manifests)

Recommendation: use Orval 8 pinned to an exact version, generating the `fetch` client and Zod schemas only. In a BFF the browser never calls the backend, so generated React Query hooks are not useful; wrap server functions in hand-written `queryOptions` instead. Keep openapi-typescript plus openapi-fetch as the fallback if Orval output proves too heavy. Have the backend emit OpenAPI 3.1 until 3.2 support is confirmed.

## 4. Tooling

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| @biomejs/biome | 2.6.8 (2026-11-15) | MIT OR Apache-2.0 | VERIFIED 2026-11-22 | https://biomejs.dev/blog/ |
| eslint / typescript-eslint / prettier | 10.15.0 / 8.73.0 / 3.10.1 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/typescript-eslint |
| typescript | 7.0.2 (2026-07-08, Go port); 7.1 in beta; 6.0.2 available as `@typescript/typescript6` | Apache-2.0 | VERIFIED 2026-11-22 | https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/ |
| oxlint / oxlint-tsgolint | 1.94.0 / 7.0.2008 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/oxlint |
| vitest | 5.1.1 (5.0 on 2026-09-03); Vite 6.4 to 8; Node 22.12, 24 or 26 | MIT | VERIFIED 2026-11-22 | https://vitest.dev/blog/ |
| @playwright/test | 1.65.1 (2026-11-13) | Apache-2.0 | VERIFIED 2026-11-22 | https://registry.npmjs.org/@playwright/test |
| pnpm | 12.21.0 on npm `latest`; the blog lists 12.23.0 dated 2026-11-22; 12.0.0 was released on 26 August | MIT | VERIFIED 2026-11-22 | https://pnpm.io/blog |

- TypeScript 7.0 has no programmatic API; the team expects a new one in 7.1. New defaults include `strict: true` and `types: []`, and `baseUrl` plus old `moduleResolution` values are hard errors. Tools that import `typescript` should get 6.0 through an npm alias. (VERIFIED)
- typescript-eslint's peer range is `typescript >=4.8.4 <6.1.0`; the TS 7 request was closed as a duplicate of the open tracker #10940. (VERIFIED)
- Biome's `types` domain does type-aware linting with its own inference engine, but `noFloatingPromises` and `noMisusedPromises` are still nursery rules that must be enabled individually. Biome 2.6 added Markdown, YAML and SCSS support and better Tailwind integration. (VERIFIED, https://biomejs.dev/linter/domains/)
- pnpm 12 fails on unrecognised `pnpm-workspace.yaml` settings when the project pins a pnpm version, and added `pnpm catalog migrate` in 12.23. The local pnpm 12.8 is behind. Catalog semantics in 12 were not re-read (UNVERIFIED).

Recommendation: Biome 2.6 for lint and format with the `react`, `project` and `types` domains, `tsc` from TypeScript 7 for type checking, Vitest 5 and Playwright 1.65. Add the `@typescript/typescript6` alias only if a build tool needs the compiler API.

## 5. i18n with SSR

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| @inlang/paraglide-js | 3.2.2 (2026-11-10) | MIT | VERIFIED 2026-11-22 | https://paraglidejs.com/tanstack-start |
| use-intl | 4.15.1 (2026-11-12) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/use-intl |
| i18next / react-i18next | 27.2.4 / 18.0.3; Node >=22 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/i18next |

Paraglide has a dedicated TanStack Start guide: a Vite plugin, `paraglideMiddleware` wrapped around the handler in `server.ts`, router `rewrite` with `deLocalizeUrl` and `localizeUrl`, and a strategy list of `url`, `cookie`, `preferredLanguage`, `baseLocale` (VERIFIED). The TanStack docs page for i18n was not found at the expected URL, so an official TanStack recommendation is UNVERIFIED, as is Paraglide's behaviour on Workers (it may need `nodejs_compat` for AsyncLocalStorage).

Recommendation: Paraglide JS 3, because messages compile to typed, tree-shakable functions and missing keys become type errors that CI can catch. Use use-intl only if ICU-heavy runtime formatting is needed.

## 6. PWA

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| vite-plugin-pwa | 2.0.0 (2026-10-03); Vite 3 to 8; workbox ^7.4.1 | MIT | VERIFIED 2026-11-22 | https://vite-pwa-org.netlify.app/frameworks/ |
| serwist, @serwist/vite, @serwist/build, @serwist/cli | 9.5.15 (2026-11-17) | MIT | VERIFIED 2026-11-22 | https://serwist.pages.dev/docs/vite |
| workbox-build | 7.4.1 (2026-05-04) | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/workbox-build |

Neither vite-plugin-pwa nor `@serwist/vite` documents TanStack Start (VERIFIED). Community threads report that vite-plugin-pwa's service-worker build step does not run in Start production builds (UNVERIFIED, search results only).

Recommendation: write the web manifest by hand, author the service worker with Serwist, and inject the precache manifest after `vite build` with `@serwist/cli` or `@serwist/build` against the client asset directory. Do not cache authenticated BFF responses. Treat this as a spike before committing to it.

## 7. Bento grid drag-and-drop, motion and view transitions

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| react-grid-layout | 2.3.0 (2026-10-05); TypeScript rewrite, hooks, React 18+ | MIT | VERIFIED 2026-11-22 | https://github.com/react-grid-layout/react-grid-layout |
| @dnd-kit/react (new line) | 0.5.3 (2026-10-31), pre-1.0; React 18 or 19 | MIT | VERIFIED 2026-11-22 | https://dndkit.com/react/quickstart |
| @dnd-kit/core (legacy) | 6.3.1, last published 2024-12-05 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/@dnd-kit/core |
| gridstack | 14.1.1 (2026-11-17); the website still shows 10.3.1 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/gridstack |
| motion | 14.14.0 (2026-11-13); import from `motion/react`; React 18 or 19 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/motion |
| TanStack Router view transitions | `viewTransition: true \| { types }` on navigation, and `defaultViewTransition` on the router | MIT | VERIFIED 2026-11-22 | https://tanstack.com/router/latest/docs/api/router/ViewTransitionOptionsType |

- react-grid-layout 2 provides drag, resize, responsive breakpoints, pluggable compaction and serialisable layouts. Its README does not mention keyboard support (VERIFIED absence in README).
- dnd-kit's new packages include a `KeyboardSensor` and a single `PointerSensor`, but offer no resize or grid packing. `swapy` is GPL-3.0 and `@atlaskit/pragmatic-drag-and-drop` 4.0.0 is Apache-2.0 (VERIFIED).
- Motion+ is a paid add-on of examples; the `motion` library itself is MIT (VERIFIED).

Recommendation: react-grid-layout 2 for the dashboard grid, with custom keyboard move and resize controls added for accessibility, Motion for component animation, and router view transitions for page changes.

## 8. Fonts with Vietnamese support

All rows are from Google Fonts metadata, which marks each family as open source and lists the `vietnamese` subset (VERIFIED 2026-11-22, https://fonts.google.com/metadata/fonts). The exact licence per family is expected to be OFL-1.1 but was not opened individually (UNVERIFIED). The "over-used" column is a judgement based on the popularity rank and current AI-generated UI habits.

| Family | Role | Variable axes | Popularity rank | Over-used? |
|---|---|---|---|---|
| Be Vietnam Pro | UI sans (designed for Vietnamese) | none on Google Fonts, 18 static styles | 169 | No |
| Plus Jakarta Sans | UI sans | wght | 33 | Moderately |
| Onest | UI sans | wght | 177 | No |
| Hanken Grotesk | UI sans | wght | 144 | No |
| Mona Sans | UI sans or display | wdth, wght | 173 | No |
| Bricolage Grotesque | Display | opsz, wdth, wght | 21 | Becoming common |
| Unbounded | Display | wght | 165 | No |
| Big Shoulders | Display (condensed) | opsz, wght | 515 | No |
| JetBrains Mono | Mono | wght | 16 | Yes |
| Google Sans Code | Mono | MONO, wght | 256 | No |
| Geist Mono | Mono | wght | 126 | Yes, in AI-built UIs |
| IBM Plex Mono | Mono | none, 14 static styles | 69 | Moderately |

Over-used families that do support Vietnamese: Inter (rank 5), Manrope (10), Geist (94, the shadcn default look) and Space Grotesk (59).

Recommendation: shortlist Be Vietnam Pro or Onest for UI text, Bricolage Grotesque or Mona Sans for display, and Google Sans Code for mono, then compare stacked diacritics (ễ, ậ, ữ) in the HTML prototypes. Self-host the files with the `vietnamese` subset.

## 9. Infrastructure as code

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| Terraform | 1.17.2 (2026-11-11) | BSL 1.1, licensor IBM, change licence MPL 2.0 after four years | VERIFIED 2026-11-22 | https://raw.githubusercontent.com/hashicorp/terraform/main/LICENSE |
| OpenTofu | 1.13.9 (2026-11-05); 1.13.0 on 2026-09-29 | MPL-2.0 | VERIFIED 2026-11-22 | https://github.com/opentofu/opentofu |
| cloudflare/cloudflare provider | 5.29.0 (2026-11-11), also in the OpenTofu registry | Apache-2.0 | VERIFIED 2026-11-22 | https://github.com/cloudflare/terraform-provider-cloudflare |
| integrations/github provider | 6.13.0 (2026-07-08), also in the OpenTofu registry | MIT (UNVERIFIED) | VERIFIED version 2026-11-22 | https://registry.opentofu.org/v1/providers/integrations/github/versions |
| opentofu/setup-opentofu action | v2.0.2 (2026-06-29) | not checked | VERIFIED version 2026-11-22 | https://github.com/opentofu/setup-opentofu |

- The Cloudflare provider README says it "generally follows" SemVer and that minor releases may contain breaking changes, and gives no general-availability statement for v5 (VERIFIED). Coverage quality for Workers, DNS, R2 and rulesets resources was not tested (UNVERIFIED).
- Remote state at no cost: the S3 backend pointed at R2 with `region = "auto"`, the `skip_*` flags, `use_path_style = true` and `endpoints = { s3 = "https://<account>.r2.cloudflarestorage.com" }` (VERIFIED, https://developers.cloudflare.com/terraform/advanced-topics/remote-backend/).
- Locking: OpenTofu's `use_lockfile = true` uses `If-None-Match` conditional writes, and R2 documents atomic `If-None-Match: *` on `PutObject` (both VERIFIED separately). No official statement confirms the combination, so test lock contention once (UNVERIFIED end to end).
- OpenTofu supports client-side state and plan encryption (`pbkdf2` key provider with `aes_gcm`), which Terraform does not (VERIFIED, https://opentofu.org/docs/language/state/encryption/).

Recommendation: OpenTofu 1.13 with exact provider pins (`cloudflare = 5.29.0`, `github = 6.13.0`), state in an R2 bucket with `use_lockfile` and state encryption. Managing GitHub rulesets through the provider only works once the account is on Pro (see section 10).

## 10. GitHub personal account with private repositories

| Capability in a private repository | GitHub Free (personal) | GitHub Pro | Status (date) | Source |
|---|---|---|---|---|
| Repository rulesets | Not available | Available | VERIFIED 2026-11-22 | https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets |
| Protected branches, required status checks, required PR reviews | Not available | Available | VERIFIED 2026-11-22 | https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches |
| CODEOWNERS | Not available | Available | VERIFIED 2026-11-22 | https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners |
| Auto-merge | Not available | Available | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/auto-merge.md` |
| Environments, environment secrets, deployment branch rules | Not available | Available; required reviewers and wait timers stay public-only | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/environments.md` |
| Push rulesets | Not available | Not available (Team only) | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/repo-rules.md` |
| Merge queue | Not available | Not available (organisations only) | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/merge-queue.md` |
| Secret scanning and push protection | Not available for user-owned private repositories; push protection for users is on by default for public repositories only | Same as Free | VERIFIED 2026-11-22 | https://docs.github.com/en/code-security/secret-scanning/introduction/about-secret-scanning |
| Code scanning, dependency review | Not available | Not available | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/code-scanning.md` |
| Dependabot alerts | Available | Available | VERIFIED 2026-11-22 | github/docs `data/reusables/gated-features/dependabot-alerts.md` |
| Actions included usage per month | US$12 of compute, about 2,000 Linux 2-core minutes; 500 MB artifacts; 10 GB cache per repository | US$18, about 3,000 minutes; 1 GB artifacts | VERIFIED 2026-11-22 | https://docs.github.com/en/billing/concepts/product-billing/github-actions |
| Packages storage | 500 MB | 2 GB | VERIFIED 2026-11-22 | https://docs.github.com/en/get-started/learning-about-github/githubs-plans |

- Runner rates: Linux 1-core US$0.002 per minute, Linux 2-core US$0.006, Windows 2-core US$0.010, macOS US$0.062. Self-hosted runners and standard runners on public repositories are free. On 1-core Linux runners the Free allowance stretches to about 6,000 minutes. (VERIFIED)
- Reusable workflows and actions can be shared from one private repository to the other private repositories of the same user through Settings, Actions, General, Access, "Accessible from repositories owned by the user". The page does not gate this by plan. (VERIFIED)
- Path filters: a required check whose workflow is skipped by `paths`, branch or commit-message filtering stays "Pending" and blocks the merge. A job skipped by an `if` condition counts as passing. A check must have succeeded in the last seven days to be selectable as required. (VERIFIED, https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks)
- Pull request authors cannot approve their own pull requests (VERIFIED), so "one required approval" cannot be met when the owner account opens every PR. Agents would need a separate machine account or GitHub App identity for that rule to be usable.
- The GitHub Pro price was not shown on the pricing page (US$4 per month is from memory, UNVERIFIED). A Free organisation has the same private-repository limits; Team is US$4 per user per month (VERIFIED, https://github.com/pricing).

Recommendation: buy GitHub Pro for the one account. It is the only way to make GitHub itself block direct pushes to `main` and `develop`, require CI, and enforce CODEOWNERS on private repositories. Without Pro, enforcement is limited to local hooks, agent hooks and advisory CI. Either way, add gitleaks 8.30.1 (MIT) locally and in CI because GitHub secret scanning does not cover these repositories, and make required workflows always run with job-level path conditions (for example `dorny/paths-filter` v4.0.3).

## 11. GitFlow automation

| Item | Current version | Licence | Status (date) | Source |
|---|---|---|---|---|
| lefthook | 2.2.2 (2026-10-13); single Go binary; npm, Homebrew, mise and other installs; `remotes` for shared config | MIT | VERIFIED 2026-11-22 | https://lefthook.dev/ |
| husky | 9.1.7 (2024-11-18), Node only | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/husky |
| @commitlint/cli and config-conventional | 21.2.4 (2026-10-18); Node >=22.12 | MIT | VERIFIED 2026-11-22 | https://registry.npmjs.org/@commitlint/cli |
| amannn/action-semantic-pull-request | v6.1.3 (2026-11-20) | not checked | VERIFIED version 2026-11-22 | https://github.com/amannn/action-semantic-pull-request |
| GitVersion and gittools/actions | 7.0.1 (2026-11-20) and v5.0.0 (2026-11-18) | MIT | VERIFIED 2026-11-22 | https://github.com/GitTools/GitVersion |
| git-cliff | 2.14.2 (2026-09-18) | MIT OR Apache-2.0 | VERIFIED 2026-11-22 | https://github.com/orhun/git-cliff |
| release-please and its action | 17.11.2 and v5.0.0 | Apache-2.0 | VERIFIED 2026-11-22 | https://github.com/googleapis/release-please |

- lefthook works the same in the .NET, frontend and infra repositories and does not need Node at hook time; husky has had no release for two years.
- The release-please customisation docs do not mention GitFlow, `develop` or hotfix branches (VERIFIED absence). GitVersion's built-in GitFlow workflow template name (`GitFlow/v1`) was not re-read in the 7.0 docs (UNVERIFIED).
- Branch-name restriction rules in rulesets may be limited to Enterprise (UNVERIFIED), so enforce names in a lefthook `pre-push` hook and in a CI job that tests `github.head_ref` against the allowed pattern.

Recommendation: lefthook plus commitlint in every repository (one shared config pulled through lefthook `remotes` from the workspace repo), a CI job for commit messages, PR titles and branch names, GitVersion for version numbers under GitFlow, and git-cliff for changelogs. Avoid release-please, which assumes trunk-based releases.

## 12. Agent rule files

| Item | Current state | Status (date) | Source |
|---|---|---|---|
| AGENTS.md convention | Plain Markdown; the nearest file to the edited file wins; stewarded by the Agentic AI Foundation under the Linux Foundation | VERIFIED 2026-11-22 | https://agents.md/ |
| Tools listed as reading it | Codex, Cursor, GitHub Copilot coding agent, Gemini CLI, Jules, Aider, Zed, Windsurf, Devin, Amp, opencode, Junie, VS Code and others; Claude Code is not on the list | VERIFIED 2026-11-22 | https://agents.md/ |
| Claude Code | Reads `AGENTS.md` natively from v2.1.277 when no `CLAUDE.md` exists. If both exist it reads only `CLAUDE.md` unless that file imports `@AGENTS.md` | VERIFIED 2026-11-22 | https://code.claude.com/docs/en/memory |
| CLAUDE.md imports | `@path/to/file`, relative to the importing file, maximum depth four hops; target under 200 lines per file; `.claude/rules/*.md` with `paths:` frontmatter for scoped rules | VERIFIED 2026-11-22 | https://code.claude.com/docs/en/memory |
| Codex | Concatenates one file per directory from the Git root down to the working directory; `AGENTS.override.md` takes priority; 32 KiB default limit | VERIFIED 2026-11-22 | https://learn.chatgpt.com/docs/agent-configuration/agents-md |
| Claude Code hooks | `PreToolUse` can block with exit code 2 or a JSON `permissionDecision: "deny"`; configured in a committed `.claude/settings.json`; `permissions.deny` rules complement hooks | VERIFIED 2026-11-22 | https://code.claude.com/docs/en/hooks-guide |

Recommendation: one canonical `AGENTS.md` per repository under 200 lines, and a `CLAUDE.md` whose first line is `@AGENTS.md` followed only by Claude-specific notes. Imports cannot cross repositories, so generate the shared section from the workspace repo with a sync script and fail CI on drift. Treat rule files as guidance and put every hard rule into a mechanism: lefthook, CI checks, Claude Code `PreToolUse` hooks and deny rules, a PR template checklist, and (on Pro) rulesets.

## 13. Dependency updates and supply chain

| Item | Current version | Licence or cost | Status (date) | Source |
|---|---|---|---|---|
| Renovate | 44.257.9 (2026-11-21) | AGPL-3.0-only | VERIFIED 2026-11-22 | https://docs.renovatebot.com/ |
| Mend-hosted Renovate app, Community Cloud | Free for public and private repositories; one concurrent job; scheduled every four hours | Hosted service | VERIFIED 2026-11-22 | https://docs.renovatebot.com/mend-hosted/overview/ |
| renovatebot/github-action (self-hosted) | v46.3.14 (2026-11-16) | Uses Actions minutes | VERIFIED version 2026-11-22 | https://github.com/renovatebot/github-action |
| Dependabot ecosystems | NuGet, pnpm v7 to v12, `opentofu` (version updates only), Terraform up to 1.15.x, GitHub Actions, .NET SDK; private repositories supported | Built into GitHub | VERIFIED 2026-11-22 | https://docs.github.com/en/code-security/dependabot/ecosystems-supported-by-dependabot/supported-ecosystems-and-repositories |
| zizmor / actionlint | 1.32.0 / 1.7.12 | MIT / not checked | VERIFIED version 2026-11-22 | https://github.com/zizmorcore/zizmor |

- Renovate has managers for `nuget`, `npm` (pnpm), `terraform` (matches `*.tf` and `*.tofu`) and `github-actions`. It uses the Terraform registry unless `registryUrls` is set to `https://registry.opentofu.org` for the provider and module datasources. (VERIFIED) pnpm catalog support and the `helpers:pinGitHubActionDigests` preset were not re-read (UNVERIFIED).
- Dependabot caveat: a pnpm 12 project that pins its pnpm version writes a two-document lockfile that the dependency graph cannot read, so alerts and security updates are not created for it. (VERIFIED)
- GitHub recommends pinning actions to a full-length commit SHA, offers a repository setting "Require actions to be pinned to a full-length commit SHA", and notes Dependabot does not raise alerts for SHA-pinned actions. The same page mentions a workflow lockfile that supersedes SHA pinning where adopted. (VERIFIED, https://docs.github.com/en/actions/reference/security/secure-use)

Recommendation: Renovate through the free Mend app with one shared preset in the workspace repo, covering NuGet, pnpm, OpenTofu and SHA-pinned actions, with a minimum release age. Keep Dependabot alerts switched on, turn on the SHA-pinning repository setting, and run zizmor on workflows in CI.

## Unresolved questions

1. Will the owner pay for GitHub Pro? Without it, no rule is enforced by GitHub on the private repositories, and the governance design changes substantially.
2. Does the full toolchain (TanStack Start router generation, shadcn CLI, Paraglide, Orval, Vitest) run cleanly with TypeScript 7.0.2, or is the `@typescript/typescript6` alias needed? This needs a scaffold spike.
3. Does OpenTofu `use_lockfile` work against R2 in practice? Both halves are documented; the combination needs one manual test.
4. Which service-worker build path works with TanStack Start's client output on Workers (Serwist CLI or `workbox-build`)? This needs a spike.
5. Should `nodejs_compat` be enabled? The two official guides disagree, and Paraglide's server middleware may depend on it.
6. Does the backend emit OpenAPI 3.1 or 3.2, and does Orval 8 handle the chosen version fully?
7. Will agents open pull requests under the owner's identity or a separate machine account? Only the second option makes "required approval" rules usable.
8. Is the hey-api slowdown temporary? If a stable release resumes, its TanStack Query and Zod plugins would be worth a second comparison.
9. Does react-grid-layout 2 need a wrapper for keyboard and screen-reader operation, and how much work is that?
10. The Workers Free plan limits (CPU time per request, bundle size) for an SSR application were not checked.
