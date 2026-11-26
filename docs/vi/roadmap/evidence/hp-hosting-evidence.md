---
source: docs/roadmap/evidence/hp-hosting-evidence.md
source_sha256: 7fc98ef8d581bd6a60e6235a7fdc60e657cc64a83683ec39b57bb3c8ae4aec2c
---

# Bằng chứng kiểm chứng vận hành trên HP

Báo cáo này ghi lại bằng chứng kiểm chứng thực tế về diễn tập, triển khai production, đăng nhập và khởi động lại khi host `ariadnev-feed-backend` trên `vchun-hp` phía sau Cloudflare Tunnel `ariadnev-feed-hp`. Chỉ ghi tên ref của secret, mốc thời gian, mã trạng thái HTTP và trạng thái unit/container.

## 1. Diễn tập stack Compose riêng tư (`2026-11-24`)

- **Project và ảnh:** `ariadnev-feed-rehearsal` dùng `ariadnev-feed-api:dev-56f385c` và `ariadnev-feed-ingestion:dev-56f385c` (không đụng tới tài nguyên production nào).
- **Migration và sức khoẻ:** `migrate` hoàn tất sạch (`MIGRATE=OK`); cả 6 dịch vụ riêng tư (`postgres`, `rabbitmq`, `valkey`, `otel-lgtm`, `ingestion`, `api`) đều báo `healthy`.
- **Cổng trên máy chủ:** `ss -ltn` xác nhận chỉ có `127.0.0.1:13100` (loopback Grafana của bản diễn tập) đang nghe.
- **Kiểm tra mạng và tăng cường bảo mật:**
  - Từ `_edge`: `http://api:8080/v1/health` (`Host: feed-api.ariadnev.com`) trả `200`; `http://api:8081/v1/health/ready` bị từ chối (`rc=7`); kết nối ra `https://github.com` trả `HTTP/2 200`; tailnet `100.69.28.98:22` hết thời gian chờ (`rc=124`).
  - Từ `_data` (`internal: true`): DNS của `https://github.com` bị chặn (`rc=6`); `http://otel-lgtm:3000/api/health` trả `200` (`database: ok`, `13.3.1`).
  - Tăng cường `api`: `User=1654`, `CapDrop=[ALL]`, `SecurityOpt=[no-new-privileges:true]`.
- **Xoay vòng thông tin đăng nhập và chứng chỉ:**
  - Xoay vòng `POSTGRES_APP_PASSWORD` trực tiếp + triển khai lại bằng `compose-up.sh` giữ cả 6 dịch vụ ở trạng thái `healthy`.
  - Chuyển `IDENTITY_SIGNING_PFX` sang `_PREVIOUS` + triển khai lại bằng `compose-up.sh` phục vụ cả hai khoá (`key_count: 2`) trên `GET /v1/.well-known/jwks`.
- **Dọn dẹp:** `rehearsal-teardown.sh` để lại `0` container diễn tập và `0` container dev.

## 2. Triển khai production, Tunnel, vận hành và đăng nhập GitHub (`2026-11-25`)

- **Tiến trình các bản phát hành đã triển khai:** `v0.3.0` (`2a6fe6f2`) -> `v0.3.1` (`c6fde24`, PR `#47`) -> `v0.3.2` (`e0ac233`, PR `#49`) -> `v0.3.3` (`866a674`, PR `#51`, `~/srv/ariadnev-feed/current -> releases/v0.3.3`, `previous-tag = v0.3.2`). Runbook được hoàn thiện trong PR backend `#54` (`6dbd61a`); nhãn CI runner được tách trong PR backend `#55` (`562cae3`).
- **Khả năng truy cập, TLS và cách ly (`https://feed-api.ariadnev.com`):**
  - `GET /v1/health`: `200` qua biên Cloudflare (`2606:4700:3032::6815:6eb`).
  - Kiểm tra từ điện thoại bên ngoài (`2026-11-26 00:19 +07`): chủ dự án mở `https://feed-api.ariadnev.com/v1/health` trên điện thoại dùng mạng di động và xác nhận phản hồi khoẻ.
  - `GET /v1` (`Accept: application/prs.hal-forms+json`): JSON gốc HAL-FORMS.
  - `GET /v1/feed/items?limit=5`: `HTTP/2 200`, `etag`, `cf-cache-status: DYNAMIC`.
  - `GET /v1/.well-known/openid-configuration`: `.issuer = https://feed-api.ariadnev.com/v1/`.
  - Kiểm tra phủ định: `/v1/health/ready`, `/v1/reference` và `/v1/openapi/v1.json` trả `404`; `http://feed-api.ariadnev.com/v1/health` trả `301` sang HTTPS; `--tlsv1.0 --tls-max 1.1` bị từ chối (`rc=35`) trong khi `--tlsv1.2` trả `200`; `ss -ltnH` trên HP chỉ mở `127.0.0.1:13000`.
  - Giới hạn tần suất: `130` yêu cầu đồng thời tới `/v1` cho ra `40` x `200` và `90` x `429` (`application/problem+json`, `ratelimit-policy: "rest";q=120;w=60`, `retry-after: 26`), sau đó phục hồi về `200`.
  - Cách ly container (`ariadnev-feed_edge` và `ariadnev-feed_egress`, container dùng một lần đã được xoá): `192.168.1.1` (`rc=28`), `10.0.0.1` (`rc=28`), `100.69.28.98:22` (`rc=124`) và `169.254.169.254` (`rc=28`) bị chặn; `https://github.com/` trả `200`.
- **Vận hành, khả năng quan sát và dung lượng:**
  - `ariadnev-feed-backup.service`, `ariadnev-feed-restore-check.service` và `ariadnev-host-audit.service` đều kết thúc với `Result=success` (`ExecMainStatus=0`); các bản dump sao lưu được lưu ở chế độ `0600`, chủ sở hữu `vchun-hp`; `host-audit.txt` báo `overall_status: ok` (3 chứng chỉ PFX `ARIADNEV_PROD_*` còn `729` ngày).
  - Grafana (`13.3.1`, `database: ok`) và trace Tempo hoạt động trên `127.0.0.1:13000`.
  - RSS thực tế trên cả 7 container: `~1.19 GiB` (`1,219 MiB`) trên tổng giới hạn cấu hình `3.13 GiB` (`3,200 MiB`), còn lại `3.2 GiB` (`3,338,048 kB`) `MemAvailable`.
- **Diễn tập công tắc ngắt bền vững trên `v0.3.3`:**
  - `tunnel-off.sh` xoá `state/public-enabled` và dừng `cloudflared` (`/v1/health` -> `502`).
  - `deploy-release.sh v0.3.3` khi không có `state/public-enabled` thành công sạch sẽ trong khi vẫn giữ `cloudflared` dừng và `ariadnev-feed-tunnel.service` không hoạt động (`/v1/health` -> `530`).
  - `tunnel-on.sh` khôi phục `state/public-enabled` (`0600`), enable/start `ariadnev-feed-tunnel.service` và khôi phục `/v1/health` `200`.
  - Diễn tập khởi động lại unit theo đường khởi động máy hoàn tất với tổng thời gian gián đoạn `39s` (`tunnel-off.sh`, `systemctl --user restart ariadnev-feed.service`, `tunnel-on.sh`).
- **Bàn giao cho frontend:** Đã giao origin API công khai (`https://feed-api.ariadnev.com`), hướng dẫn ghép cặp `ARIADNEV_PROD_WEB_CLIENT_SECRET`, trạng thái `api:sync` và ghi chú đo lại giới hạn tần suất sau khi có BFF (`fe-handover-public-api.md`).
- **Chủ dự án kiểm tra đăng nhập GitHub (`O-14` + `O-3c`, `2026-11-25 23:54 +07`):** Chủ dự án chạy `deploy/hp/sign-in-check.sh` từ máy Mac với `https://feed-api.ariadnev.com`:
  - `token_http: 200`
  - `me_http: 200`
  - `revoke_http: 200`
  - `githubLogin: bavanchun`
  - `token_type: Bearer, expires_in: 899`

## 3. Kiểm thử khởi động lại thật và sống sót qua LUKS (`O-13`, `2026-11-25` đến `2026-11-26`)

- **Dòng thời gian khởi động và phục hồi (+07):**
  - `23:55:27`: Kernel khởi động (lời nhắc passphrase LUKS chờ tại màn hình).
  - `00:04:27`: Chủ dự án mở khoá bằng passphrase LUKS; đã chuyển sang hệ thống tệp gốc.
  - `00:04:30`: Trình quản lý linger của người dùng khởi động (`loginctl`: phiên `1`, `Class=manager`, `Timestamp=Thu 2026-11-26 00:04:30 +07`), trước phiên desktop Wayland `2` (`Type=wayland`, `Class=user`, `Timestamp=Thu 2026-11-26 00:04:32 +07`).
  - `00:04:31`–`00:04:32`: `ariadnev-feed.service` start các container; `cloudflared` khởi động.
  - `00:04:37`: Kết nối Cloudflare Tunnel đã đăng ký (~10 giây sau khi mở khoá LUKS, trong mục tiêu 5 phút).
  - `00:05:03`: `ariadnev-feed.service` hoàn tất (`ActiveState=active`, `SubState=exited`, `NRestarts=0`).
  - `00:05:05`: `ariadnev-feed-tunnel.service` hoàn tất (`ActiveState=active`, `SubState=exited`, `NRestarts=0`).
  - `00:12`: Kiểm tra từ Mac `https://feed-api.ariadnev.com/v1/health` trả `200`.
- **Kiểm chứng máy chủ sau khi khởi động lại (`00:14 +07`):**
  - `deployed-tag`: `v0.3.3`; `state/public-enabled`: có mặt.
  - `docker compose -p ariadnev-feed ps`: cả 7 dịch vụ (`api`, `cloudflared`, `ingestion`, `otel-lgtm`, `postgres`, `rabbitmq`, `valkey`) đều `running healthy`.
  - `systemctl --user list-timers 'ariadnev-*'`: cả 3 timer (`ariadnev-feed-backup.timer`, `ariadnev-feed-restore-check.timer`, `ariadnev-host-audit.timer`) đang hoạt động và đã được lên lịch.
  - `ak secrets audit`: `GRANTS (no grants recorded)` và `LEDGER (no ledger rows matched)` — không có lần gọi vault nào lúc khởi động.
  - Kiểm tra dữ liệu còn nguyên qua API công khai: `GET https://feed-api.ariadnev.com/v1/health` trả `200` (`Healthy`), và `GET https://feed-api.ariadnev.com/v1/feed/items?limit=1` trả mục đã lưu `01a210e5-49a9-7350-bf0d-89ffcc9cc377` (`"New to the web platform in September"`, `listedAt: 2026-10-02T07:00:00+00:00`).
- **Tuân thủ liên repo:** `bash scripts/check-conformance.sh` thoát với `0` trên cả 4 repository (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend`, `ariadnev-feed-infra`).

## 4. Việc tiếp theo không chặn của chủ dự án

- `O-10`: Xác minh NAT / port-forwarding và UPnP trên router vẫn tắt tại `http://192.168.1.1` khi chủ dự án ở trong mạng LAN gia đình lần tới.
- Không còn kiểm tra nào của chủ dự án đang chờ cho kế hoạch hosting.
