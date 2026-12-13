# First worker install (frontend #65): diagnosis report

## Outcome

The slow first worker install was reproduced, but the measurements found no defect in the tests, the harness or the preview server. The three hypotheses on the table (preview server warm-up, route interception, service-worker network events) were each tested and refuted. The install cost is about 356 fetch-and-store operations in Chromium, bounded by host CPU. It ran past 30 s only when the local host was oversubscribed by other sessions (load 15 to 35 on 8 cores) and the run was niced by the host gate. On the new GitHub-hosted CI runners, every PWA test finishes in 1.1 to 9.7 s. In line with the brief ("report the data instead of guessing a fix") and the counsel received, no code change was made and no pull request was opened. The branch `bugfix/first-worker-install` was created locally only, never pushed, and removed along with its worktree.

## Method

- Worktree from `origin/develop` (fast-forwarded later to include #79, the GitHub-hosted runner change), ports 4160/4161, with 4162 for a stand-alone preview.
- A temporary probe in `openWithWorker` wrote, per test: page milestones, registration states, and the start and end of every request the service worker made. Each run kept its own `test-results` through `--output <run dir>`, so no trace or probe file was overwritten.
- Each cold run was `pnpm exec playwright test tests/e2e/pwa --project=chromium` through `ak host gate --`. The Playwright web server rebuilds and starts a fresh preview every run.

## Measurements

| Run | Conditions | Result | Install (register to ready) |
|---|---|---|---|
| r1 | idle host, 2 workers | 23 passed | 3.2 to 9.8 s, 36 to 110 req/s |
| r2 | load about 15, 2 workers | 23 passed; first test took 29.3 s | first test 13.9 s at 25 req/s, later tests 7 to 9 s |
| r3 | host 100% busy, niced by the gate after its 30 min wait, 4 workers | 10 of 25 timed out, nearly all early in the run, mostly waiting for activation, two in `goto` or hydration | 12 to 20 req/s, several never finished |

Every test calls `register` about 3.1 s after the load event (the app's quiet pause plus idle wait), and every install fetches 356 entries: 322 JS, 24 CSS, 9 woff2, plus `/offline`.

### Hypotheses tested

1. **Route interception.** A `context.route` set before the install (all three digest-cache tests and "a slow digest page") caps the worker's concurrent requests at 4, against 11 without. An A/B with 4 repeats each under the same load gave a median install of 15.1 s with the route and 14.7 s without. Throughput stayed constant (about 24 req/s) while latency scaled with concurrency, so the system is throughput-bound. Refuted; the spec reorder I had prepared was reverted.
2. **Preview server warm-up** (the issue's reading). A fresh `vite preview` fetched by Node over the same 356 URLs at concurrency 10, at load average 29: 88 req/s on the cold first pass, 110 to 113 warm. The cold pass costs about 1 s. Refuted.
3. **Service-worker network events** (`PW_EXPERIMENTAL_SERVICE_WORKER_NETWORK_EVENTS=1`, set for all PWA tests). This was an alternating A/B, 1 worker, 3 repeats each, at load 20 to 35. Installs took 5.1 to 8.5 s with the flag off and 3.6 to 14.3 s with it on. A paired in-page benchmark (page `fetch` plus `cache.put` of the same 356 URLs, with no service worker) tracked install time, for example 14.3 s against 13.1 s. No consistent effect; refuted.

### CI on GitHub-hosted runners (checked independently)

In runs 49084179678, 49085569380 and 49091761215, all 18 PWA tests per run took 1.1 to 9.7 s. The slowest are the slow-page tests, which include a deliberate 4.5 s delay. About 20 s of headroom remains under the 30 s limit. In CI the first PWA test is not first in its shard: digest-cache is first only when the PWA folder runs alone. The one recent failed run, 49091660480 on `develop`, failed in `tests/e2e/components/overlays.spec.ts:63`, outside this task.

## Cause

There is no single defective component. The first test's budget is the sum of four parts: a slower first page load (5.9 s against 2.5 s under load), the 3 s plus idle registration delay, an install of 356 fetch-and-store operations whose rate depends on host CPU, and the test body. On an oversubscribed host, and especially in a run niced by the gate, that sum crosses 30 s. The earlier local failure (load about 7 on this 8-core machine, alongside other work) fits the same pattern.

## Why no fix

- A warm-up before the first test (a worker fixture or `globalSetup`) would save under 1 s in CI. It would not help r3, where tests that were not first also timed out, and its setup would need its own time allowance.
- Registering the worker from the test to skip the app's delay would stop exercising the app's own registration path.
- Sharing one context to install once would break the clean-cache premise of the "not stored" tests.
- No timeout raise and no retry were made.

## Suggestions (outside this task's scope)

1. **Product: precache size.** `vite.config.ts` precaches every JS, CSS and woff2 file in the build (356 entries) for every first-time visitor. That includes the `/kit` chunks and 63 chunks that each hold one Paraglide message. Reader bandwidth and first-visit cost are the argument for narrowing it, not test time. Offline behaviour would change, so it needs an owner decision.
2. **Workflow: running the suite on a shared host.** The gate runs a held command at low priority after 30 min. For a suite with a wall-clock limit, that turns host load directly into timeouts (r3). Waiting for capacity, or sizing `PLAYWRIGHT_WORKERS` to the available share, fits better.
3. **Keeping `test-results` per run.** I did this with `--output`, without touching `playwright.config.ts`. A durable per-run `outputDir` would need that file's owner. CI already uploads `test-results/` for a failed shard.
4. **Issue #65.** Suggest closing it with this data, and reopening if a PWA test in CI exceeds about 15 s or the precache list grows well past 356.

## Files

No repository files were changed. The temporary probe (`tests/e2e/pwa/install-probe.ts`), the A/B specs and the edit to `support.ts` were removed before the worktree was deleted. Raw run data is in the session scratchpad (`/tmp/claude-1000/s/927953250398/scratchpad/runs/`), which a cleanup may remove.

## Unresolved questions

- Should #65 be closed with this data, or kept open as the tracker for the precache-size product question?
- Does the owner want the precache list narrowed? If so, it needs its own task covering `vite.config.ts` and `src/pwa/sw.ts`, with the offline behaviour decided first.

Status: DONE_WITH_CONCERNS
Summary: The slow first install was reproduced and measured; it comes from host oversubscription acting on a 356-entry precache install, not from a test, harness or server defect, so no fix or PR was made. All three candidate causes were refuted with A/B data, and CI on the GitHub-hosted runners shows every PWA test at 1.1 to 9.7 s.
Concerns/Blockers: The brief expected a PR closing #65. None was opened because there was no defect to fix; the coordinator should decide whether to close #65. The precache-size question needs an owner decision.
