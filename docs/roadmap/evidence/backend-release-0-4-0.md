# Release Report: `v0.4.0` (`bavanchun/ariadnev-feed-backend`)

- **Date:** 2026-12-14 (Asia/Saigon)
- **Tag:** `v0.4.0` (annotated tag SHA `377824b214c8e626904c0694b3053674ec690fa0`, pointing to `2fb2c046a7221862569c3a16c595614a9c1121c6`)
- **Release PR:** [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76) (`release/0.4.0 -> main`, merge commit `2fb2c046a7221862569c3a16c595614a9c1121c6`)
- **Release branch head:** `39d03b02328b3a34f96add0e9e4ad15d4feba898`
- **Back-merge PR:** [#77](https://github.com/bavanchun/ariadnev-feed-backend/pull/77) (`main -> develop`, merge commit `fbf191eb844c03be54c2472692742a19aa48b1ca`)
- **Source state:** `f0f9e41ce09db1d9899bdad4dbb3ba35ab089cf9` (`develop` head at release cut)

## Included changes since `v0.3.3`

The `v0.4.0` section of the backend [`CHANGELOG.md`](https://github.com/bavanchun/ariadnev-feed-backend/blob/v0.4.0/CHANGELOG.md) is the authoritative list.

### Features
- [#56](https://github.com/bavanchun/ariadnev-feed-backend/pull/56) Add a development feed seed option to the stand-in
- [#68](https://github.com/bavanchun/ariadnev-feed-backend/pull/68) List the account's roles in the current user response
- [#71](https://github.com/bavanchun/ariadnev-feed-backend/pull/71) Offer a development admin account in the GitHub stand-in

### Fixes
- [#57](https://github.com/bavanchun/ariadnev-feed-backend/pull/57) Honour the launch profile environment for the stand-in guard
- [#63](https://github.com/bavanchun/ariadnev-feed-backend/pull/63) Confine host secret files to tmpfs
- [#66](https://github.com/bavanchun/ariadnev-feed-backend/pull/66) Move ASP.NET Core and EF Core packages to 10.0.16 for security advisories
- [#70](https://github.com/bavanchun/ariadnev-feed-backend/pull/70) Count read-model items only after the inbox transaction commits
- [#72](https://github.com/bavanchun/ariadnev-feed-backend/pull/72) Move the .NET runtime image to 10.0.16 and the SDK pin to 10.0.405
- [#73](https://github.com/bavanchun/ariadnev-feed-backend/pull/73) Pin the host scripts to the native Docker engine
- [#74](https://github.com/bavanchun/ariadnev-feed-backend/pull/74) Move the feed subnets to `10.130.224.0/19` ([ADR 0036](../../adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md))

### Documentation
- [#54](https://github.com/bavanchun/ariadnev-feed-backend/pull/54) Record the production tunnel and sign-in setup
- [#75](https://github.com/bavanchun/ariadnev-feed-backend/pull/75) Run the preflight before the rehearsal

### Maintenance
- [#55](https://github.com/bavanchun/ariadnev-feed-backend/pull/55) Split CI runner labels into light and heavy
- [#58](https://github.com/bavanchun/ariadnev-feed-backend/pull/58) Prepare the backend host bundle for ASUS (`deploy/host/`)
- [#62](https://github.com/bavanchun/ariadnev-feed-backend/pull/62) Add the feed-scoped ASUS firewall
- [#59](https://github.com/bavanchun/ariadnev-feed-backend/pull/59), [#60](https://github.com/bavanchun/ariadnev-feed-backend/pull/60), [#61](https://github.com/bavanchun/ariadnev-feed-backend/pull/61), [#64](https://github.com/bavanchun/ariadnev-feed-backend/pull/64), [#65](https://github.com/bavanchun/ariadnev-feed-backend/pull/65) Dependency updates proposed by Renovate

## Notable effects

- `deploy/host/` replaces `deploy/hp/`.
- `/v1/me` adds `roles`, which is empty for a member without a role.
- No migration file changed since `v0.3.3`.

## Gate and conformance evidence

- **`develop` push CI at the release cut:** run [`49248948740`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49248948740), success.
- **Release PR CI:** run [`49250638469`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49250638469), success.
- **`main` push CI on `2fb2c04`:** run [`49290271326`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49290271326), success.
- **`develop` push CI after the back-merge (`fbf191e`):** run [`49291609820`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49291609820), success.
- **Cross-repo conformance (`bash scripts/check-conformance.sh`), as recorded in [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76):** exit `0`, every check `PASS` or `N/A`. Checkouts: workspace `a3850dd`, backend `f0f9e41`, frontend `acd3ced`, infra `c5e0c47`.
- **Owner agreement (CORE-05):** given on 2026-12-14 at 16:13 +07 and pasted in [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76), verbatim: "Đồng ý merge backend release/0.4.0 vào main, gắn tag v0.4.0, merge main về develop; API công khai vẫn 530 cho đến cutover ASUS, #73 vẫn để sau."

## Known limits

- The release is not deployed. `https://feed-api.ariadnev.com/v1` answered HTTP `530` on 2026-12-14 and stays down until the ASUS cutover.
- No image has been built on ASUS, so no image ID is recorded.
- The check of a real GitHub sign-in through the web app is still pending ([frontend #73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)).
