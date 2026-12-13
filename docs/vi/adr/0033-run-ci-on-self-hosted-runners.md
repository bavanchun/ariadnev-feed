---
source: docs/adr/0033-run-ci-on-self-hosted-runners.md
source_sha256: 117b3d9acaa32af2d537614ef30b3bb9d78d6cfd1396626ce07f905ef44e4b5b
---

# 0033 Chạy CI trên các runner tự host dùng một lần trên ASUS

## Trạng thái

Đã chấp thuận ngày 2026-11-24 theo sự đồng ý của chủ dự án (`"Ừ nhỉ hợp lý đặt gh-runner trên máy asus đi"`, 2026-11-24 14:11 +07). Cập nhật [ADR 0003](0003-use-gitflow-and-github-pro.md).

Được [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) thay thế ngày 2026-12-13: việc cài lại máy ASUS ngày 2026-12-04 đã xoá toàn bộ runner, và CI chuyển sang runner `ubuntu-24.04` do GitHub host trong các repo công khai. Sổ tay vận hành runner và các pin của ảnh runner mà hồ sơ này trích dẫn đã ngừng sử dụng.

## Bối cảnh

Hạn mức phút chạy runner do GitHub Actions cung cấp trên tài khoản cá nhân dùng chung (`bavanchun`) đã dùng hết trên cả bốn kho mã (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend` và `ariadnev-feed-infra`). Vì `bavanchun` là tài khoản người dùng GitHub cá nhân chứ không phải GitHub Organization ([ADR 0003](0003-use-gitflow-and-github-pro.md)), việc đăng ký GitHub Actions runner phải thực hiện theo từng kho mã thay vì dùng chung ở cấp tổ chức.

Chủ dự án quyết định chạy CI trên máy trạm ASUS Arch/Omarchy của chủ dự án (`vchun-asus`, 8 nhân CPU, 31 GiB RAM) song song với các tải công việc sẵn có của máy trạm đang chạy trên Docker hệ thống, giữ chi phí CI đám mây bằng 0 mà vẫn cô lập các job CI khỏi daemon Docker chính và môi trường người dùng trên máy trạm.

## Quyết định

### Cô lập tài khoản máy chủ và Docker rootless

- Tạo tài khoản người dùng riêng không đặc quyền `gh-runner` trên ASUS (`vchun-asus`), không thuộc nhóm `docker` hay `wheel`, quyền thư mục gốc `0700`, dải UID/GID phụ (`subuid`/`subgid` `165536:65536`), và bật systemd `linger`.
- Chạy một daemon Docker rootless riêng (`docker-rootless-extras 29.9.2`, `slirp4netns`) trong phiên `systemd --user` của `gh-runner`, tách biệt hoàn toàn với Docker hệ thống (`/var/run/docker.sock`) mà các tải công việc sẵn có của máy trạm sử dụng.

### Giới hạn tài nguyên và khe chạy song song

- Áp giới hạn cgroup v2 lên user slice của `gh-runner` (`/etc/systemd/system/user-<uid>.slice.d/50-ariadnev-limits.conf`): `MemoryMax=12G`, `MemorySwapMax=2G`, `CPUQuota=600%` và `TasksMax=4096`.
- Chạy tối đa 3 khe runner dùng một lần đồng thời (`slot-1` tới `slot-3`), giới hạn mỗi container runner ở `--memory=4g --cpus=2` để ngay cả khi CI chạy hết tải vẫn chừa đủ CPU và RAM cho các tải công việc sẵn có trên máy trạm.

### Ảnh runner ghim digest và thực thi dùng một lần

- Build ảnh container runner nền Ubuntu 24.04 ghim theo digest từ `ubuntu:24.04@sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b`, tích hợp sẵn các gói đã kiểm checksum gồm `actions/runner v2.338.2` (`actions-runner-linux-x64-2.338.2.tar.gz`), `docker 29.9.2` CLI tĩnh (`docker-29.9.2.tgz`), `docker/buildx v0.39.1` (`buildx-v0.39.1.linux-amd64`), `shellcheck 0.11.0`, cùng `.NET` và các thư viện hệ điều hành cho Chromium phục vụ build và kiểm thử backend/frontend. Mọi digest ảnh, phiên bản, giấy phép và checksum được ghi nhận trong [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md) (CORE-09, DEP-04).
- Đăng ký từng thực thể runner cho mỗi job với `--ephemeral` và nhãn `ariadnev` (`runs-on: [self-hosted, ariadnev]`) để container tự huỷ ngay sau khi hoàn tất một job.
- Gắn `docker.sock` rootless của `gh-runner` vào từng container runner với `--network host` (`TESTCONTAINERS_HOST_OVERRIDE=127.0.0.1`) và đường dẫn làm việc của khe giống hệt nhau giữa máy chủ và container để các container anh em cùng cấp (bao gồm Testcontainers cho kiểm thử tích hợp backend theo TEST-03) phân giải chính xác bind mount và cổng loopback được ánh xạ.

### Bộ điều phối ETag theo từng kho mã

- Chạy `ariadnev-runner-dispatcher.service` dưới dạng unit `systemd --user` của `vchun`, dùng `gh` thăm dò có điều kiện bằng `ETag` (`If-None-Match`) trên cả bốn kho mã nhằm tôn trọng giới hạn tần suất API của GitHub.
- Khi có job đang xếp hàng và có khe trống, bộ điều phối xin token đăng ký runner dùng một lần và truyền token đó hoàn toàn qua stdin (không bao giờ ghi log hay truyền qua tham số dòng lệnh hoặc biến môi trường, theo CORE-06 và SEC-01) qua khoá SSH giới hạn localhost (`from="127.0.0.1,::1",no-pty`) vào `/home/gh-runner/bin/run-slot.sh`.

### Chuyển đổi workflow và hợp đồng CI

- Thay `runs-on: ubuntu-latest` bằng `runs-on: [self-hosted, ariadnev]` trên cả bốn kho mã, bắt đầu từ workflow policy dùng chung của workspace (`.github/workflows/policy.yml`) và `.github/workflows/ci.yml`, đồng thời cập nhật ví dụ hợp đồng CI trong [Luật quy trình Git](../rules/git-workflow.md).
- Giữ nguyên toàn bộ tên job bắt buộc, các commit SHA ghim cho Action (CORE-14) và cấu trúc hợp đồng CI `policy`/`required` (CORE-16).

## Hệ quả

- Các lượt chạy CI trên cả bốn kho mã tiếp tục hoạt động mà không cạn hạn mức phút chạy trên GitHub hay phát sinh phí runner định kỳ.
- Các tải công việc sẵn có của máy trạm trên Docker hệ thống được tách khỏi quá trình chạy CI nhờ phân tách user ở cấp hệ điều hành, socket Docker rootless riêng, giới hạn tài nguyên cgroup v2 ở cấp slice và container, cùng vòng đời container một job duy nhất.
- Token đăng ký ngắn hạn chỉ có hiệu lực cho một lần đăng ký một job và không bao giờ lưu trên log đĩa, danh sách tham số tiến trình hay biến môi trường của container.
- Mọi kho mã giữ nguyên hợp đồng workflow `policy` và `required` cùng các SHA ghim cho Action mà không làm yếu cơ chế kiểm soát CI (CORE-13, CORE-14, CORE-16).

## Rủi ro tồn dư

- **Độ sẵn sàng nguồn điện và mạng của máy trạm dùng chung:** Độ sẵn sàng của CI phụ thuộc vào việc máy ASUS (`vchun-asus`) luôn bật nguồn, không ngủ và có kết nối mạng; các lần khởi động lại bảo trì, chế độ ngủ hoặc đứt mạng ISP sẽ tạm dừng hàng đợi CI cho đến khi bộ điều phối chạy lại.
- **Điều phối từng kho mã trên tài khoản cá nhân:** Vì `bavanchun` là tài khoản người dùng GitHub cá nhân, bộ điều phối phải thăm dò từng kho trong bốn kho mã bằng `ETag` (`If-None-Match`) thay vì dùng nhóm runner cấp tổ chức; lượng PR dồn dập đồng thời giữa các kho sẽ tranh chấp 3 khe chạy dùng chung.
- **Container sinh container bên trong daemon rootless cô lập:** Container runner gắn `docker.sock` rootless của `gh-runner` (`--network host`) để phục vụ Testcontainers và build container. Một job chạy mã từ nhánh của kho mã có thể tương tác với các container anh em trong daemon rootless của `gh-runner`, nhưng bị ràng buộc bởi tài khoản không đặc quyền `gh-runner`, giới hạn `--memory=4g --cpus=2` từng khe, trần cgroup cấp user slice và sự tách biệt hoàn toàn khỏi Docker hệ thống lẫn tài khoản `vchun`.
- **Cập nhật gói thủ công trên máy chủ Arch:** Arch Linux không có cơ chế tự động cập nhật ngầm; `docker-rootless-extras`, `slirp4netns`, các gói hệ điều hành và ảnh container runner ghim digest đòi hỏi chủ dự án cập nhật thủ công bằng `sudo pacman -Syu` và build lại ảnh định kỳ theo DEP-05.

## Phương án đã loại

- **Tăng hạn mức thanh toán runner của GitHub Actions:** Tránh phải vận hành phần cứng runner tại chỗ, nhưng phát sinh chi phí định kỳ mỗi khi bộ kiểm thử Testcontainers của backend và Playwright của frontend chạy thường xuyên trên cả bốn kho mã.
- **Chạy runner trực tiếp trên hệ điều hành chủ hoặc trên Docker hệ thống:** Thiết lập ban đầu đơn giản hơn, nhưng làm lộ `/var/run/docker.sock` (tương đương quyền root) và dùng chung daemon trực tiếp với các tải công việc sẵn có của máy trạm trên Docker hệ thống, dễ gây xung đột và rủi ro dọn dẹp nhầm.
- **Chuyển `bavanchun` sang GitHub Organization:** Cho phép đăng ký runner và chia sẻ nhóm runner ở cấp tổ chức mà không cần thăm dò theo từng kho, nhưng làm xáo trộn URL kho mã, quy chế GitHub Pro cá nhân ([ADR 0003](0003-use-gitflow-and-github-pro.md)) và toàn bộ cấu hình OAuth/SSH/remote hiện có trên cả bốn kho mã.

## Nguồn

- [ADR 0003 Dùng GitFlow và GitHub Pro với tài khoản chung](0003-use-gitflow-and-github-pro.md)
- [ADR 0032 Lưu trữ backend trên máy chủ sở hữu phía sau Cloudflare Tunnel](0032-host-the-backend-on-the-owners-machine.md)
- [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md)
- [Luật quy trình Git](../rules/git-workflow.md)
