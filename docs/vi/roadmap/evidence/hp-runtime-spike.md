---
source: docs/roadmap/evidence/hp-runtime-spike.md
source_sha256: d67d8ef07a7b61fb1e36bed507a4a4fe2ccf5c1fb7b964f6c440a2503c51883d
---

# Báo cáo thử nghiệm runtime: host backend trên HP phía sau Cloudflare Tunnel

Ngày: 2026-11-24 (Asia/Saigon). Thực hiện trên `vchun-hp` (`Docker 29.9.2`, `Compose 5.6.1`, `ak 3.3.0-beta.3`).
Không thay đổi mã nguồn nào của repo, không in giá trị secret nào, và mọi tài nguyên dùng một lần đã được xoá (`0` container, `0` volume, `0` mạng, `0` ref vault của thử nghiệm).

## Tóm tắt các bước

| Bước | Chủ đề | Kết quả | Ghi chú |
|---|---|---|---|
| 1 | Dải mạng, DNS và cách ly (F1) | **pass** | `spike-edge` (`172.30.235.0/24`) phân giải được `github.com` (`HTTP/2 200`); `spike-data` (`internal`, `172.30.236.0/24`) lỗi cả hai (`getent` 2, `curl` 6) |
| 2 | Compose secret trong container đã tăng cường bảo mật (F2) | **đã dùng phương án dự phòng (`read_only: false` trên dịch vụ nhận secret)**; **việc nạp từ vault bị chặn với `ak secrets run` trực tiếp, đã kiểm chứng qua `ak secrets bundle`** | Compose 5.6.1 từ chối secret `environment:` khi `read_only: true`; `read_only: false` + `cap_drop: [ALL]` + `no-new-privileges:true` + `user:` không phải root thành công với cả 23 secret (gồm `s23` 5068 B) |
| 3 | Quy tắc nhiều ref, `--project` và adapter của `ak` (F3) | **bị chặn / cần đổi kế hoạch** | `ak secrets run` giới hạn `--env` ở **16 cặp** (`rc=2`), từ chối đường dẫn không phải AK như `~/srv/ariadnev-feed` (`rc=2`) và từ chối `agy` không được ghim (`rc=6`); `ak secrets bundle` + `run --bundle` chuyển đủ cả 23 ref một cách sạch sẽ |
| 4 | Kiểm tra vault không người trực qua `systemd-run --user` | **pass** (bị từ chối đúng như mong đợi) | Lỗi với `rc=6` (`caller process could not be resolved: pid 696: read /proc/696/exe: permission denied`); lúc khởi động máy tuyệt đối không được gọi `ak` |
| 5 | Khởi động không có `-f` / biến môi trường và tự khởi động lại khi crash (F16) | **pass** (có lưu ý về sắc thái của `docker kill`) | `compose stop` + `start` (không `-f`, không env, không `ak`) giữ được `/run/secrets/s01` (32 B); `exit 1` khác 0 được khởi động lại (`restarts=1`, `status=running`), còn `docker kill` do người vận hành chạy không tự khởi động lại (`restarts=0`) |
| 6 | Profile khi `compose start` không có `-f` | **pass** (phát hiện một hành vi Compose quan trọng) | `compose -p ariadnev-spike start` (không `-f`, không `--profile`) cũng start container thuộc profile `public`; `tunnel-off.sh` / `ariadnev-feed.service` phải tính đến điều này |
| 7 | Xác thực cục bộ của Postgres và quyền sở hữu bản dump | **pass** | `pg_dump -U postgres -Fc postgres` thành công không cần mật khẩu; tệp trên máy chủ thuộc `vchun-hp:vchun-hp` (mode `644`, `1105` B); `pg_restore --list` thành công |
| 8 | Tệp secret của RabbitMQ và Valkey | **đã dùng phương án dự phòng cho RabbitMQ; pass cho Valkey** | `rabbitmq:4.3.7` từ chối `RABBITMQ_DEFAULT_PASS_FILE` (`exit 1`); wrapper ghi `/etc/rabbitmq/conf.d/20-secrets.conf` (`chown rabbitmq:rabbitmq`, `umask 077`) + `change_password` đạt; Valkey `--requirepass` + `REDISCLI_AUTH` đạt |
| 9 | Lưu giữ của `otel-lgtm` và RAM nhàn rỗi 5 phút | **pass trên `spike-data`** | Lỗi với `network_mode: none` (Pyroscope thoát); trên `spike-data` (`internal`), cả 6 thành phần chạy khoẻ ở mức **`583.9 MiB / 1 GiB (57.02%)`** sau **305 s** |
| 10 | Tầm với LAN và tailnet ở đường cơ sở (F6, F7) | **pass** (có ghi chú đường cơ sở dự phòng cho LAN) | Các máy tailnet `100.107.130.68:22` và `100.69.28.98:22` đều kết nối được từ `spike-edge`; `192.168.1.1` hết thời gian chờ HTTP/HTTPS từ cả `spike-edge` lẫn chính máy HP; `/etc/ufw/after.rules` vẫn trả về sớm mọi nguồn riêng tư trong `DOCKER-USER` |
| 11 | DNS theo tên dịch vụ và kiểm tra `cloudflared` | **pass** | `getent hosts api` phân giải ra `172.30.235.2` (`O-5` dùng `api:8080`); `cloudflared` chạy dưới `65532:65532`, tôn trọng `$TUNNEL_TOKEN_FILE` và có sẵn `cloudflared tunnel ready` |
| 12 | Phạm vi đồng bộ vault (Q2) | **pass** | `ak secrets set` không có cờ loại trừ khỏi đồng bộ theo từng ref (`--no-push` chỉ hoãn lần đẩy nền tới lần `ak secrets sync now` kế tiếp); `--backend file` không bao giờ được đẩy nền |
| 13 | Dọn dẹp và kiểm chứng | **pass** | Cả 4 kiểm tra trả `0` (`containers=0`, `volumes=0`, `networks=0`, số ref `ARIADNEV_SPIKE_PROBE`=`0`) |

---

## Bằng chứng chi tiết

### Bước 1 — Dải mạng, DNS và cách ly nội bộ (F1)
- Kiểm tra máy chủ trước khi tạo mạng: `ip route` cho thấy `192.168.1.0/24 dev wlo1` và `172.17.0.0/16 dev docker0`; `docker network ls` chỉ có `bridge`, `host`, `none`. Không trùng chút nào với `172.30.224.0/19`.
- Tạo `spike-edge` (`bridge`, `172.30.235.0/24`) và `spike-data` (`bridge`, `--internal`, `172.30.236.0/24`).
- `spike-edge`: `getent hosts github.com` -> `140.82.121.3`; `curl -sSI https://github.com` -> `HTTP/2 200`.
- `spike-data`: `getent hosts github.com` -> thoát `2`; `curl -m 5 -sSI https://github.com` -> thoát `6` (`Could not resolve host: github.com`).

### Bước 2 và 3 — rootfs `read_only`, 23 secret và `ak secrets run` so với `ak secrets bundle` (F2, F3)
1. **Thử Compose `read_only: true` (`probe.yaml`):** Lỗi ngay khi `up -d` với mã thoát `1`:
   `cannot create secret "ariadnev-spike_s01" in read-only service cf: \`file\` is the sole supported option`.
   Docker Compose 5.6.1 từ chối secret lấy nguồn từ `environment:` bất cứ khi nào dịch vụ đó đặt `read_only: true`.
2. **Phương án dự phòng được chấp nhận (`probe-rw.yaml`):** Đặt `read_only: false` trên `aspnet`, `cf` và `valkey` (vẫn giữ `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]`, `tmpfs: [/tmp]` và `user:` không phải root `"1654:1654"` / `"999:999"`) thành công với cả 23 secret (`s01`..`s22` 32 B, `s23` 5068 B). Metadata lấy qua `docker cp <ctr>:/run/secrets/<name> - | tar -tvf -`:
   - `aspnet`: `-r--r--r-- 0/0 32 s01`, `-r--r--r-- 0/0 5068 s23`
   - `cf`: `-r--r--r-- 0/0 32 s01`, `-r--r--r-- 0/0 5068 s23`
   - `valkey`: `-r--r--r-- 0/0 32 s01`
   Mọi tệp đều là `0444` ai cũng đọc được, nên các UID không phải root `1654`, `65532` và `999` đọc được sạch sẽ.
3. **Các ràng buộc của `ak secrets run` phát hiện được (`ak 3.3.0-beta.3`):**
   - **Tối đa 16 cặp `--env`:** Truyền 23 cờ `--env` lỗi ngay với mã thoát `2`: `Error: secrets run: at most 16 --env pairs`.
   - **Kiểm tra slot project của AK:** Truyền `--project /home/vchun-hp/srv/ariadnev-feed` hoặc `--project .../AriadnevFeed/backend` lỗi với mã thoát `2`: `project "..." is not inside an AK project; pass a project directory or "default"`. `ak projects list` báo `No projects registered yet.`
   - **Kiểm tra adapter của tiến trình gọi dưới `agy`:** Thử `<=16` cặp `--env` với `--project default` (và từ cwd của workspace không có `--project`) lỗi với mã thoát `6`: `Error: secrets run: secrets: no pinned adapter above the wrapper processes that spawned ak (walked pids [173766 159518 3534])` vì `agy` (`1.5.15`) được khởi động trực tiếp trong Herdr thay vì qua wrapper adapter của `ak`.
4. **Phương án thay thế đã kiểm chứng đầu cuối (`ak secrets bundle`):**
   - Sinh khoá `age` tạm thời (`ak secrets bundle keygen`) và niêm phong cả 23 ref `ARIADNEV_SPIKE_PROBE_*` vào một gói 0600 (`ak secrets bundle create --profile ariadnev-spike`): thoát `0`, `[OK] wrote .../spike.akv: 23 secrets for profile ariadnev-spike`.
   - Chạy `AK_CI_DECRYPT_KEY="$(cat spike.key)" ak secrets run --bundle spike.akv --profile ariadnev-spike -- /usr/bin/docker compose -p ariadnev-spike -f probe-rw.yaml up -d`: thoát `0`. Mọi tệp `/run/secrets/s01` (32 B) và `/run/secrets/s23` (5068 B) được kiểm chứng trên `aspnet`, `cf` và `valkey`. Khoá và gói tạm bị huỷ ngay (`shred -u`).

### Bước 4 — Kiểm tra không người trực qua `systemd-run --user`
- `systemd-run --user --wait --collect --pipe -- ak secrets run --project default --purpose ariadnev-feed-spike --env S01=ARIADNEV_SPIKE_PROBE_01 -- /usr/bin/docker version`
- Lỗi với mã thoát `6`: `Error: secrets run: secrets: caller process could not be resolved: pid 696: read /proc/696/exe: readlink /proc/696/exe: permission denied`.

### Bước 5 và Bước 6 — Khởi động không có `-f`, tự khởi động lại khi crash và profile (F16)
- `docker compose -p ariadnev-spike stop valkey` rồi `docker compose -p ariadnev-spike start valkey` (không `-f`, không biến môi trường, không `ak`) khởi động lại `valkey` và giữ được `/run/secrets/s01` (`-r--r--r-- 0/0 32 s01`).
- **Kiểm tra tự khởi động lại khi crash:** `docker kill` do người vận hành chạy lên container `restart: unless-stopped` để nó ở trạng thái `exited` (`exit=137`, `restarts=0`) vì Docker coi `docker kill` là lệnh dừng tường minh. Một lần tiến trình thật thoát khác 0 (`exit 1`) dưới `restart: unless-stopped` được tự động khởi động lại (`status=running`, `restarts=1`, `exit=0`).
- **Profile không có `-f`:** Chạy `docker compose -p ariadnev-spike start` (KHÔNG có `-f` và KHÔNG có `--profile`) start cả `pub-dummy` (`profiles: ["public"]`) cùng `valkey`, `aspnet` và `cf`. `docker compose start` start mọi container sẵn có trong project bất kể profile.

### Bước 7 — Xác thực cục bộ của Postgres và quyền sở hữu bản dump
- `pgvector/pgvector:0.8.7-pg18` với `POSTGRES_PASSWORD_FILE: /run/secrets/pg_pass` và volume gắn tại `/var/lib/postgresql` đạt `Healthy` sau 2,9 s.
- `docker exec <ctr> pg_dump -U postgres -Fc postgres > pg.dump` chạy được không cần mật khẩu; tệp trên máy chủ là `vchun-hp:vchun-hp`, mode `644`, `1105` byte (`backup.sh` đặt `umask 077` để có `0600`). `docker exec -i <ctr> pg_restore --list < pg.dump` thành công.

### Bước 8 — Tệp secret của RabbitMQ và Valkey
- **RabbitMQ (`rabbitmq:4.3.7`):** `RABBITMQ_DEFAULT_PASS_FILE` làm khởi động thất bại (`exit 1`: `error: RABBITMQ_DEFAULT_PASS_FILE is set but deprecated`).
  - Cách chạy được đã kiểm chứng: entrypoint của container (`umask 077`, `chown rabbitmq:rabbitmq`) ghi `default_user = ...` và `default_pass = $(cat /run/secrets/rmq_pass)` vào `/etc/rabbitmq/conf.d/20-secrets.conf`, rồi `exec docker-entrypoint.sh rabbitmq-server`. Container đạt `Healthy` sau 3,4 s. `rabbitmqctl authenticate_user`, `rabbitmqctl change_password` và việc từ chối mật khẩu cũ đều đạt.
- **Valkey (`valkey/valkey:9.2.0`):** `valkey-server --requirepass "$(cat /run/secrets/valkey_pass)"` và `REDISCLI_AUTH="$(cat /run/secrets/valkey_pass)" valkey-cli ping` trả `PONG`; `valkey-cli ping` không xác thực trả `NOAUTH Authentication required.`.

### Bước 9 — Lưu giữ của `otel-lgtm` và phép đo 5 phút nhàn rỗi
- Khởi động `grafana/otel-lgtm:0.41.1` (`mem_limit: 1g`) với `network_mode: none` thất bại (`exit 1`: `Pyroscope exited before the stack became ready`). Khởi động trên `spike-data` (`internal: true`, không có đường ra) thành công sạch sẽ: cả 6 dịch vụ (`Prometheus`, `Otelcol`, `Tempo`, `Loki`, `Pyroscope`, `Grafana`) sẵn sàng sau 11 s.
- Sau **305 s** nhàn rỗi trên `spike-data`: `status=running health=healthy`, `docker stats --no-stream`: **`583.9 MiB / 1 GiB (57.02%)`**, `CPU 2.74%`, `196` PID.
- Cơ chế lưu giữ và phân tích bên trong `0.41.1`:
  - Prometheus: `PROMETHEUS_EXTRA_ARGS=--storage.tsdb.retention.time=7d` (đã kiểm chứng trong `/otel-lgtm/run-prometheus.sh`).
  - Tắt phân tích của Grafana: `GF_ANALYTICS_REPORTING_ENABLED=false` và `GF_ANALYTICS_CHECK_FOR_UPDATES=false` (khớp dòng 396, 406 của `/otel-lgtm/grafana/conf/defaults.ini`).
  - Loki và Tempo: `/otel-lgtm/loki-config.yaml` và `/otel-lgtm/tempo-config.yaml` không đọc trực tiếp thời gian lưu giữ từ biến môi trường; Phase 8 mount/ghi đè các đoạn cấu hình riêng (hoặc đặt `limits_config.retention_period: 168h` + `compactor.retention_enabled: true` cho Loki và `compactor.compaction.block_retention: 72h` cho Tempo qua `LOKI_EXTRA_ARGS` / `TEMPO_EXTRA_ARGS` hoặc tệp cấu hình chỉ đọc).

### Bước 10 — Tầm với LAN và tailnet ở đường cơ sở (F6, F7)
- Từ `spike-edge`:
  - Tailnet `100.107.130.68:22` (`hoangs-macbook-pro`) và `100.69.28.98:22` (`vchun-asus`) đều **kết nối được** (nhận banner SSH, xác nhận hiện nay container với tới tailnet và chứng minh cần `O-8b`).
  - `http://192.168.1.1/` và `https://192.168.1.1/` hết thời gian chờ (`curl` thoát `28`) từ cả `spike-edge` lẫn chính máy HP (router không phục vụ HTTP/HTTPS trên `192.168.1.1`). Theo phương án dự phòng của Bước 10, `ip route` (`192.168.1.0/24 dev wlo1`) và `/etc/ufw/after.rules` (`-A DOCKER-USER -j RETURN -s 10.0.0.0/8`, `-s 172.16.0.0/12`, `-s 192.168.0.0/16`) xác nhận việc chuyển tiếp từ container sang LAN hiện đang được cho phép ở lớp tường lửa và vẫn cần `O-8b`.

### Bước 11 — DNS theo tên dịch vụ và `cloudflared`
- Trên `spike-edge`, `getent hosts api` từ container thứ hai phân giải ra `172.30.235.2 api` qua DNS nhúng của Docker (`O-5` dùng `http://api:8080`).
- `cloudflare/cloudflared:2026.11.2`: `User=65532:65532`, `Entrypoint=["cloudflared"]`, tôn trọng `--token-file` / `$TUNNEL_TOKEN_FILE` và có sẵn `cloudflared tunnel ready` (đọc `/ready` trên `$TUNNEL_METRICS`, không cần `curl`).

### Bước 12 — Phạm vi đồng bộ vault (Q2)
- `ak secrets set --help --all` không có cờ "không đồng bộ" theo từng ref (`--no-push` và `AGENTKIT_SECRETS_AUTO_PUSH=0` chỉ bỏ qua lượt `ak secrets sync now` chạy nền ngay lập tức; ref vẫn đồng bộ ở lần `ak secrets sync now` kế tiếp).
- `--backend file` (vault dạng tệp mã hoá bằng age) không bao giờ được `ak secrets set` đẩy nền, dù `ak secrets sync enable` có thể đồng bộ bất kỳ backend nào đang được cấu hình.

### Bước 13 — Dọn dẹp và kiểm chứng
```text
val_containers=0
val_volumes=0
val_networks=0
val_refs=0
```

---

## Các nội dung kế hoạch thay đổi theo bằng chứng thử nghiệm

1. **Compose `read_only` trên dịch vụ nhận secret (F2 -> Phase 2, 3, 8):** Compose 5.6.1 từ chối `read_only: true` với secret lấy nguồn từ `environment:`. Phase 8 phải đặt `read_only: false` trên các dịch vụ nhận Compose `secrets:` (`api`, `ingestion`, `migrate`, `rabbitmq`, `valkey`, `postgres`, `cloudflared`), vẫn giữ `cap_drop: [ALL]`, `no-new-privileges:true`, `tmpfs: [/tmp]` và user không phải root; ADR ở Phase 2 và mô hình đe doạ ở Phase 3 ghi lại điều này.
2. **Cơ chế chuyển secret (giới hạn 16 `--env` của `ak secrets run`, quy tắc `--project` và kiểm tra adapter `agy` -> Phase 8, 10, 13, Q6):**
   - `ak secrets run` chấp nhận tối đa **16 cặp `--env`** mỗi lần gọi, từ chối đường dẫn chưa đăng ký như `~/srv/ariadnev-feed` và trả `rc=6` khi được gọi từ `agy` không được ghim.
   - Hai đường khả thi trước Phase 8:
     - **(a) `ak secrets run` hai giai đoạn (<=16 cặp `--env` mỗi lần gọi) do chủ dự án chạy (`O-3` trong terminal của chủ dự án) HOẶC với `ak projects add` / `--project default`:** đòi hỏi bảo đảm `api` không bao giờ vượt quá 16 secret qua env, kể cả khi xoay chứng chỉ (ví dụ xoay mỗi lần một loại chứng chỉ, hoặc gộp các chuỗi kết nối/chứng chỉ `DEPLOY_*`).
     - **(b) `ak secrets bundle` (`--bundle` + `AK_CI_DECRYPT_KEY` hoặc passphrase do chủ dự án nhập, Q6):** đã kiểm chứng là chuyển được cả 23 secret cùng lúc mà không bị giới hạn 16 `--env`, không cần sổ đăng ký `--project` hay kiểm tra adapter, với khoá/gói tạm bị huỷ ngay sau `compose up -d`.
3. **Công tắc ngắt so với `docker compose start` không có `-f` (Bước 6 -> Phase 10):** Vì `docker compose -p ariadnev-feed start` (không `-f`) start **mọi** container sẵn có kể cả `profiles: ["public"]`, `tunnel-off.sh` phải dừng **và xoá** container `cloudflared` (`docker compose -p ariadnev-feed rm -sf cloudflared`) và `ariadnev-feed.service` phải `start` tường minh chỉ các dịch vụ riêng tư (`postgres rabbitmq valkey otel-lgtm api ingestion`), còn `ariadnev-feed-tunnel.service` dùng `docker compose ... --profile public up -d --no-recreate cloudflared` hoặc chỉ start `cloudflared` khi có `state/public-enabled`.
4. **Tệp mật khẩu của RabbitMQ 4.3.7 (Bước 8 -> Phase 8):** Bỏ `RABBITMQ_DEFAULT_PASS_FILE` (đã lỗi thời/bị từ chối ở 4.3.7). Dùng một wrapper entrypoint gọn nhẹ (mode `077`, `chown rabbitmq:rabbitmq`) ghi `/etc/rabbitmq/conf.d/20-secrets.conf` từ `/run/secrets/rmq_pass`, rồi `exec docker-entrypoint.sh rabbitmq-server`.
5. **Mạng và lưu giữ của `otel-lgtm` (Bước 9 -> Phase 8):** Gắn `otel-lgtm` vào `data` (không bao giờ dùng `network_mode: none`), đặt `PROMETHEUS_EXTRA_ARGS=--storage.tsdb.retention.time=7d`, `GF_ANALYTICS_REPORTING_ENABLED=false`, `GF_ANALYTICS_CHECK_FOR_UPDATES=false`, và cung cấp cấu hình ghi đè thời gian lưu giữ cho Loki (`168h`) và Tempo (`72h`).
6. **Kiểm tra đường cơ sở LAN (Bước 10 -> Phase 3, 8, 13):** `192.168.1.1` không có listener HTTP/HTTPS, nên `curl http://192.168.1.1/` không phân biệt được trước `O-8b` và sau `O-8b`. Dùng TCP `:22` của máy trong tailnet (`100.107.130.68:22`) cùng `DOCKER-USER` của `ufw`/`iptables` và đầu ra `O-8a` làm bằng chứng cách ly cho Phase 3/8/13 (hoặc thử một cổng TCP LAN thật nếu trong LAN có).
7. **Đồng bộ vault (Bước 12 -> ADR ở Phase 2 và `Q2` ở Phase 13):** Xác nhận với chủ dự án xem ref production nằm trong keychain đồng bộ (đơn giản hơn; Mac tự động có `ARIADNEV_PROD_WEB_CLIENT_SECRET`) hay trong vault `--backend file` không đồng bộ trên HP (chỉ `WEB_CLIENT_SECRET` được chép sang Mac).
