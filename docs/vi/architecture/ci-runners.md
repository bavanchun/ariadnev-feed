---
source: docs/architecture/ci-runners.md
source_sha256: fb8ea16b2fe2dd6d29377a8dd4b7133789d0bd66a653b7bfeccb4adcb1686797
---

# Sổ tay vận hành CI runner

Sổ tay vận hành cho các GitHub Actions runner tự host dùng một lần chạy trên máy trạm ASUS Arch/Omarchy của chủ dự án (`vchun-asus`). Xem [ADR 0033](../adr/0033-run-ci-on-self-hosted-runners.md) để biết quyết định kiến trúc và các đánh đổi liên quan.

## Bố cục trên ASUS (`vchun-asus`)

Máy chủ (`vchun-asus`, 8 nhân CPU, 31 GiB RAM) chạy tải công việc CI song song với các tải công việc sẵn có của máy trạm trên Docker hệ thống theo cơ chế tách biệt hai người dùng:

- **Bộ điều phối (`vchun`):** Chạy unit `ariadnev-runner-dispatcher.service` dưới `systemd --user`. Thăm dò các workflow đang chờ trên cả bốn kho mã (`bavanchun/ariadnev-feed`, `bavanchun/ariadnev-feed-backend`, `bavanchun/ariadnev-feed-frontend` và `bavanchun/ariadnev-feed-infra`) qua `gh` bằng yêu cầu có điều kiện `ETag` (`If-None-Match`). Khi một kho có lượt chạy đang xếp hàng và còn khe trống, bộ điều phối xin token đăng ký dùng một lần rồi truyền thẳng qua stdin bằng khoá SSH giới hạn localhost (`from="127.0.0.1,::1",no-pty`) tới `/home/gh-runner/bin/run-slot.sh`.
- **Tài khoản runner cô lập (`gh-runner`):** Người dùng không đặc quyền, không nằm trong nhóm `docker` và `wheel`, thư mục gốc `0700`, `subuid`/`subgid` `165536:65536` và đã bật systemd `linger`. Chạy daemon Docker rootless riêng (`docker-rootless-extras 29.9.2`, `slirp4netns`) trong phiên user systemd của `gh-runner`.
- **Các khe chạy dùng một lần (`slot-1`..`slot-3`):** Tối đa 3 khe đồng thời khởi chạy container từ ảnh runner Ubuntu 24.04 ghim theo digest (`actions/runner v2.338.2`, `docker 29.9.2` CLI tĩnh, `docker/buildx v0.39.1`, `shellcheck 0.11.0`, `.NET` và thư viện hệ điều hành cho Chromium). Mỗi runner đăng ký với `--ephemeral` và nhãn `ariadnev` (`runs-on: [self-hosted, ariadnev]`), gắn `docker.sock` rootless của `gh-runner` kèm `--network host` (`TESTCONTAINERS_HOST_OVERRIDE=127.0.0.1`) và đường dẫn thư mục làm việc của khe giống hệt nhau giữa máy chủ và container cho các container anh em, chạy xong một job rồi thoát.

## Đường dẫn trên máy chủ

| Đường dẫn | Chủ sở hữu | Mục đích |
|---|---|---|
| `/home/vchun/.local/share/ariadnev-runners/` | `vchun` | Script bộ điều phối (`dispatcher.py`) và thư mục nguồn triển khai gói runner |
| `/home/vchun/.ssh/ariadnev_gh_runner_ed25519` | `vchun` | Khoá SSH riêng giới hạn localhost dùng để gọi `run-slot.sh` dưới quyền `gh-runner` |
| `/home/vchun/.config/systemd/user/ariadnev-runner-dispatcher.service` | `vchun` | Unit `systemd --user` chạy bộ điều phối thăm dò ETag |
| `/home/gh-runner/.local/share/ariadnev-runners/` | `gh-runner` | Ngữ cảnh build `Dockerfile`, `runner-entrypoint.sh` và script cài đặt rootless |
| `/home/gh-runner/bin/run-slot.sh` | `gh-runner` | Script khởi chạy khe dùng một lần; đọc token đăng ký từ stdin và bật một container runner |
| `/home/gh-runner/.config/systemd/user/docker.service.d/10-ariadnev.conf` | `gh-runner` | Cấu hình drop-in `systemd --user` cho daemon Docker rootless của `gh-runner` |
| `/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf` | `root` | Giới hạn tài nguyên cgroup v2 của systemd cho user slice `gh-runner` (`<uid>` lấy từ `id -u gh-runner`) |

## Giới hạn tài nguyên và quy tắc an toàn

User slice của `gh-runner` (`/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf`) giới hạn tổng mức tiêu thụ tài nguyên CI trên mọi khe và container anh em:

- `MemoryMax=12G`
- `MemorySwapMax=2G`
- `CPUQuota=600%`
- `TasksMax=4096`

Mỗi container khe còn áp giới hạn riêng `--memory=4g --cpus=2` (tối đa 3 khe đồng thời: `slot-1` tới `slot-3`).

**Quy tắc cô lập Docker hệ thống:** Các tải công việc sẵn có của máy trạm chạy trên Docker hệ thống (`/var/run/docker.sock`). **Không bao giờ** chạy `docker system prune` hay bất kỳ lệnh dọn container, ảnh hoặc volume nào lên Docker hệ thống, và **không bao giờ** gắn hay trỏ công cụ runner vào `/var/run/docker.sock`. Luôn kiểm tra, dọn dẹp hoặc build ảnh riêng trên socket Docker rootless của `gh-runner` (`/run/user/<uid>/docker.sock`).

## Các lệnh vận hành

### Kiểm tra bộ điều phối và giới hạn slice

Chạy dưới tài khoản `vchun` trên `vchun-asus`:

```bash
systemctl --user status ariadnev-runner-dispatcher.service
journalctl --user -u ariadnev-runner-dispatcher.service -n 100 --no-pager

GH_UID=$(id -u gh-runner)
systemctl status "user-${GH_UID}.slice"
cat "/etc/systemd/system/user-${GH_UID}.slice.d/50-ariadnev-limits.conf"
```

### Kiểm tra Docker rootless của `gh-runner` và các container khe đang chạy

Trỏ tường minh vào phiên người dùng và socket rootless của `gh-runner`:

```bash
GH_UID=$(id -u gh-runner)
sudo machinectl shell gh-runner@ /usr/bin/systemctl --user status docker.service
sudo machinectl shell gh-runner@ /usr/bin/env \
  DOCKER_HOST="unix:///run/user/${GH_UID}/docker.sock" \
  docker ps -a
```

Để dọn các container đã dừng hoặc ảnh treo chỉ bên trong daemon rootless của `gh-runner`:

```bash
sudo machinectl shell gh-runner@
# Bên trong shell gh-runner (xác nhận đúng socket trước khi dọn):
export DOCKER_HOST="unix:///run/user/$(id -u)/docker.sock"
docker info --format '{{.SecurityOptions}}'
docker container prune -f
docker image prune -f
```

### Khởi động lại dịch vụ

```bash
# Khởi động lại bộ điều phối ETag (dưới tài khoản vchun)
systemctl --user restart ariadnev-runner-dispatcher.service

# Khởi động lại daemon Docker rootless của gh-runner (dừng các khe runner đang chạy)
sudo machinectl shell gh-runner@ /usr/bin/systemctl --user restart docker.service
```

### Build lại ảnh runner

Cập nhật digest và checksum SHA-256 trong [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md) trước (CORE-09, DEP-05), cập nhật `/home/gh-runner/.local/share/ariadnev-runners/Dockerfile`, rồi build riêng trên daemon Docker rootless của `gh-runner` (chỉ truyền thư mục ngữ cảnh build, không truyền khoá SSH của máy chủ):

```bash
GH_UID=$(id -u gh-runner)
sudo machinectl shell gh-runner@ /usr/bin/env \
  DOCKER_HOST="unix:///run/user/${GH_UID}/docker.sock" \
  docker build --pull -t ariadnev-gh-runner:24.04 /home/gh-runner/.local/share/ariadnev-runners
```

### Đăng ký thủ công một khe đơn lẻ

Chỉ dùng khi gỡ lỗi một khe riêng ngoài bộ điều phối. Kiểm tra đường dẫn khoá SSH chính xác trong `/home/vchun/.config/systemd/user/ariadnev-runner-dispatcher.service`, rồi truyền thẳng token đăng ký qua stdin mà không in ra, ghi log hay lưu vào biến xuất hoặc tham số dòng lệnh (CORE-06):

```bash
# <repo> là một trong: ariadnev-feed, ariadnev-feed-backend, ariadnev-feed-frontend, ariadnev-feed-infra
# <slot> là 1, 2 hoặc 3
gh api -X POST "repos/bavanchun/<repo>/actions/runners/registration-token" --jq '.token' \
  | ssh -T -i /home/vchun/.ssh/ariadnev_gh_runner_ed25519 gh-runner@127.0.0.1 \
    "/home/gh-runner/bin/run-slot.sh <slot> bavanchun/<repo>"
```
