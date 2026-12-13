---
source: docs/roadmap/evidence/backend-first-slice-evidence.md
source_sha256: 96389cb1e5a8cd6aa3b7f84ab0f934f77a6ab04cf1b41ff6df48e7eeff90158b
---

# Báo cáo bằng chứng thoát Giai đoạn 1A

- **Ngày:** `2026-11-24` (+07; `2026-11-23T20:47Z`–`20:57Z` UTC)
- **Revision backend đã kiểm chứng:** `20acfc8cf9afdea10c803956dfacf16f4c3377db` (`bavanchun/ariadnev-feed-backend` `develop`; mã nguồn không đổi kể từ `ae9ce24c` trừ `ba9b3e74` gia cố test/transport `#28` và `20acfc8c` tài liệu `AGENTS.md` `#27`)
- **Revision workspace đã kiểm chứng:** `3b6c4502bd21a7c3b52d0731b286aea8a0273f07` (`bavanchun/ariadnev-feed` `develop`)
- **Trạng thái chung:** **Bằng chứng thoát đã hoàn tất (`2026-11-24`); bản phát hành backend `v0.2.0` đang tiến hành** — Lát cắt backend lõi, nạp RSS trực tiếp, chuyển phát outbox/RabbitMQ, trace phân tán trên Grafana Tempo, đăng nhập bằng OIDC stand-in cho phát triển (cùng bằng chứng biến môi trường `SecretParameterAliases` sau khi dọn dẹp), đăng nhập OAuth GitHub thật (`Step 7b`), Dependency Dashboard của Renovate và các PR được kích hoạt đã qua `policy` (`Step 9`), và bài kiểm thử tải smoke bằng k6 đều **đạt**. Không còn điều kiện tiên quyết nào của chủ dự án hay mục kiểm chứng nào của Giai đoạn 1A chưa hoàn tất.
- **Theo dõi API-09 (`2026-12-13`):** frontend [#53](https://github.com/bavanchun/ariadnev-feed-frontend/pull/53) đã đồng bộ hợp đồng ngày `2026-11-25` (`openapi/SOURCE` ghi commit backend `56f385c8ecf5539672ef76e8327ce5aa9f224de5`). Lệnh `bash scripts/check-conformance.sh`, chạy lúc `2026-12-13T07:21Z` với backend `origin/develop` `aa3cde6e9eb1a15848839c51d9f9c5c0814dffbe` và frontend `origin/develop` `3c8149d56873924b0e10bf5262a122ed95938f5d`, báo `API-09 | 0 | PASS` cho cả hai repo và không có luật nào lỗi. Giai đoạn 1A đã hoàn thành.

## Các pull request đã merge được tính đến

| Repo | PR | Merge SHA | Tóm tắt |
|---|---|---|---|
| `bavanchun/ariadnev-feed-backend` | [#15](https://github.com/bavanchun/ariadnev-feed-backend/pull/15) | `9d9f7b688d734f3113057caf95c6a89190cf3646` | Tổng quát hoá lớp tài nguyên HAL-FORMS |
| `bavanchun/ariadnev-feed-backend` | [#16](https://github.com/bavanchun/ariadnev-feed-backend/pull/16) | `0a8bd78b1c5e18163bb374387b1365e97902aed2` | Cấu hình Renovate (`nuget`, `github-actions`) |
| `bavanchun/ariadnev-feed-backend` | [#17](https://github.com/bavanchun/ariadnev-feed-backend/pull/17) | `57187656c24ed57dbcd3ee15717c223cc0ae2e1d` | Gia cố chuyển phát outbox/inbox, parking và trace context W3C (sửa #8, #9) |
| `bavanchun/ariadnev-feed-backend` | [#18](https://github.com/bavanchun/ariadnev-feed-backend/pull/18) | `f7f1ba7c5505e89204eec4f15ebfa8f93a817101` | Tách kiểm tra liveness công khai và readiness quản trị nội bộ (sửa #10) |
| `bavanchun/ariadnev-feed-backend` | [#19](https://github.com/bavanchun/ariadnev-feed-backend/pull/19) | `132f7fbe4ebbc84b6de7b92723c91d42f3a2f900` | Database theo module, giao dịch `UnitOfWork` dùng chung, `tools/check-migrations.sh`, timeout cho CI (sửa #12) |
| `bavanchun/ariadnev-feed-backend` | [#20](https://github.com/bavanchun/ariadnev-feed-backend/pull/20) | `8a492d277cf4917659f3696fb26e770e4e6594ab` | Đồng bộ lại gói chính sách dùng chung (`998a153c`, `OFL-1.1` + `0BSD`) |
| `bavanchun/ariadnev-feed-backend` | [#21](https://github.com/bavanchun/ariadnev-feed-backend/pull/21) | `80b08bbfeeb462d65f7422cc0661f1f6a1aa316b` | Module nạp RSS (`AddressGuard`, thăm dò lịch sự, sự kiện outbox) |
| `bavanchun/ariadnev-feed-backend` | [#22](https://github.com/bavanchun/ariadnev-feed-backend/pull/22) | `507324c5c41de85222e58122ac192bf5524ca39b` | Đăng nhập GitHub qua ASP.NET Core Identity và OpenIddict |
| `bavanchun/ariadnev-feed-backend` | [#23](https://github.com/bavanchun/ariadnev-feed-backend/pull/23) | `08d8d728e98a3a556300a0076512b29a153761b4` | Read model của feed (schema `feed`), nguồn `web.dev Blog` được duyệt, Happy Eyeballs trong `AddressGuard` |
| `bavanchun/ariadnev-feed-backend` | [#24](https://github.com/bavanchun/ariadnev-feed-backend/pull/24) | `724076d6311edc090f31b0fc4a8eaab101109a4c` | Gia cố việc đặt lại retry/replay của inbox, telemetry nhắn tin một span, index cho outbox bị park, ETag HAL, listener quản trị |
| `bavanchun/ariadnev-feed-backend` | [#25](https://github.com/bavanchun/ariadnev-feed-backend/pull/25) | `e8e7f42b942bb40537235f89ffe7f3bd11cdaf35` | Phục vụ `GET /v1/feed/items`, `GET /v1/feed/items/{id}`, `GET /v1/me`, `GET /v1` cập nhật, sinh lại OpenAPI 3.1 |
| `bavanchun/ariadnev-feed-backend` | [#26](https://github.com/bavanchun/ariadnev-feed-backend/pull/26) | `ae9ce24cee8da3478b1d620a6454297f286f0c2a` | Gia cố việc tải feed (`UseProxy = false`, `FeedEntryLimits`, `192.88.99.0/24`, lease khi nhận lô, backoff cho lỗi transport), khởi động/phiên/đồng thời của identity, alias secret POSIX cho AppHost, và metadata OpenAPI về `304`/header cache/enum `language` |
| `bavanchun/ariadnev-feed-backend` | [#27](https://github.com/bavanchun/ariadnev-feed-backend/pull/27) | `20acfc8cf9afdea10c803956dfacf16f4c3377db` | Ghi lại chỉ dẫn cho agent backend Giai đoạn 1A (`AGENTS.md` + `docs/vi/_root/AGENTS.md`) |
| `bavanchun/ariadnev-feed-backend` | [#28](https://github.com/bavanchun/ariadnev-feed-backend/pull/28) | `ba9b3e74e2e4236da6a925c8908441c8b99adb5b` | Phân loại lỗi yêu cầu HTTP không có status và lỗi socket là lỗi transport |
| `bavanchun/ariadnev-feed` | [#26](https://github.com/bavanchun/ariadnev-feed/pull/26) | `10e8eb7a1851018c5a233cc77c56d4e1ce152085` | Preset Renovate dùng chung và ADR 0025 |
| `bavanchun/ariadnev-feed` | [#27](https://github.com/bavanchun/ariadnev-feed/pull/27) | `998a153c188c1212abdde6175b054926df2bf8e0` | Cho phép giấy phép `0BSD` và ADR 0028 |
| `bavanchun/ariadnev-feed` | [#28](https://github.com/bavanchun/ariadnev-feed/pull/28) | `3b6c4502bd21a7c3b52d0731b286aea8a0273f07` | Ghi bằng chứng lát cắt backend đầu tiên, ADR 0026–0027 và làm rõ quy tắc bảo mật |
| `bavanchun/ariadnev-feed-infra` | [#9](https://github.com/bavanchun/ariadnev-feed-infra/pull/9) | `228e32d038f5f58677713e52eb9f82b1afec6da3` | Cấu hình Renovate (`terraform`, `github-actions`) |
| `bavanchun/ariadnev-feed-infra` | [#10](https://github.com/bavanchun/ariadnev-feed-infra/pull/10) | `14d1b9892bce55c7600aeff3daf9ed129271cf88` | Đồng bộ lại gói chính sách dùng chung (`998a153c`) |

## Ghi nhận việc mở rộng phạm vi

- **`src/AriadnevFeed.Infrastructure/Ingestion/AddressGuard.cs` trong `backend#23` (`08d8d728`, Phase 7 — Feed read model)**: `AddressGuard.cs` thuộc quyền sở hữu tệp của Phase 5, nhưng thử feed dual-stack trực tiếp (`web.dev Blog`) trong Phase 7 bị lỗi khi máy chủ không tới được các tuyến IPv6. Được orchestrator chấp thuận (`a-p07-a01-03`), `backend#23` bổ sung các lần thử kết nối xen kẽ theo Happy Eyeballs (RFC 8305) sau bước kiểm tra địa chỉ chống SSRF, kèm unit test và integration test, giữ nguyên các bất biến SSRF của Phase 5.

## 1. Đường cơ sở test sạch (Backend `ae9ce24c`)

Các lệnh chạy trong `/Users/vchun/Codes/My-projects/AriadnevFeed-worktrees/backend-first-backend-slice`:

```bash
DOTNET_SYSTEM_NET_DISABLEIPV6=1 dotnet restore AriadnevFeed.slnx --locked-mode --disable-build-servers
dotnet build AriadnevFeed.slnx --no-restore --disable-build-servers -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
DOTNET_EF=/Users/vchun/Codes/My-projects/AriadnevFeed/backend/.local/bin/dotnet-ef bash tools/check-migrations.sh
dotnet test --solution AriadnevFeed.slnx --no-build
```

Kết quả quan sát được:

- **Restore (`--locked-mode`)**: Đạt (cả 15 project đã restore).
- **Build (`-warnaserror`)**: `Build succeeded. 0 Warning(s), 0 Error(s)` (OpenAPI `v1.json` được sinh sạch).
- **Định dạng (`--verify-no-changes`)**: Đạt (thoát 0).
- **Migration (`tools/check-migrations.sh`)**: `DbContext` của cả bốn module đều sạch (`PlatformDbContext`, `IngestionDbContext`, `IdentityDbContext`, `FeedDbContext`: `No changes have been made to the model since the last migration.`).
- **Test (`dotnet test --solution AriadnevFeed.slnx --no-build`)**: **Đạt 244/244** (`0` lỗi, `0` bỏ qua, thời gian `1m 07s 637ms`) trên cả sáu project test:
  - `AriadnevFeed.Domain.Tests` (`1s 195ms`)
  - `AriadnevFeed.Application.Tests` (`1s 230ms`)
  - `AriadnevFeed.Api.ContractTests` (`2s 527ms`)
  - `AriadnevFeed.ArchitectureTests` (`2s 822ms`)
  - `AriadnevFeed.Api.IntegrationTests` (`47s 518ms`)
  - `AriadnevFeed.Ingestion.IntegrationTests` (`1m 07s 406ms`)
- **Quan sát không chặn về độ ổn định của test**: Ở một lượt chạy song song cả solution trước đó, khi Docker đang tranh chấp tài nguyên, `HttpFeedFetcherIntegrationTests.MapsMidBodyConnectionResetAndCorruptCompressedBodyToTransportFailure` lỗi một lần (`Expected: Transport, Actual: HttpStatus`) vì `context.Abort()` tức thời của Kestrel gửi một TCP RST qua loopback trước khi `SocketsHttpHandler.SendAsync(..., ResponseHeadersRead)` đọc xong header, nên lỗi reset socket bị bọc thành `HttpRequestException` thay vì `IOException`; test đạt 5/5 lần chạy lại riêng lẻ và đạt ở các lượt chạy đầy đủ sau đó.

## 2–3. Khởi động AppHost (`--github-stand-in`) và kiểm tra Vault

- Kiểm tra tham chiếu secret trong vault (`ak secrets list --json`, chỉ tên ref — không in giá trị): `ARIADNEV_WEB_CLIENT_SECRET` có mặt; `GITHUB_OAUTH_CLIENT_ID` và `GITHUB_OAUTH_CLIENT_SECRET` không có.
- **Kiểm chứng alias secret POSIX (`backend#26`)**: AppHost được khởi chạy với biến môi trường POSIX `Parameters__web_client_secret` tạm thời, chỉ nằm trong bộ nhớ cho từng lượt chạy (không bao giờ ghi ra đĩa, in ra hay commit; trong worktree, `ak secrets run` vẫn cần cấp quyền exec thủ công qua TTY). `SecretParameterAliases` phân giải `Parameters__web_client_secret` thành `Parameters:web-client-secret` một cách sạch sẽ (resource `web-client-secret` ở trạng thái `Running` / `Healthy`), và việc đổi token của BFF client ở Bước 7a thành công với secret đã phân giải đó.
- Khởi động Aspire AppHost với `--detach --no-build --non-interactive --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in`.
- Sức khoẻ resource được kiểm chứng qua `aspire wait` và `aspire resources --non-interactive`:
  - `postgres` (`platform`): `Running` / `Healthy` (`4.0s`)
  - `valkey`: `Running` / `Healthy` (`0.0s`)
  - `broker`: `Running` / `Healthy` (`2.9s`)
  - `otel-lgtm`: `Running` / `Healthy` (`3.9s`)
  - `github-stand-in`: `Running` / `Healthy` (`0.0s`)
  - `ingestion`: `Running` / `Healthy` (`0.0s`)
  - `api`: `Running` / `Healthy` (`1.8s`, public `http://localhost:18081`, listener quản trị `http://localhost:15342`)
  - `web-client-secret`: `Running` / `Healthy`; `platform-backup` và `platform-migration`: thoát với `0`.

## 4. Kiểm chứng luồng RSS

Các lệnh chạy với `http://localhost:18081`:

```bash
curl --fail -sS -H 'Accept: application/prs.hal-forms+json' 'http://localhost:18081/v1/feed/items?limit=5'
curl --fail -sS -D - -H 'Accept: application/prs.hal-forms+json' 'http://localhost:18081/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9'
curl -sS -o /dev/null -w "HTTP %{http_code}\n" -H 'Accept: application/prs.hal-forms+json' -H 'If-None-Match: "_8P4sGhuejuOAgtxbABZounmslQ4kMzRAul2WyJGD0I"' 'http://localhost:18081/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9'
```

Kết quả quan sát được:

- `GET /v1/feed/items?limit=5` trả `200 OK` với `pageSize: 5`, `_links.self` (`/v1/feed/items?limit=5`), `_links.next` (`/v1/feed/items?cursor=AQjfBNH6ERgAAaII1AE6ddOh-HgtBQXohA&limit=5`) và năm mục `web.dev Blog` trực tiếp (tổng cộng `10` mục được nạp vào `feed.items`).
- Mục đã kiểm chứng:
  - **Item ID (`feed_item_id`)**: `01a208d4-0104-7b7c-8531-dc2bc8449ad9`
  - **Tiêu đề**: `New to the web platform in September`
  - **`_links.self.href`**: `/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9`
  - **`_links.original.href`**: `https://web.dev/blog/web-platform-09-2026?hl=en` (`type: text/html`)
  - **`_embedded.source`**: `web.dev Blog` (`id: 01a208d3-faae-7295-aa6f-f95c47e99a33`, `siteUrl: https://web.dev/blog/`)
- Header phản hồi chi tiết: `Content-Type: application/prs.hal-forms+json`, `Cache-Control: public, max-age=60`, `ETag: "_8P4sGhuejuOAgtxbABZounmslQ4kMzRAul2WyJGD0I"`, `Vary: Accept`.
- `GET` có điều kiện với `If-None-Match` khớp: `HTTP 304`.

## 5. Kiểm chứng outbox và RabbitMQ

- **PostgreSQL (`platform.outbox_messages` và `feed.items`)**:
  - Số dòng `feed.items`: `10`.
  - `platform.outbox_messages`: tổng `10` dòng, `10` đã phát hành (`published_at IS NOT NULL`), `0` bị park (`parked_at IS NULL`).
  - Dòng outbox khớp với `01a208d4-0104-7b7c-8531-dc2bc8449ad9` (`external_id = https://web.dev/blog/web-platform-09-2026?hl=en`):
    - `outbox_id`: `01a208d3-ffa7-7650-ad13-af9c841ae383`
    - `event_name`: `ingestion.feed-entry-discovered.v1`
    - `published_at`: `2026-11-23 14:34:01.323532+00` (`IS NOT NULL`)
    - `parked_at`: `NULL`, `attempts`: `0`
    - `trace_parent`: `00-e93c08dddf2eb347c948a8643b5c2907-638019cffdc626b9-03`
- **RabbitMQ (`rabbitmqctl list_queues name messages messages_ready messages_unacknowledged consumers`)**:
  - `platform.events`: `0` message (`0` ready, `0` unacknowledged, `1` consumer)
  - `platform.events.retry`: `0` message (`0` ready, `0` unacknowledged, `0` consumer)
  - `platform.events.dead`: `0` message (`0` ready, `0` unacknowledged, `0` consumer)

## 6. Trace phân tán trên Grafana Tempo

- **Trace ID**: `e93c08dddf2eb347c948a8643b5c2907` (thời lượng `1.59s`, tổng `112` span, `42` span Npgsql thực thi SQL `feed.*`):
  - `1x` `ingestion` / `AriadnevFeed.Ingestion` / `poll feed source`
  - `1x` `ingestion` / `System.Net.Http` / `GET`
  - `10x` `ingestion` / `AriadnevFeed.Platform.Messaging` / `send platform.events`
  - `10x` `ingestion` / `AriadnevFeed.Platform.Messaging` / `process platform.events` (con trực tiếp của `send platform.events`, không có span `RabbitMQ.Client.*` trùng lặp)
  - `90x` `ingestion` / `Npgsql` / `postgresql`
- **Ảnh chụp màn hình**: [rss-trace-tempo.png](../../../roadmap/evidence/assets/rss-trace-tempo.png) (chụp bằng Chromium headless từ Grafana Explore -> Tempo; đã kiểm tra bằng mắt, sạch, không có dữ liệu cá nhân hay secret).

## 7. Kiểm chứng đăng nhập

### Bước 7a — Đăng nhập khi phát triển (`--github-stand-in`, chỉ mã trạng thái)

Chạy với `http://localhost:18081` bằng verifier/challenge PKCE (`S256`) sinh tại máy và `Parameters__web_client_secret` POSIX trong bộ nhớ cho từng lượt chạy (không ghi lại secret hay token):

| Bước | Yêu cầu | Trạng thái / kiểm tra quan sát được |
|---|---|---|
| Discovery | `GET /v1/.well-known/openid-configuration` | `HTTP 200` |
| Authorize | `GET /v1/connect/authorize` (`client_id=ariadnev-feed-web`, `scope=openid profile offline_access api`, `code_challenge_method=S256`) | `HTTP 302` tới `github-stand-in` |
| Upstream | `GET <github-stand-in>/login/oauth/authorize` | `HTTP 302` tới `/v1/connect/github/callback` |
| Callback | `GET /v1/connect/github/callback` | `HTTP 302` tới `/v1/connect/authorize?...`; đặt `__Host-ariadnev-signin` (`path=/; secure; samesite=lax; httponly`, cookie phiên) |
| Resume | `GET /v1/connect/authorize` (kèm `__Host-ariadnev-signin`) | `HTTP 302` tới `http://localhost:3000/auth/callback?code=...&state=...` |
| Token | `POST /v1/connect/token` (`grant_type=authorization_code`, `client_secret_basic`, `code_verifier`) | `HTTP 200` |
| Người dùng hiện tại | `GET /v1/me` (`Authorization: Bearer`, `Accept: application/prs.hal-forms+json`) | `HTTP 200` (`Cache-Control: private, no-store`, có `Vary`, không có `ETag`; `githubLogin=ariadnev-dev`) |
| Refresh | `POST /v1/connect/token` (`grant_type=refresh_token`) | `HTTP 200` (refresh token đã xoay vòng) |
| Revoke | `POST /v1/connect/revoke` (`token_type_hint=refresh_token`) | `HTTP 200` |
| End session | `GET /v1/connect/endsession` (`id_token_hint`, `post_logout_redirect_uri=http://localhost:3000/`, kèm `__Host-ariadnev-signin`) | `HTTP 302` tới `http://localhost:3000/`; xoá `__Host-ariadnev-signin` khi `sub` trong cookie khớp `sub` của `id_token_hint` |

### Bước 7b — Đăng nhập OAuth GitHub thật

- **Trạng thái**: **PASS** (`2026-11-24 03:47 +07` / `2026-11-23T20:47:31Z`)
- **Kiểm chứng khởi chạy và thông tin đăng nhập**: Cả ba giá trị (`ARIADNEV_WEB_CLIENT_SECRET`, `GITHUB_OAUTH_CLIENT_ID`, `GITHUB_OAUTH_CLIENT_SECRET`) được đối chiếu từng byte với vault bằng `ak secrets compare --value=- --json` (`match` x3) và cấp cho `AriadnevFeed.AppHost` (`src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj`), khởi chạy detached **không** có `--github-stand-in` từ backend `develop` (`20acfc8cf9afdea10c803956dfacf16f4c3377db`). Vì một lời nhắc tham số trên dashboard trước đó lúc `2026-11-24 03:19 +07` đã lưu các tham số được nhập vào `~/.aspire/secrets/apphost-*/`, lượt đăng nhập thật đó có thể đã đọc tham số đã lưu thay vì các biến được export; do đó đường alias chỉ dùng biến được chứng minh riêng ở dưới, sau khi dọn dẹp.
- **Kiểm tra Aspire trực tiếp và health check (`aspire resources --non-interactive`, `?t=` đã che)**: `api` (`http://localhost:18081`), `ingestion`, `postgres`, `platform`, `valkey`, `broker`, `otel-lgtm`, `web-client-secret`, `github-client-id` và `github-client-secret` đều `Running` / `Healthy`; không có `github-stand-in`; `GET http://localhost:18081/v1/health` trả `HTTP 200`; `GET http://localhost:29815/v1/health/ready` (listener quản trị) trả `HTTP 200` (`{"status":"Healthy","checks":{"postgres":"Healthy","valkey":"Healthy","rabbitmq":"Healthy"}}`); `GET http://localhost:18081/v1/.well-known/openid-configuration` trả `HTTP 200` (`issuer: http://localhost:18081/v1/`).
- **Luồng OAuth 2.0 + PKCE (`S256`) đầu cuối (không ghi lại secret, code hay token nào)**:
  - Chủ dự án cấp quyền cho OAuth App GitHub thật trong Google Chrome; GitHub chuyển hướng về `/v1/connect/github/callback` (`HTTP 302`, trace Tempo `48f6588e56e6ab6ae9e34fdb4fa89b48`, `1314ms`).
  - `POST /v1/connect/token` (`grant_type=authorization_code`, `client_secret_basic` mã hoá phần trăm theo RFC 6749 §2.3.1, `code_verifier` PKCE): `HTTP 200` (`SECRET_CHANGED_BY_ENCODING=yes`, trace Tempo `1536e673e53270ed1c81414f0774bf0b`, `110ms`).
  - `GET /v1/me` (`Authorization: Bearer`, `Accept: application/prs.hal-forms+json`): `HTTP 200`, `Cache-Control: private, no-store`, `Vary: Authorization`, `ME_HAS_ETAG=no` (đúng như mong đợi theo `API-06`: phản hồi `no-store` không được cache), `id: 01a20a29-9749-74dc-9eaa-4b82d003ff02`, `githubLogin: bavanchun` (handle GitHub công khai, trace Tempo `da58963395469ec4731da6fd1e4d398e`, `39ms`).
  - `POST /v1/connect/revoke` (`token_type_hint=refresh_token`): `HTTP 200` (`REVOKE_HTTP_STATUS=200`, `PKCE_STATE_DELETED=yes`, trace Tempo `4ec1db79d87a5875d19e65ff3e59de2e`, `33ms`).
- **Kiểm chứng database (chỉ số lượng)**: số dòng `identity.users` = `1`, số dòng `identity.users WHERE "Id" = '01a20a29-9749-74dc-9eaa-4b82d003ff02'` = `1`, số dòng `identity.user_logins WHERE "UserId" = '01a20a29-9749-74dc-9eaa-4b82d003ff02'` = `1`.
- **Bằng chứng alias chỉ dùng biến (`--github-stand-in`, secret dùng một lần, sau khi dọn dẹp `2026-11-24 03:58 +07`)**: Chạy với một `ARIADNEV_WEB_CLIENT_SECRET` dùng một lần chỉ export trong môi trường tiến trình, sau khi xoá các tham số Aspire đã lưu và các lượt chạy dashboard:
  - `OIDC_DISCOVERY_HTTP=200`, `GITHUB_STAND_IN_RUNNING=yes`, `WEB_CLIENT_SECRET_RUNNING=yes` (không có lời nhắc trên dashboard nào chặn khởi động).
  - `REVOKE_VALID_SECRET_HTTP=200` (`POST /v1/connect/revoke` với header `Basic` mã hoá phần trăm theo RFC 6749 §2.3.1 dùng secret dùng một lần).
  - `REVOKE_WRONG_SECRET_HTTP=401` (`REVOKE_WRONG_SECRET_ERROR=invalid_client` khi truyền secret không khớp).
  - `SAVED_WEB_CLIENT_SECRET_KEY_COUNT=0` (không có khoá `Parameters:web-client-secret` nào được ghi dưới `~/.aspire/secrets/`).
  - Đã kiểm chứng tắt sạch (`CLEANUP_PORT_18081=free`, `CLEANUP_PROCS=none`, `CLEANUP_CONTAINERS=none`, `NEW_RUN_FOLDER_DELETED=20261123T205726038Z`, `RUN_FOLDERS_LEFT=0`).
- **Secret khi lưu trữ**: Aspire 17 ghi các bản sao dạng thuần lên đĩa dưới `~/.aspire/secrets/apphost-*/` (tham số nhập trên dashboard) và `~/.aspire/dashboard/runs/*/dashboard.db` (giá trị môi trường của resource). Cả mười thư mục run dashboard của AriadnevFeed, `~/.aspire/secrets/apphost-21e308d1e2883df3` và ba quyền exec `aspire` không dùng đến đã được xoá lúc `2026-11-24 03:57 +07`; không giá trị nào bị đọc hay in ra, nên không cần xoay vòng thông tin đăng nhập. Các bản triển khai production dùng thông tin đăng nhập riêng, tạo ở Giai đoạn 9 và không bao giờ được nhập trên máy phát triển.

## 8. Kiểm thử tải (`k6 run load/smoke.js`)

Chạy với ngưỡng không sửa đổi (`checks: rate==1`, `http_req_failed: rate==0`, `http_req_duration: p(95)<100`) với `http://localhost:18081`:

- **Số vòng lặp**: `1901` (`94.558043/s`, `10 VUs` trong `20s`)
- **Yêu cầu HTTP**: `3802` (`189.116086/s`)
- **`checks`**: `100.00%` (`7604/7604` — `root returns HTTP 200`, `root advertises its self link`, `feed items returns HTTP 200`, `feed items advertises its self link`) — ngưỡng `rate==1` **PASS**
- **`http_req_failed`**: `0.00%` (`0/3802`) — ngưỡng `rate==0` **PASS**
- **`http_req_duration`**: `avg=2.23ms`, `min=179µs`, `med=1.72ms`, `p(90)=3.96ms`, `p(95)=5.05ms`, `max=31.73ms` — ngưỡng `p(95)<100` **PASS**

## 9. Tắt AppHost và dọn dẹp

- Đã chạy `aspire stop --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj --non-interactive` và `dotnet build-server shutdown`.
- Đã kiểm chứng `lsof -i :18081` trống, `pgrep -ax aspire` trống, `pgrep -ax chrome-headless-shell` trống và `docker ps` không còn container backend/AppHost nào (container frontend không liên quan `p28-linux` được để nguyên). Đã trả khoá cổng 18081 cùng orchestrator `t188`.

## 10. Kiểm chứng Renovate

Kiểm chứng trên cả bốn repository lúc `2026-11-23T20:36:46Z` (`2026-11-24T03:36:46+07:00`), sau khi chủ dự án cài ứng dụng Renovate GitHub App và Mend tạo các Dependency Dashboard (theo `a-be-1`, một ô `Awaiting Schedule` được tích trên `ariadnev-feed-backend#29` và `ariadnev-feed-frontend#40`; không mục `Pending Status Checks` nào bị ép chạy; không có PR onboarding `renovate/configure`; các PR của Renovate được để mở/chưa merge cho chủ dự án):

| Repository | Dependency Dashboard | PR được kích hoạt / Kết quả | Nhánh | Nhánh đích | Kết quả job `policy` |
|---|---|---|---|---|---|
| `bavanchun/ariadnev-feed` | [#29](https://github.com/bavanchun/ariadnev-feed/issues/29) | `dashboard present, no update available` | - | - | - |
| `bavanchun/ariadnev-feed-infra` | [#11](https://github.com/bavanchun/ariadnev-feed-infra/issues/11) | `dashboard present, no update available` | - | - | - |
| `bavanchun/ariadnev-feed-backend` | [#29](https://github.com/bavanchun/ariadnev-feed-backend/issues/29) | [#30](https://github.com/bavanchun/ariadnev-feed-backend/pull/30) (`chore(deps): update dependency dotnet-sdk to v10.0.404`, để mở) | `chore/renovate-dotnet-monorepo` | `develop` | **PASS** (`Backend CI / policy / policy`, `9s`; cả 7 check đều xanh) |
| `bavanchun/ariadnev-feed-frontend` | [#40](https://github.com/bavanchun/ariadnev-feed-frontend/issues/40) | [#41](https://github.com/bavanchun/ariadnev-feed-frontend/pull/41) (`chore(deps): update dependency @inlang/plugin-message-format to v4.6.0`, để mở) | `chore/renovate-inlang-plugin-message-format-4-x` | `develop` | **PASS** (`ci / policy / policy`, `9s`) |

- **Trạng thái**: **PASS** (cả bốn Dependency Dashboard đã được kiểm chứng, không có PR `renovate/configure`, và cả hai PR Renovate đã mở đều nhắm vào `develop` với check `policy` đạt).

## 11. Doctor và tuân thủ của workspace

Chạy từ `/Users/vchun/Codes/My-projects/AriadnevFeed` (cả bốn checkout anh em được fast-forward lên `origin/develop`, gồm cả `backend` tại `ae9ce24c` đã khôi phục):

- **`bash scripts/doctor.sh`** (với `backend/.local/aspire`, `fnm` Node `24.22.3` và `mise` pnpm `12.21.0` trên `PATH`): **13/13 kiểm tra trả `0` (PASS)** trên cả bốn repository (`git 2.56.0`, `gh 2.102.0`, `docker 29.8.1`, `yq 4.54.3`, `lefthook 2.2.2`, `gitleaks 8.30.1`, `dotnet 10.0.401`, `aspire 17.0.0`, `k6 2.4.0`, `oasdiff 1.39.0`, `node 24.22.3`, `pnpm 12.21.0`, `tofu 1.13.9`).
- **`bash scripts/check-conformance.sh`**:
  - `bavanchun/ariadnev-feed` (workspace): **PASS** ở mọi kiểm tra áp dụng (`CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`).
  - `bavanchun/ariadnev-feed-infra`: **PASS** ở mọi kiểm tra áp dụng (`CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`).
  - `bavanchun/ariadnev-feed-backend`: **PASS** ở `CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-01` (gói bị cấm), `CORE-06`. `API-09` báo sai lệch như dự kiến (`Frontend OpenAPI bytes differ from backend origin/develop`) vì các PR backend #25 (`e8e7f42b`) và #26 (`ae9ce24c`) được merge trước, còn Phase 19 của frontend chưa chạy `pnpm api:sync`.
  - `bavanchun/ariadnev-feed-frontend`: **PASS** ở `CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`. `API-09` đang chờ như dự kiến vào `pnpm api:sync` ở Phase 19 của FE; `CORE-01` phản ánh việc `frontend/node_modules` của repo anh em chưa được cài lại sau khi fast-forward (để nguyên vì thuộc quyền của FE).
