---
source: docs/roadmap/evidence/hp-host-security-review.md
source_sha256: d522e53954f0916c0b1848ec26d14c974579405d522f29602cde0b1a6bcde283
---

# Đánh giá bảo mật và mô hình đe doạ: host backend trên HP phía sau Cloudflare Tunnel

Ngày: 2026-11-24 (Asia/Saigon). Thực hiện cho Phase 3 (tăng cường bảo mật máy chủ `vchun-hp`).
Tham chiếu: `plan.md`, `reports/runtime-spike.md`, `reports/red-team-review.md` (F6, F7, F14), `docs/rules/security.md` của workspace, ADR 0027, `RUN-HP/status/owner-o8a-o9.txt`, `RUN-HP/status/owner-o8b-o8c-o9-o11-done.txt`.

## 1. Các biện pháp kiểm soát máy chủ và bước của chủ dự án

| Bước | Phạm vi | Trạng thái | Bằng chứng quan sát trên HP |
|---|---|---|---|
| `O-8a` | Trạng thái tường lửa và `sshd` (chỉ đọc) | **Xong** (`11:55`) | `ufw` đang bật (`DROP` chiều vào, `DROP` chiều định tuyến); `FORWARD` có `-j ts-forward` **trước** `-j DOCKER-USER`; `sshd -T` có `PasswordAuthentication yes`; `53317/tcp+udp` mở cho LocalSend |
| `O-8b` | Chặn lưu lượng ra của container (`172.30.224.0/19`) tới LAN, `10.0.0.0/8`, tailnet (`100.64.0.0/10`) và link-local | **Xong** (`12:00`) | `/etc/ufw/user.rules` chứa cả 4 luật `DENY FWD` trong `ufw-user-forward`; **cộng thêm** `ariadnev-container-tailnet-drop.service` (`active`, `enabled`) chèn `iptables -I FORWARD 1 -s 172.30.224.0/19 -d 100.64.0.0/10 -j DROP` đứng trước `ts-forward` để Tailscale không thể chuyển tiếp lưu lượng container sang tailnet |
| `O-8c` | Đóng cổng LocalSend `53317` (`Q12 = close`) | **Xong** (`12:00`) | Không còn luật `53317` nào trong `/etc/ufw/user.rules` hay `/etc/ufw/user6.rules`; PM xác minh không có gì đang nghe trên `53317` |
| `O-9` | Tăng cường `sshd` (`PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`) | **Xong** (`12:00`) | PM xác minh đăng nhập SSH bằng mật khẩu bị từ chối (`Permission denied (publickey)`) và đăng nhập bằng khoá hoạt động |
| `O-11` | Cài công cụ kiểm tra khuyến cáo của Arch (`arch-audit`) | **Xong** (`12:00`) | `arch-audit 0.2.0` đã cài trên HP |
| `O-10` | Tắt port forwarding và UPnP trên router | **Hoãn** | Chủ dự án đang ở xa, ngoài mạng LAN gia đình; thực hiện khi chủ dự án ở trong LAN gia đình (`http://192.168.1.1`) |
| `O-16` | Xác nhận 2FA trên GitHub và Cloudflare | **Chờ chủ dự án/PM xác nhận** | Theo dõi để hoàn tất trước khi mở production (Phase 13) |

## 2. Bằng chứng về lưu lượng ra của container (trước và sau `O-8b`)

Thử từ `mcr.microsoft.com/dotnet/sdk:10.0.404` trên mạng nháp `hardening-check` (`bridge`, `172.30.236.0/24`), sau đó đã xoá sạch (`docker network ls --filter name=hardening-check -q | wc -l` = `0`):

| Phép thử | Trước (`runtime-spike.md` Bước 10, `172.30.235.0/24`) | Sau `O-8b` (`hardening-check`, `172.30.236.0/24`) | Kết quả |
|---|---|---|---|
| `curl -m 3 http://100.107.130.68:22` (`hoangs-macbook-pro`) | Kết nối được (nhận được banner SSH) | `curl: (28) Connection timed out after 3002 milliseconds` (`rc=28`) | **Bị chặn** |
| `curl -m 3 http://100.69.28.98:22` (`vchun-asus`) | Kết nối được (nhận được banner SSH) | `curl: (28) Connection timed out after 3001 milliseconds` (`rc=28`) | **Bị chặn** |
| `curl -m 3 http://192.168.1.1/` (gateway LAN) | Hết thời gian chờ (`rc=28`; chính máy chủ cũng hết thời gian chờ — không có listener HTTP) | `curl: (28) Connection timed out after 3002 milliseconds` (`rc=28`) | **Bị chặn** (`/etc/ufw/user.rules` có `-A ufw-user-forward -d 192.168.0.0/16 -s 172.30.224.0/19 -j DROP`) |
| `getent hosts github.com && curl -sSI https://github.com` | `140.82.121.3`, `HTTP/2 200` | `20.247.166.64`, `HTTP/2 200` | **Được phép** |

## 3. Khả năng truy cập trong tailnet (`tailscale status`)

Các thiết bị trên tailnet của chủ dự án (`<owner-tailnet-account>`, `tagged-devices`), đọc từ `tailscale status` ngày 2026-11-24 (chỉ vai trò và trạng thái; hostname của thiết bị cá nhân không liên quan đã được che):

- `vchun-hp` (linux) — máy chủ này
- `hoangs-macbook-pro` (macOS) — máy trạm phát triển đang dùng (Vchun-PM / Vchun-Lead)
- `vchun-asus` (linux) — node cá nhân đang hoạt động, cung cấp exit node
- `1` node Android TV (`idle`, cung cấp exit node), `2` thiết bị di động cá nhân (`offline`) và `2` node Linux offline khác trên cùng tài khoản tailnet (`tagged-devices` / tailnet của chủ dự án).

SSH qua Tailscale được điều khiển bởi ACL của tailnet và `sshd` (nay chỉ cho đăng nhập bằng khoá qua `/etc/ssh/sshd_config.d/10-ariadnev-hardening.conf`), **không** phải bởi `ufw` (`ts-input` chạy ở đầu `INPUT`). Không cổng SSH nào mở trên LAN hay WAN (`ufw` mặc định `DROP`, không có luật cho cổng `22`).

## 4. Nhịp cập nhật (Q4)

Arch / Omarchy không có `unattended-upgrades`, và chạy `pacman -Syu` không người trực là không an toàn. Nhịp cập nhật:
1. Hằng tuần chủ dự án chạy `ssh -t vchun-hp 'sudo pacman -Syu'` (không bao giờ trong lúc triển khai), cộng timer người dùng hằng tuần `ariadnev-host-audit` (`checkupdates` + `arch-audit`, thêm ở Phase 11) báo lỗi rõ ràng khi có khuyến cáo.
2. Tag và digest của ảnh container (`Dockerfile`, `deploy/hp/compose.yaml`) được cập nhật thủ công theo DEP-05.
3. LUKS đòi nhập passphrase tại màn hình khi khởi động lại sau cập nhật kernel (rủi ro tồn dư đã chấp nhận `Q8`).

## 5. Mô hình đe doạ

### Tài sản
- **PostgreSQL production (`platform`, `feed`, `identity`, `ingestion`)**: các dòng tài khoản liên kết GitHub, refresh token, vòng khoá Data Protection (mã hoá bằng chứng chỉ từ Phase 5), dữ liệu feed.
- **Vật liệu ký và mã hoá**: chứng chỉ PKCS#12 ký và mã hoá của OpenIddict, chứng chỉ Data Protection, `ARIADNEV_PROD_WEB_CLIENT_SECRET`, secret OAuth GitHub, token Cloudflare Tunnel.
- **Toàn bộ `ak` vault đồng bộ của chủ dự án (428 mục)**: lưu trong gnome-keyring không mật khẩu phía sau LUKS (`Q2 = synced keychain`, `Q11` đã chấp nhận cho cột mốc riêng tư), mọi tiến trình chạy dưới `vchun-hp` đều đọc được.
- **LAN và các máy trong tailnet của chủ dự án**: `192.168.1.0/24` và các máy tailnet liệt kê ở trên.

### Điểm vào
- HTTPS công khai (`feed-api.ariadnev.com`) qua biên Cloudflare -> tunnel `cloudflared` chiều ra -> chỉ tới `api:8080`.
- Callback OAuth GitHub (`/v1/connect/github/callback`).
- Việc `ingestion` tải feed ra ngoài (mạng `egress`, được bảo vệ bằng kiểm tra SSRF của `AddressGuard` cộng `O-8b`).
- SSH qua Tailscale (`ts-input`, chỉ xác thực bằng khoá).
- Tài khoản người dùng cục bộ `vchun-hp` (chạy container của stack, sao lưu và các phiên agent AI; thuộc nhóm `docker`).
- Tài khoản Cloudflare và GitHub (do chủ dự án kiểm soát).
- Chuỗi cung ứng phần mềm (tệp lock của NuGet, ảnh nền/dịch vụ ghim theo digest, bản phát hành có ký).

### Tầm với của kẻ tấn công

| Điểm xuất phát | Kẻ tấn công có thể với tới |
|---|---|
| Internet | Chỉ các tuyến API công khai (`/v1`, `/v1/feed/*`, `/v1/me`, `/v1/connect/*`, `/v1/health`, `/v1/alive`) qua Cloudflare. Cổng quản trị (`8081`), readiness (`/v1/health/ready`), OpenAPI, Scalar, DB, RabbitMQ, Valkey và Grafana (`127.0.0.1:13000`) không bao giờ mở công khai. |
| `api` bị xâm nhập | Các dịch vụ trên mạng `data` (`postgres` với `ariadnev_app` không phải superuser, `rabbitmq`, `valkey`, `otel-lgtm`, gRPC của `ingestion`), mạng `edge` (`cloudflared`) và HTTPS chiều ra (cần cho OAuth GitHub). Bị `O-8b` + `ariadnev-container-tailnet-drop.service` chặn tới LAN (`192.168.0.0/16`), `10.0.0.0/8`, tailnet (`100.64.0.0/10`) và link-local (`169.254.0.0/16`). `INPUT` của máy chủ chỉ cho phép container truy vấn DNS (`172.17.0.1:53/udp`). |
| `ingestion` bị xâm nhập | Các dịch vụ trên mạng `data` và việc tải feed ra ngoài trên `egress`. Bị chặn tới LAN, tailnet và link-local ở lớp tường lửa kernel (`O-8b`), ngoài `AddressGuard` ở lớp ứng dụng. |
| `cloudflared` bị xâm nhập | Mạng `edge` (`api:8080`) và biên Cloudflare chiều ra. Bị `O-8b` chặn tới LAN, tailnet và link-local. |
| Tài khoản Cloudflare bị xâm nhập | Chỉ định tuyến được tới các địa chỉ mà `cloudflared` với tới (`api:8080` và Internet công cộng). `O-8b` chặn việc định tuyến thiết bị LAN hay tailnet qua tunnel. |
| Token tunnel bị đánh cắp | Có thể đăng ký connector giả cho `feed-api.ariadnev.com`; giảm thiểu bằng cách xoay vòng token trên trang quản trị Cloudflare và triển khai lại (`O-4a`/`O-4b`). |
| Thiết bị trong LAN | Không có gì đang nghe trên LAN (`ufw` `DROP` chiều vào, LocalSend `53317` đã đóng bởi `O-8c`). |
| Tiến trình cục bộ dưới `vchun-hp` | **Mọi thứ trên HP**: Docker socket (nhóm `docker` tương đương root), hệ thống tệp/`/proc` của container, bản sao lưu và cả 428 mục trong keyring không mật khẩu đã đồng bộ (`Q3`, `Q11`). |

### Biện pháp giảm thiểu và rủi ro tồn dư
- **Nới `read_only` của container (thử nghiệm Phase 1, F2):** Docker Compose 5.6.1 từ chối Compose secret lấy nguồn từ `environment:` khi đặt `read_only: true` (`file is the sole supported option`). Các container nhận secret (`api`, `ingestion`, `migrate`, `postgres`, `rabbitmq`, `valkey`, `cloudflared`) chạy với `read_only: false` nhưng vẫn giữ `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]`, `tmpfs: [/tmp]` và UID container không phải root.
- **Nạp secret qua gói tạm thời (`Q6`):** Vì `ak secrets run --env` giới hạn 16 cặp, từ chối thư mục không phải AK và chặn `agy`, các lượt triển khai có người trực dùng `ak secrets bundle keygen` + `ak secrets bundle create` + `ak secrets run --bundle` rồi `shred -u` ngay khoá và gói tạm sau `docker compose up -d`. Lúc khởi động máy không bao giờ gọi `ak` mà dùng lại các container sẵn có.
- **Nhóm `docker` và toàn bộ vault đồng bộ (`Q2`, `Q3`, `Q11`):** Được chấp nhận cho cột mốc riêng tư (`Q2` giữ ref production trong keychain đồng bộ; `Q3`/`Q11` để việc host dưới `vchun-hp`). Trước khi mở công chúng, chuyển việc host sang một user dịch vụ riêng chạy Docker rootless với vault không đồng bộ.
- **Các rủi ro tồn dư đã chấp nhận khác:** access token JWT tự chứa còn hiệu lực 15 phút sau khi thu hồi (ADR 0027); cấu hình Cloudflare thủ công so với OpenTofu (ADR 0016 / cổng Giai đoạn 9); sao lưu trên một ổ đĩa cho tới khi có bản sao R2 ngoài máy (`Q9`); Wi-Fi / pin laptop / mở khoá LUKS thủ công tại màn hình (`Q8`); giới hạn tần suất được đo lại khi Workers BFF chạy thật.
