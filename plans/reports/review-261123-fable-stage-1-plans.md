# Review: Stage 1 plans (backend first slice, frontend web from prototype)

Date: 2026-11-23. Reviewer: senior plan reviewer (Claude Fable 5.2), one session, no subagents. Scope: `plans/261123-1302-backend-first-slice-and-github-sign-in/` and `plans/261123-1302-frontend-web-from-prototype/`. Only files in those two directories and this report were written. No code repo was touched and nothing was committed.

## Verdict

| Plan | Verdict | In one line |
|---|---|---|
| Backend first slice and GitHub sign-in | **READY_AFTER_FIXES_APPLIED** | Sound design; it had a contract-rename it could not perform, an ADR number collision with the other plan, two fetch and sign-in security gaps, and no release or policy re-sync phase. All fixed. Now 12 phases, 15.5 days. |
| Frontend web from the Depth v2 prototype | **READY_AFTER_FIXES_APPLIED** | Strong structure; it had one functional bug (Motion layout animation would not run), a fidelity check too weak to guarantee "never worse", a duplicated button style across parallel phases, and BFF security gaps. All fixed. Now 21 phases, 29.5 days. |

Both plans pass `ak plan validate` after the edits. Every file is under 800 lines (largest: frontend `plan.md`, 318).

## What was checked, and how

- **Rules.** Both plans read against `AGENTS.md`, all thirteen files in `docs/rules/`, and ADRs 0004, 0011, 0014, 0015, 0019.
- **Code facts.** Backend `Program.cs`, `PlatformServices.cs`, `RootEndpoint.cs`, the AppHost, the Ingestion host, `ci.yml` and `Directory.Packages.props`; frontend `package.json`, `biome.json`, `wrangler.jsonc` and `ci.yml`. Read only.
- **Registry.** All 25 frontend pins exist on npm with the licence the plan states (checked with `npm view`). `@tanstack/react-query` 5.108.3 and `lucide-react` 1.78.0 are newer and were inside the release-age gate that day, as the plan said. On NuGet, OpenIddict 7.9.0 is still the newest 7.x, and `11.0.0` of the .NET runtime-aligned packages now exists.
- **GitHub.** The default branch of all four repos is `develop`; backend issues #8, #9, #10 and #12 are open.
- **RSS source.** Six candidate feeds fetched and their licence statements read.

Not verified by me, and left as explicit first steps or tests in the plans: that OpenIddict serves an issuer under `/v1/`, accepts GitHub provider endpoint overrides, and accepts an expired ID token as `id_token_hint`; the exact Renovate preset syntax and option names; the TanStack Router option names for view transitions and preloading; and my statement that Motion's layout animation needs `domMax` (from memory of the Motion docs; phase 4 tells the worker to confirm it first).

## Decision D5: the first RSS source

**web.dev Blog**, feed `https://web.dev/static/blog/feed.xml`, site `https://web.dev/blog/`, language `en`, polled every 60 minutes, excerpt permitted up to 500 characters.

- **Terms.** Every article page states "the content of this page is licensed under the Creative Commons Attribution 4.0 License"; Google's Developers Site Policies confirm reuse with attribution. That permits storing and showing title, link, date and an excerpt. Attribution is the source name plus the link to the original page.
- **Feed.** An explicit RSS 2.0 feed: 10 items, about 5 KB, `guid` on every item, and a one-sentence plain-text summary written by the publisher, so the excerpt is their own summary rather than something we cut from an article. The server sends `Last-Modified`, so polite conditional requests work.
- **Relevance.** Web platform news for developers, a few posts a month.
- **Rejected.** Go Blog (also CC BY 4.0, but a 363 KB full-content feed and a narrower audience); Kubernetes Blog (CC BY 4.0, 1.1 MB feed); Rust Blog (I could not confirm a licence statement on the site); GitHub, Microsoft and Cloudflare blogs (no clear reuse terms, so they would be metadata and link only).

The plan now requires every source entry to carry `licence`, `termsUrl` and `approvedOn`, and start-up fails without them.

## Changes applied: backend plan

| File | What changed | Why |
|---|---|---|
| `plan.md` | New "Decisions from the project lead" and "Execution roles" sections; prerequisites split into three owner-only actions and items the project lead handles; phases 11 and 12 added; ADR numbers reserved (0025 to 0027); cross-plan rule for shared workspace docs; handshake updated; risks rewritten; open questions closed | D3 to D8; the two plans collided on ADR 0022 and 0023 and on five workspace files |
| `phase-01` | No package added (the fake-clock package option removed); explicit rule for not touching `PlatformServices.cs`; broker `x-death` headers dropped when republishing to the retry queue | Phase 3 owns that file in the same parallel group; a stale death history can confuse the broker's cycle detection |
| `phase-02` | The root component keeps the name `Resource`; the rename moves to phase 8 | A component is renamed through `OpenApiOptions` in `Program.cs`, which this phase is forbidden to edit, so the phase could not do what it said |
| `phase-04` | The migrator builds contexts itself and never resolves them from the service provider; no retrying execution strategy; the CI agreement is recorded instead of asked for | The Ingestion host migrates the Identity schema without loading that module; D3 |
| `phase-05` | Address guard on the fetcher (loopback, private and link-local refused on every redirect hop); size limit counted on decompressed bytes; `licence` and `termsUrl` fields; pin stays on `10.0.x` | A source's server chooses where a redirect goes, which is a path into the private network; a small compressed body could expand past the limit |
| `phase-06` | No GitHub scope requested; return URL must be exactly the authorize path; end session only with a valid ID token hint, and an expired one is accepted; development sign-in (the GitHub stand-in behind an AppHost switch, with a start-up guard); effort 3 days with a checkpoint | Least privilege; open-redirect and forced-logout hardening; a BFF session outlives the 15-minute ID token; decision on C7 |
| `phase-07` | The approved source is written in with its checked facts; nothing waits for the owner | D5 |
| `phase-08` | Component rename stated with its effect on the frontend's generated names; two risks added | Contract clarity |
| `phase-09` | ADR 0025 written here with the rule change; .NET packages capped below `11.0.0`; three-day release age; merges need the owner's agreement; configuration must be on `develop` before the app is installed | DOC-03; ADR 0005; GIT-05 was missing; without the configuration Renovate opens an onboarding PR on a `renovate/configure` branch, which CORE-02 rejects |
| `phase-10` | ADRs 0026 and 0027; roadmap status added; evidence runs on the development sign-in first, the owner's real sign-in last; depends on phase 11 | D7; the roadmap was never updated for Stage 1A |
| `phase-11` (new) | Policy bundle re-sync in backend and infra | GIT-06 requires it after the font licence change and neither plan owned it |
| `phase-12` (new) | Release `v0.2.0`: gate with k6, changelog, merge commit into `main`, tag, back-merge | D4; TEST-04 |
| `report.md` | Summary of the review appended | Keep the record true |
| All phase files | "Roles and hand-off" section with branch, PR title and "never commit" | D8 |

## Changes applied: frontend plan

| File | What changed | Why |
|---|---|---|
| `plan.md` | Decisions table (font licence, Biome scope, session store and lifetime, development sign-in, admin access, the two unverified integrations, icons, `/kit`, fidelity review, landing previews, release); "Execution roles"; "Design guardrails"; prerequisites split; handshake updated; three-check fidelity; two motion rows and a motion-spec check; phase 21; risks rewritten | D1, D2, D4, D7, D8 and the open items the lead delegated |
| `phase-01` | Excludes `prototypes` as a whole; no wait for an approval | D2 |
| `phase-02` | Third ADR (0024, OFL-1.1 for font packages); CORE-01 row updated with the allow list; decisions written as accepted; `POLICY_SHA` handed to the backend plan | D1 asks for an ADR; `core.md` must not contradict the allow list |
| `phase-03` | Agreement recorded; backend and infra re-sync pointed at the backend plan | D1 follow-on |
| `phase-04` | `LazyMotion` loads `domMax` asynchronously instead of `domAnimation`; arbitrary-value test; `renovate.json` moved here | Layout animation and drag are not in `domAnimation`, so the tab indicators, appended lists and bento reflow would silently not animate; raw `p-[13px]` classes are how a design drifts from its tokens |
| `phase-05` | Shared button style recipe; comparison also fails on any 32 px cell with more than 25 % mismatch; geometry and computed-style pairs; automatic icon masking; `expectSpecMotion`; redraw list for icons that read differently | See "Fidelity" below |
| `phase-06`, `07`, `08` | Use the shared recipe (phase 7's private `layer-button` removed); geometry pairs and motion-spec checks; skeleton-to-content swap | One button style, not two that drift; nothing ever replaced `layer-button` in the original plan |
| `phase-10` | Effort 2.5 days with a checkpoint; top bar scrolled state; intent preloading; per-route code splitting with a bundle check | The phase was the most overloaded; perceived speed is part of motion quality |
| `phase-11` | Durable Object spike first; D1 fallback; sign-in transaction kept in the store; security headers; `no-store` for any response rendered with a session; 60-second memo for the root and discovery documents | The original fetched the root and discovery on every page view; a signed-in page could be cached |
| `phase-13` | Landing shows labelled static illustrations, never the unavailable message; home preview no longer depends on phase 15 | The public first page must keep the prototype's composition; phase 15 runs in the same parallel group |
| `phase-14`, `16` | URL scheme guard; `prevCursor` always null; member visuals run on the development sign-in | Contract detail; C7 |
| `phase-17` | Admin frames rendered in a kit section and compared in the default suite; 403 for everyone until roles exist | Otherwise eight screens ship that nobody can see or check |
| `phase-18` | Fallback order fixed; offline cache never stores a page rendered for a signed-in user | Decision; privacy |
| `phase-19` | PKCE verifier and nonce stay on the server, the cookie holds a random id, the callback is single-use; the feed continuation value is validated before any upstream fetch; newest ID token stored on refresh; signed-in journey and setup project on the development sign-in; in-memory ETag cache specified | The original put the verifier in a cookie, fetched a URL chosen by the browser, and promised 304 reuse with nowhere to keep the copy |
| `phase-20` | Review by the project lead; cell and geometry results, bundle size and Lighthouse in the report; `docs/rules/security.md` added; real sign-in as the last, owner-only step | D7; SEC-04's enforcement text was never updated |
| `phase-21` (new) | Release `v0.2.0` | D4 |
| `report.md`, `reports/library-selection.md` | Review summary; registry check recorded; OFL-1.1 marked approved; `domMax` note | Keep the record true |
| All phase files | "Roles and hand-off" section | D8 |

## The frontend questions the lead asked

**Does the plan guarantee the product matches the prototype?** Not as written; closer now. It already had a token parity test, no stock Tailwind theme, and same-run pixel comparison. The weakness was the measure: a 0.5 % to 1.5 % mismatch ratio over a whole section lets a wrong button pass, because one control is a tiny share of the image. Each comparison now also fails on any badly mismatched 32 px cell and on differences in box geometry and computed style between paired elements. Icon boxes are masked, so no section needs a looser tolerance for Lucide. What still is not guaranteed: 25 of the 35 routes ship the unavailable state, so their populated designs are neither built nor compared in this stage.

**Does it raise the UX?** Yes. The motion spec is specific and restrained: press feedback, sliding indicators, view transitions with a list-to-detail morph, a strict "never animated" list, and reduced motion handled in three places. I added the skeleton-to-content swap, the top bar's scrolled state, intent preloading, and a check that animations only move compositor-friendly properties at token durations.

**Does it avoid generic output?** The structure does (owned components, tokens only, prototype copy). The new "Design guardrails" section makes it enforceable: no new visual idea, no arbitrary values, copy rules for the new states, and each unavailable screen keeps its own header and frame.

**Are the libraries the best current choices?** Yes, with one caveat. Base UI 1.9, Motion 14, Lucide, TanStack Query, Serwist, `oauth4webapi` and d3 are current and maintained. The caveat is `@dnd-kit/core` 6.3.1, last released in December 2024. I kept it: it is still the most used option with keyboard and screen-reader support built in, its successor `@dnd-kit/react` is at 0.5.3, and the bento engine sits behind a pure layout model, so a swap stays cheap.

## Do the two handshakes agree?

Yes after the edits. Endpoints, schemas, issuer `{api-origin}/v1/`, discovery path, client `ariadnev-feed-web` with `client_secret_basic` and PKCE S256, both redirect URIs, both post-logout URIs, scopes, claims, token lifetimes and error statuses match on both sides. Three things were added to both: the development sign-in, the end-session rule, and the root component's rename. The cookie models do not overlap: the backend's `__Host-ariadnev-signin` lives on the API origin only, the BFF's `__Host-av-session` on the web origin.

## Remaining risks

1. **OpenIddict under `/v1/`.** If it cannot serve an issuer with a path, phase 6 stops and both plans need a new layout. It is tested first.
2. **The signed-in journey runs only locally.** Frontend CI has no backend, so a regression in sign-in can reach `develop` unnoticed until someone runs the journey.
3. **Phase size.** Backend phase 6 (3 days) and frontend phases 4, 5, 10, 15 and 19 are large for one worker session. I added checkpoints rather than splitting them; the orchestrators should expect a second worker on those.
4. **No nonce-based Content-Security-Policy** until Stage 9. Frame, sniffing and referrer headers are set now.
5. **Two unverified integrations** (Durable Objects under `vite preview`, Serwist with TanStack Start), each with a spike and one recorded fallback.
6. **Local browser.** Safari refuses `Secure` cookies on `http://localhost`, so the owner's real sign-in must use Chromium or Firefox.
7. **Renovate install order.** Installing the app on a repo before its `renovate.json` is on `develop` produces an onboarding PR that fails the branch-name check.
8. **Workspace merge order.** Both plans edit the same five workspace docs. The rule is one workspace PR at a time, with the later one refreshing the translation hashes; it depends on the git agent following it.

## Decisions that may be the owner's

None is required to start. Four points for the project lead to confirm, because I resolved them by inference:

1. **GIT-04 and D4.** The rule says an agent never merges into `main`; D4 has the git agent merge the release PRs with a pre-granted agreement. Both release phases follow D4 and name the literal alternative (the owner presses merge on that one PR).
2. **Workflow edits that follow D1.** The policy hash constant and the pinned policy SHA in three repos change because of the approved licence change. I recorded them as covered by D1's approval.
3. **CORE-01 text.** I had phase 2 amend the CORE-01 row to mention OFL-1.1 for font files, so the core rule and the allow list agree. That edits a core rule, under D1's approval.
4. **Fidelity sign-off.** D7 does not list it as owner-only, so the project lead signs off the side-by-side report and the owner is invited to look. The owner designed the prototype; if their sign-off should gate the release, phase 20 needs one line changed.

Also not covered by D4: the workspace and infra repos are not released by either plan and stay on `develop`.
