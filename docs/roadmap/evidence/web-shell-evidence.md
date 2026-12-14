# Web shell evidence: frontend `v0.2.1` (`bavanchun/ariadnev-feed-frontend`)

- **Recorded:** 2026-12-14 (Asia/Saigon)
- **Stage status:** Stages 1B and 3 are **open**. They close only after the [owner's real sign-in record](#73-owner-sign-in-record) ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)) is received and the closure is approved. No closure approval is recorded here.

## Release

- **Release PR:** [#99](https://github.com/bavanchun/ariadnev-feed-frontend/pull/99) (`release/0.2.1` into `main`, merge commit `30c02951496c7c1d9c33a8f0b802af1076aafb3b`, merged 2026-12-14 10:17).
- **Tag:** `v0.2.1` (annotated tag object `770e26857ac872e8a13f72eb124256836b61d82e`) on `30c0295`.
- **`main` push CI:** [run 49204281407](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49204281407) on `30c0295`, success.
- **Back-merge PR:** [#101](https://github.com/bavanchun/ariadnev-feed-frontend/pull/101) (`main` into `develop`, merge commit `a490d6beef23626149c0e7d12343fbe9ababca62`).
- **Owner agreement to merge into `main`**, quoted in the body of #99 (given 2026-12-14 10:20 Asia/Saigon as written there): "Đồng ý merge frontend release/0.2.1 vào main, gắn tag v0.2.1, merge main về develop; #73 (đăng nhập GitHub thật) vẫn để sau."

## Merged work since `v0.2.0`

| Area | Pull requests |
|---|---|
| Signed-in checks | frontend [#85](https://github.com/bavanchun/ariadnev-feed-frontend/pull/85), [#86](https://github.com/bavanchun/ariadnev-feed-frontend/pull/86), [#89](https://github.com/bavanchun/ariadnev-feed-frontend/pull/89), [#91](https://github.com/bavanchun/ariadnev-feed-frontend/pull/91), [#92](https://github.com/bavanchun/ariadnev-feed-frontend/pull/92); backend [#68](https://github.com/bavanchun/ariadnev-feed-backend/pull/68), [#71](https://github.com/bavanchun/ariadnev-feed-backend/pull/71) |
| Product defects | [#80](https://github.com/bavanchun/ariadnev-feed-frontend/pull/80), [#87](https://github.com/bavanchun/ariadnev-feed-frontend/pull/87), [#88](https://github.com/bavanchun/ariadnev-feed-frontend/pull/88), [#90](https://github.com/bavanchun/ariadnev-feed-frontend/pull/90) |
| CI reliability and open pull requests | frontend [#49](https://github.com/bavanchun/ariadnev-feed-frontend/pull/49), [#75](https://github.com/bavanchun/ariadnev-feed-frontend/pull/75), [#78](https://github.com/bavanchun/ariadnev-feed-frontend/pull/78), [#79](https://github.com/bavanchun/ariadnev-feed-frontend/pull/79); backend [#70](https://github.com/bavanchun/ariadnev-feed-backend/pull/70) |
| Landing first load | [#84](https://github.com/bavanchun/ariadnev-feed-frontend/pull/84) |
| Before the release | [#93](https://github.com/bavanchun/ariadnev-feed-frontend/pull/93) (hydration wait; closes [#81](https://github.com/bavanchun/ariadnev-feed-frontend/issues/81)), [#97](https://github.com/bavanchun/ariadnev-feed-frontend/pull/97) (signed-in and journey projects stay in the Playwright worker processes), [#98](https://github.com/bavanchun/ariadnev-feed-frontend/pull/98) (backend options for the end-to-end runs) |

## CI on `develop`

- **Release base `9db4624783c3f6beb5ff06524d7802fad805472c`:** [run 49181452636](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49181452636), all jobs passed. End-to-end shards 1 to 5 passed 198, 196, 200, 189 and 173 tests (956 in total).
- **Back-merge pull request:** [run 49204954583](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49204954583). Attempt 1 failed one visual comparison in `e2e (1)` (`account-api-keys`, dark theme, phone: 1.214% mismatch against the 0.50% limit). The re-run of the failed job passed. The cause is unknown and is tracked in [#102](https://github.com/bavanchun/ariadnev-feed-frontend/issues/102).
- **Back-merge push `a490d6b`:** [run 49206040228](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49206040228), success (attempt 1, all jobs). End-to-end shards 1 to 5 passed 198, 196, 200, 189 and 173 tests (956 in total).

CI has no backend. It does not run the signed-in or web-to-API journey projects.

## Local runs against a backend

Both used the backend at `77c27f34b391b51252f24f86e42e8eb278e455a3` with its development sign-in stand-in, on 2026-12-14.

- **Signed-in project** (README command without `E2E_SIGNED_IN`, after the fix in #97, frontend branch commit `41f2c3841eb1324e6ec3e4242a1795774aa0ee2b`): 110 tests, 78 passed, 32 failed, all 32 in `admin.visual.spec.ts` ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)). The same counts came from the earlier run on `develop` `28d732773e7bd4d24b619e8dade55e83d0c2e848` with `E2E_SIGNED_IN=1`. The release base differs from `28d7327` only in `playwright.config.ts` and the two READMEs, as recorded in #99.
- **Web-to-API journey** (`tests/e2e/journey` and `tests/e2e/auth-flow`, backend with `--seed-feed`, `OIDC_ISSUER` set): 7 passed. The journey runs locally only.

## Standing exceptions

- The 32 admin frames fail until the admin API exists ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)).
- The live account frames are checked by geometry, not pixels ([#86](https://github.com/bavanchun/ariadnev-feed-frontend/pull/86)).
- The first load of `/` is 294.2 kB gzip against the 200 kB limit. The owner accepted this on 2026-12-13 for the stage closure; the limit is unchanged and [#72](https://github.com/bavanchun/ariadnev-feed-frontend/issues/72) stays open.
- The end-to-end check for [#63](https://github.com/bavanchun/ariadnev-feed-frontend/issues/63) is deferred until a digests or repositories source exists; unit tests cover the 404 handling.
- No Lighthouse rerun was made. The before and after gzip byte measurements in #84 and hosted [run 49104272854](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49104272854) stand in for it.

## Other open issues

- [#82](https://github.com/bavanchun/ariadnev-feed-frontend/issues/82): which build chunks the service worker precaches.
- [#94](https://github.com/bavanchun/ariadnev-feed-frontend/issues/94): overlay motion and toast checks depend on wall-clock timing.
- [#100](https://github.com/bavanchun/ariadnev-feed-frontend/issues/100): a kit menu item background is compared before it settles.
- [#102](https://github.com/bavanchun/ariadnev-feed-frontend/issues/102): the one-off visual mismatch above.

## #73 owner sign-in record

**Pending.** The owner has not yet run the real GitHub sign-in through the web app. This section will hold the ten-line record (names, statuses and yes/no only; never tokens, cookie values or codes).
