---
source: docs/adr/0032-host-the-backend-on-the-owners-machine.md
source_sha256: 9414f71e2f6643012bd89d4fa63f5a7da2b8e6b27ca66a1d91dcfbaa2d212db1
---

# 0032 Lưu trữ backend trên máy chủ sở hữu phía sau Cloudflare Tunnel

## Trạng thái

Đã chấp thuận ngày 2026-11-24 theo quyết định của chủ dự án (`"Host công khai luôn"`, 2026-11-24 10:22 +07), các khuyến nghị `Q1–Q18` được chủ dự án chấp nhận (`"Đồng ý thay đổi backend ci.yml C1 và C2, và chấp nhận các khuyến nghị Q1–Q18"`, 2026-11-24 11:39 +07), và các quyết định thay mặt cho `Q2` và `Q6` của quản lý dự án theo uỷ quyền lúc 11:55. Sửa đổi [ADR 0008](0008-use-postgresql-ef-core-and-dapper.md), [ADR 0013](0013-use-aspire-for-local-development.md) và [ADR 0027](0027-issue-tokens-to-the-bff-through-openiddict.md).

## Bối cảnh

Chủ dự án quyết định mở công khai backend AriadnevFeed ngay trên laptop HP của chủ dự án (`vchun-hp`) thay vì thuê VPS Giai đoạn 9 và PostgreSQL managed trước, với bốn yêu cầu cụ thể: truy cập HTTPS công khai được, callback OAuth GitHub không dùng `localhost`, một OAuth App GitHub riêng cho production cùng secret trong `ak` vault, và stack tự sống lại sau khi khởi động lại máy sau bước mở khoá.

Kiểm tra chỉ đọc và [báo cáo thử nghiệm runtime trên HP](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/runtime-spike.md) xác nhận các ràng buộc thực tế định hình thiết kế này:

- **Hệ điều hành và phần cứng:** Omarchy (Arch Linux, systemd 262) trên laptop chỉ dùng Wi-Fi (`wlo1`) với đĩa gốc mã hoá LUKS (cần nhập passphrase tại màn hình khi khởi động lại), SDDM tự đăng nhập, và đã bật `linger` cho người dùng. Docker 29.9.2 dạng rootful và Compose 5.6.1 chạy với `vchun-hp` nằm trong nhóm `docker` (tổng ~7,4 GB RAM).
- **Tường lửa và dải mạng:** `ufw` đang bật với mặc định `DROP` cho `INPUT` (không mở cổng `22` trên LAN) và chỉ cho phép container truy vấn DNS về `172.17.0.1:53` từ `172.16.0.0/12` và `192.168.0.0/16`. Chuỗi `DOCKER-USER` của Docker trước đó trả về sớm mọi nguồn mạng riêng tư, và chuỗi `ts-forward` của Tailscale đứng trước `DOCKER-USER` trong `FORWARD`.
- **Cloudflare Universal SSL:** Chứng chỉ miễn phí ở biên chỉ phủ tên miền gốc (`ariadnev.com`) và một cấp tên miền phụ (`feed-api.ariadnev.com`, không phủ `api.feed.ariadnev.com`).
- **Vault và runtime `ak`:** Vault `ak` (`3.3.0-beta.3`) dùng `gnome-keyring` không mật khẩu (428 mục đồng bộ) nằm sau lớp LUKS. Thử nghiệm chứng minh lúc khởi động `systemd --user` không người trực không thể gọi `ak secrets run`, và `ak secrets run --env` giới hạn tối đa 16 cặp, từ chối thư mục chưa đăng ký như project và từ chối tiến trình gọi trực tiếp từ `agy`.
- **Ranh giới mở công khai:** Truy cập được từ Internet chưa đồng nghĩa mời người dùng công khai; IaC đã duyệt của Giai đoạn 9 ([ADR 0016](0016-use-opentofu-with-r2-state.md)), các kịch bản thử tải giống production và rà soát pháp lý đủ chuẩn vẫn là cổng bắt buộc trước khi mở cho công chúng.

## Quyết định

### Runtime

- Chạy backend production (`AriadnevFeed.Api`, `AriadnevFeed.Ingestion`, `pgvector/pgvector:0.8.7-pg18`, `rabbitmq:4.3.7`, `valkey/valkey:9.2.0`, `grafana/otel-lgtm:0.41.1` và `cloudflare/cloudflared:2026.11.2`) dưới dạng container chuẩn trên máy HP bằng Docker Compose 5.6.1 và systemd 262 user unit (`ariadnev-feed.service`, `ariadnev-feed-tunnel.service`, cùng các timer sao lưu, kiểm thử khôi phục và kiểm tra bảo mật máy chủ). Giữ Aspire ([ADR 0013](0013-use-aspire-for-local-development.md)) chỉ cho phát triển local, không dùng Kubernetes.
- Build ảnh container API và Ingestion trực tiếp trên HP từ tag phát hành đã review bằng `backend/Dockerfile` với ảnh nền ghim theo digest (tra cứu ngày 2026-11-24: `mcr.microsoft.com/dotnet/sdk:10.0.404` và `mcr.microsoft.com/dotnet/aspnet:10.0.15-noble-chiseled-extra`); không giữ thông tin đăng nhập registry trên HP.
- Dùng một cấu hình Compose chung (`backend/deploy/hp/compose.yaml`) kèm tệp ghi đè theo từng project (`deploy/hp/projects/production.yaml` và `rehearsal.yaml`). Production dùng tên project Compose `ariadnev-feed` dưới `~/srv/ariadnev-feed/`; kiểm thử và diễn tập dùng tên project riêng (`ariadnev-feed-rehearsal`, `ariadnev-feed-test`, `ariadnev-spike`). Các hàm bảo vệ dùng chung (`deploy/hp/lib.sh`, `rehearsal-teardown.sh`) chặn `docker compose down`, `volume rm/prune` và `system prune` lên `ariadnev-feed`.

### Phơi bày dịch vụ

- Chỉ cho lưu lượng công khai đi qua Cloudflare Tunnel quản lý từ xa (`ariadnev-feed-hp`) nối tới `cloudflared` (`172.30.250.10`) và chuyển tiếp qua DNS của Docker sang `api:8080` (`172.30.250.20:8080`, đã kiểm chứng ở bước 11 của thử nghiệm). Không mở bất kỳ cổng vào nào trên mạng gia đình.
- Phục vụ HTTPS công khai tại **`feed-api.ariadnev.com`** (Q1) với OpenIddict issuer `https://feed-api.ariadnev.com/v1/`. Cấu hình `Hosting:TrustedProxyNetworks` chặt đúng một địa chỉ `/32` của `cloudflared` (`172.30.250.10/32` ở production) và bỏ qua header chuyển tiếp từ mọi nguồn khác.
- Cấp mọi mạng Compose các dải mạng cố định trong `172.30.224.0/19` (`172.30.250.0/24` `edge`, `172.30.251.0/24` `data` nội bộ, `172.30.252.0/24` `egress`, `172.30.253.0/24` `ops`; bản diễn tập dùng `172.30.240–243.0/24`) để DNS về `172.17.0.1:53` hoạt động mà không trùng với mạng LAN.
- Áp dụng luật Cache (`Bypass cache`) và Redirect (`HTTP -> HTTPS`) của Cloudflare giới hạn đúng tên miền `feed-api.ariadnev.com` (`O-6a`, `O-6b`), và bật Minimum TLS 1.2 toàn vùng (`O-6c`, Q17 — đã kích hoạt và kiểm chứng ngày 2026-11-25). Giữ nguyên OAuth redirect URI ở `https://feed.ariadnev.com/auth/callback` và `https://feed.ariadnev.com/` không bật CORS (`FE-02`). Cổng quản trị (`8081`), `/v1/health/ready`, OpenAPI/Scalar, PostgreSQL, RabbitMQ, Valkey và Grafana (`127.0.0.1:13000`) không bao giờ mở công khai.

### Cơ sở dữ liệu

- Chạy PostgreSQL 18 tự host (`pgvector/pgvector:0.8.7-pg18`) trên volume Docker đặt tên với vai trò ứng dụng không phải superuser (`ariadnev_app`).
- Chạy sao lưu `pg_dump -Fc` đã kiểm tra hằng đêm (chế độ `0600`, chủ sở hữu là người dùng máy, có chính sách lưu giữ), kiểm thử khôi phục tự động hằng tuần (`verify-restore.sh`), và bắt buộc sao lưu trước mỗi lần chạy migration EF Core. Từ chối chạy migration nếu chưa có bản dump đã kiểm chứng trong cùng lượt triển khai và giữ tương thích theo hướng mở rộng-rồi-thu gọn (Q18) để đảm bảo rollback an toàn. PostgreSQL managed vẫn là đích khi chuyển lên VPS.

### Secret

- Lưu secret trong `ak` vault (`ak 3.3.0-beta.3`). Chỉ sinh và ghi bộ secret production (`ARIADNEV_PROD_*`, môi trường `production`) sau khi đã checkout tag phát hành `v0.3.0` được review và đã chốt các quyết định `Q2`, `Q3`, `Q11`.
- Các lượt triển khai có người trực nạp secret vào Compose `secrets:` (`/run/secrets/*`) thông qua gói `age` tạm thời (`ak secrets bundle keygen` + `ak secrets bundle create` + `ak secrets run --bundle` rồi `shred -u` ngay lập tức khoá và gói), theo quyết định `Q6` dưới uỷ quyền lúc 11:55 sau khi thử nghiệm chứng minh `ak secrets run --env` giới hạn 16 cặp và bị chặn theo thư mục/adapter.
- Quá trình khởi động cùng máy và tự phục hồi khi crash (`ariadnev-feed.service`) dùng lại các container sẵn có và không bao giờ gọi `ak` (đã kiểm chứng ở bước 4–5). Vì bước 6 cho thấy `docker compose start` không kèm `-f` sẽ bật cả container thuộc profile `public`, `ariadnev-feed.service` chỉ start tường minh nhóm dịch vụ nội bộ, còn `tunnel-off.sh` dừng và xoá container `cloudflared` cùng với tệp cờ `state/public-enabled`.
- **Điều chỉnh từ thử nghiệm F2 & bước 8:** Do Docker Compose 5.6.1 từ chối secret nguồn `environment:` khi bật `read_only: true` (`file is the sole supported option`), các dịch vụ nhận secret đặt `read_only: false`; các dịch vụ tăng cường không trạng thái/cache/biên (`api`, `ingestion`, `migrate`, `valkey`, `cloudflared`) vẫn giữ `cap_drop: [ALL]`, `no-new-privileges:true`, `tmpfs: [/tmp]` và UID không phải root, còn `postgres` và `rabbitmq` dùng cơ chế hạ quyền chuẩn trong entrypoint. Do `rabbitmq:4.3.7` từ chối `RABBITMQ_DEFAULT_PASS_FILE` với lý do đã lỗi thời, entrypoint của container ghi `/etc/rabbitmq/conf.d/20-secrets.conf` (`umask 077`, `chown rabbitmq:rabbitmq`) từ `/run/secrets/` trước khi hạ quyền sang `rabbitmq`.

### Chứng chỉ

- Lưu chứng chỉ PKCS#12 mã hoá base64 cùng mật khẩu trong `ak` vault cho ký OpenIddict, mã hoá OpenIddict và ASP.NET Core Data Protection.
- Mỗi loại hỗ trợ một bản `current` và một bản `previous` tuỳ chọn; Data Protection nạp cả bản hiện tại và bản trước đó (`UnprotectKeysWithAnyCertificate`) để chứng chỉ cũ vẫn giải mã được khoá XML cũ trong khi khoá mới được mã hoá bằng chứng chỉ hiện tại (`ProtectKeysWithCertificate`), khép lại yêu cầu xoay chứng chỉ trước lưu lượng production của ADR 0027 (Q16). Thời hạn chứng chỉ là 730 ngày, có cảnh báo trước 60 ngày trong `ariadnev-host-audit` và quy trình diễn tập xoay vòng trong runbook backend.

### Giới hạn tần suất

- Áp dụng giới hạn tần suất theo khoá riêng cho từng tuyến (Q14):
  - Điều hướng trình duyệt (`/v1/connect/authorize`, `/v1/connect/github/callback`, `/v1/connect/endsession`): phân nhóm theo IP client.
  - `/v1/connect/token`, `/v1/connect/revoke` và `/v1/connect/userinfo`: phân nhóm theo IP cho yêu cầu chưa xác thực, và theo `client_id` đã xác thực (cộng thêm token subject trên `userinfo`) với ngưỡng cao cho BFF bên thứ nhất.
  - Các tuyến REST (`/v1/feed/*`, `/v1/me`): phân nhóm theo token subject khi có bearer token hợp lệ, hoặc theo IP client nếu không.
  - Địa chỉ IPv6 được nhóm theo tiền tố `/64`.
- Trả kèm header `RateLimit` và `Retry-After` trên phản hồi lỗi `429` Problem Details, và trả `Cache-Control: no-store` trên các thử thách bearer `401`/`403`. Sẽ đo lại ngưỡng khi Workers BFF chạy thật.

### Giám sát từ xa

- Chạy `grafana/otel-lgtm:0.41.1` trên mạng nội bộ `data` (bước 9 thử nghiệm cho thấy `network_mode: none` làm Pyroscope thoát sớm, còn `data` chạy khoẻ cả sáu dịch vụ ở mức `583,9 MiB / 1 GiB` lúc nhàn rỗi) và mạng `ops`, chỉ mở Grafana trên `127.0.0.1:13000` và tắt kiểm tra cập nhật/telemetry của Grafana. Giới hạn bộ nhớ `1 GiB` (tổng stack ~1,6 GiB nhàn rỗi / 3,3 GiB tổng trần), giữ log/metric 7 ngày và trace 3 ngày, cấu hình log Docker driver `local` (`10m` × `3`).

### Phát hành và chuyển sang VPS về sau

- Chỉ triển khai từ tag phát hành có chú thích đi tới được từ `origin/main`, bắt đầu với **`v0.3.0`** (Q5; `v0.2.0` thiếu xử lý header proxy tin cậy, cấu hình gRPC/probe cho container, giới hạn tần suất và Dockerfile).
- Việc chuyển sang VPS về sau dùng lại đúng `compose.yaml` và các ảnh container này: chỉ cần khôi phục bản dump PostgreSQL đã kiểm chứng trên VPS, chạy `cloudflared` tại đó và bổ sung quản lý OpenTofu cùng cổng thử tải và rà soát pháp lý Giai đoạn 9 trước khi mở cho công chúng.

## Hệ quả

- Có thể kiểm thử công khai và tích hợp BFF ngay trên `https://feed-api.ariadnev.com` bằng phần cứng sẵn có với chi phí hạ tầng bằng 0 trong khi vẫn giữ cấu trúc dễ chuyển sang VPS.
- Backend phải hoàn thiện lần lượt cấu hình hosting, nạp secret theo tệp, xoay chứng chỉ, giới hạn tần suất, stack Compose/systemd và quy trình sao lưu-khôi phục trước khi gắn tag `v0.3.0`.
- Lớp cách ly container (`cap_drop: [ALL]`, user không phải root, mạng nội bộ `data`, luật chặn egress `O-8b`) cô lập tải dịch vụ với LAN và tailnet ngay cả khi dịch vụ nhận secret đặt `read_only: false`.
- Quy trình vận hành tách bạch giữa tự phục hồi không người trực (`systemd --user` không dùng `ak`) và triển khai có người trực (`ak secrets bundle` + `shred -u`).

## Rủi ro tồn dư

Mọi rủi ro tồn dư dưới đây đã được chủ dự án chấp nhận qua lệnh host công khai (`2026-11-24 10:22`), câu trả lời `Q1–Q18` (`2026-11-24 11:39`) và quyết định uỷ quyền của quản lý dự án cho `Q2`, `Q6` (`11:55`) đối với cột mốc riêng tư trước mở công chúng:

- **Độ sẵn sàng máy chủ, LUKS, Wi-Fi và pin (F22, Q8):** Mỗi lần khởi động lại phải chờ nhập passphrase LUKS ở màn hình; mất điện, đứt mạng ISP, kết nối chỉ qua Wi-Fi (`wlo1`) và pin laptop đều có thể làm gián đoạn dịch vụ. Bài kiểm thử khởi động lại thực tế ngày `2026-11-26` đã xác nhận máy tự phục hồi không cần người trực (~10 giây từ lúc mở khoá LUKS tới khi Cloudflare Tunnel đăng ký kết nối, không gọi `ak` vault).
- **Sao lưu trên một ổ đĩa (Q9):** Bản dump hằng đêm nằm cùng ổ SSD với database cho tới khi thiết lập bản sao lưu mã hoá `age` ra ngoài máy (ví dụ bucket R2 riêng) trước khi mở công chúng.
- **Tương đương quyền root của nhóm `docker` (Q3):** `vchun-hp` thuộc nhóm `docker` (tương đương root) và các agent AI cũng chạy dưới cùng user này, nên tiến trình chạy dưới `vchun-hp` có thể kiểm tra container qua `docker exec`. Sẽ tách user dịch vụ riêng với Docker rootless trước khi mở công chúng.
- **Tệp secret nằm trong vùng lưu trữ của Docker (F2):** Vì Compose 5.6.1 đòi hỏi `read_only: false` trên dịch vụ dùng secret từ biến môi trường, tệp secret giải mã tạm nằm trong overlay storage thuộc quyền root trong suốt vòng đời container.
- **Đồng bộ vault giữa các thiết bị (Q2):** Giữ ref production trong `ak` keyring đồng bộ sẽ sao chép các ref này sang thiết bị khác của chủ dự án (máy Mac vốn cũng cần `ARIADNEV_PROD_WEB_CLIENT_SECRET` cho BFF).
- **Toàn bộ vault đồng bộ nằm trên máy nối Internet (F14, Q11):** Máy HP giữ cả 428 mục trong `gnome-keyring` không mật khẩu phía sau LUKS, mọi tiến trình của `vchun-hp` đều đọc được. Đã được chấp nhận (`Q11`) cho giai đoạn riêng tư; sẽ chuyển sang user dịch vụ riêng không gắn vault đồng bộ trước khi mở công chúng.
- **Ranh giới thoát mạng container (`O-8b`, F6):** Đã chặn ngày 2026-11-24 bằng bốn luật `ufw route deny` (tới `192.168.0.0/16`, `10.0.0.0/8`, `100.64.0.0/10`, `169.254.0.0/16`) cùng `ariadnev-container-tailnet-drop.service` đứng trước `ts-forward`. Các phép thử tới node tailnet (`100.107.130.68:22`, `100.69.28.98:22`) chuyển từ kết nối được sang timeout sau `O-8b` trong khi DNS + HTTPS `github.com` vẫn trả `200`, việc chặn LAN được chứng minh qua các luật `DROP` trong chuỗi `ufw-user-forward` của `/etc/ufw/user.rules`, và các phép thử trên stack production ngày 2026-11-25 từ `ariadnev-feed_edge` và `ariadnev-feed_egress` xác nhận `192.168.1.1`, `10.0.0.1`, `100.69.28.98:22` và `169.254.169.254` đều timeout trong khi `https://github.com/` trả `200`. Nếu thiếu các luật này, container bị xâm nhập có thể dò quét LAN hoặc tailnet.
- **LocalSend và kiểm tra router (Q12, `O-10`):** Đã đóng cổng LocalSend `53317` trên HP ngày 2026-11-24 (`O-8c`); kiểm tra port forwarding / UPnP trên router (`O-10`) được hoãn tới khi chủ dự án có mặt trong mạng LAN gia đình (`ufw` `DROP` trên `INPUT` vẫn bảo vệ HP).
- **Cập nhật thủ công trên Arch Linux (Q4):** Arch không có `unattended-upgrades`; giảm thiểu bằng lệnh `sudo pacman -Syu` hằng tuần do chủ dự án chạy, timer `ariadnev-host-audit` hằng tuần (`checkupdates` + `arch-audit`) và cập nhật digest ảnh container thủ công theo DEP-05.
- **Gói telemetry cấp phát triển:** `grafana/otel-lgtm` là gói gộp cho môi trường phát triển, được chấp nhận cho một nút nội bộ với giới hạn lưu giữ 7 ngày/3 ngày và chỉ nghe trên loopback.
- **Cửa sổ hiệu lực access token sau thu hồi:** Access token tự chứa vẫn hợp lệ tối đa 15 phút sau khi đăng xuất ([ADR 0027](0027-issue-tokens-to-the-bff-through-openiddict.md)).
- **Cấu hình Cloudflare thủ công so với OpenTofu (F24):** Tunnel, tuyến DNS, luật cache và chuyển hướng được tạo trực tiếp trên trang quản trị Cloudflare thay vì OpenTofu ([ADR 0016](0016-use-opentofu-with-r2-state.md)); mở cho công chúng ở Giai đoạn 9 vẫn đòi hỏi IaC được duyệt.
- **Tinh chỉnh giới hạn tần suất trước khi có BFF (F8):** Ngưỡng giới hạn tần suất mới được kiểm thử bằng client giả lập và sẽ được đo lại khi Workers BFF chạy thật.

## Phương án đã loại

- **Thuê VPS và PostgreSQL managed ngay:** Bị loại theo quyết định ngày 2026-11-24 10:22 của chủ dự án nhằm chạy ngay trên máy HP sẵn có không tốn phí hàng tháng.
- **Mở cổng trên router (`NAT` / DDNS):** Làm lộ trực tiếp địa chỉ IP gia đình và đòi hỏi tự kết thúc TLS trên đường truyền dân dụng.
- **Tailscale Funnel:** Bị loại để chọn Cloudflare Tunnel gắn trên tên miền `ariadnev.com` của chủ dự án (`O-4`/`O-5`).
- **`k3s` hoặc Kubernetes:** Tốn nhiều RAM và gánh nặng vận hành không cần thiết cho một máy ~7,4 GB RAM.
- **Publish trực tiếp bằng .NET Aspire:** Đã bị loại bởi [ADR 0013](0013-use-aspire-for-local-development.md).
- **Rootless Podman hoặc tách user dịch vụ ngay lập tức:** Cách ly tốt hơn cho `F14`/`Q3` nhưng cần cấu hình lại bằng `sudo` và mạng container khi chủ dự án không ngồi trực tiếp tại HP; chuyển làm bước chuẩn bị trước khi mở công chúng.

## Nguồn

- [Kế hoạch triển khai host backend trên HP](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/plan.md)
- [Báo cáo thử nghiệm runtime trên HP](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/runtime-spike.md)
- [Đánh giá bảo mật máy chủ và mô hình đe doạ](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/security-review.md)
- [Báo cáo phát hành backend v0.3.0](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/release-0.3.0.md)
- [Bằng chứng kiểm chứng vận hành trên HP](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/hosting-evidence.md)
- [Báo cáo red-team kế hoạch](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/red-team-review.md)
- [Báo cáo tổng hợp người viết kế hoạch](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/plan-writer-report.md)
- [ADR 0008 Dùng PostgreSQL managed, EF Core và Dapper](0008-use-postgresql-ef-core-and-dapper.md)
- [ADR 0012 Dùng OpenTelemetry và Grafana stack](0012-use-opentelemetry-and-grafana.md)
- [ADR 0013 Dùng Aspire để phát triển local](0013-use-aspire-for-local-development.md)
- [ADR 0016 Dùng OpenTofu với trạng thái mã hoá trên R2](0016-use-opentofu-with-r2-state.md)
- [ADR 0027 Cấp token cho BFF qua OpenIddict](0027-issue-tokens-to-the-bff-through-openiddict.md)
- [Tài liệu Cloudflare Universal SSL](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/)
- [Tài liệu Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)
