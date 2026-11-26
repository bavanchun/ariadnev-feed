---
source: docs/roadmap/evidence/backend-release-0-3-0.md
source_sha256: 67415cef8514dbfad6b5211238de5190a8f516bd385c08342951ae5ee74b3af7
---

# Báo cáo phát hành: `v0.3.0` (`bavanchun/ariadnev-feed-backend`)

- **Ngày:** 2026-11-25 (Asia/Saigon)
- **Tag:** `v0.3.0` (SHA tag có chú thích `7db1192e42a4dc83bcbfbfce516d622410595fc4`, trỏ tới `2a6fe6f221d6248da4b85bf20f5a8908574b4b24`)
- **PR phát hành:** [#45](https://github.com/bavanchun/ariadnev-feed-backend/pull/45) (`release/0.3.0 -> main`, merge commit `2a6fe6f221d6248da4b85bf20f5a8908574b4b24`)
- **Commit changelog:** `15ee67e77837c75cc8f7afcf428fb79445edb414` (`git-cliff --tag v0.3.0 -o CHANGELOG.md`)
- **PR merge ngược:** [#46](https://github.com/bavanchun/ariadnev-feed-backend/pull/46) (`main -> develop`, merge commit `82a6bfdc8e867f71cba2f09bce0d54aedb5faaaa`)
- **Trạng thái mã nguồn:** `1ca544bded86448e191f044d62f8dc906d45914d` (head của `develop` lúc cắt bản phát hành)

## Các PR được đưa vào kể từ `v0.2.0`

### Tính năng
- `#36` Trust the tunnel proxy and run the hosts in containers
- `#37` Load secrets from files and roll certificates over
- `#38` Rate-limit public and sign-in routes
- `#41` Add the production compose stack for the HP host
- `#42` Add PostgreSQL backups and restore checks
- `#43` Deploy tagged releases and supervise the stack with systemd
- `#44` Add the production sign-in check and the host audit timer

### Bảo trì
- `#30` Update dependency dotnet-sdk to v10.0.404
- `#35` Pin the exact .NET SDK and read it from global.json
- `#39` Run workflows on self-hosted runners with draft PR gating
- `#40` Add pinned container images for the api and ingestion hosts

## Bằng chứng cổng kiểm tra và tuân thủ

- **CI trên `develop` (`45416141889`) và CI của PR phát hành #45 (`45476596175`):** Cả 8 job đều xanh (`build`, `integration`, `contract`, `licences`, `policy / policy`, `images`, `deploy-scripts`, `required`).
- **Build và định dạng:** `dotnet restore AriadnevFeed.slnx --locked-mode`, `dotnet build AriadnevFeed.slnx --no-restore -warnaserror` (`0` cảnh báo) và `dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes` đều đạt.
- **Toàn bộ bộ test (`dotnet test --solution AriadnevFeed.slnx`):** Đạt `270/270` (`0` lỗi, `0` bỏ qua, `4m 00s 775ms`).
- **Hợp đồng OpenAPI:** `api/openapi/v1.json` giống hệt từng byte (`git diff --exit-code`); `oasdiff breaking` so với `origin/main` báo `0` lỗi phá vỡ tương thích.
- **Gói và giấy phép:** `217` gói NuGet (`check-packages.sh`) và `224` gói NuGet (`check-licences.sh`) đều đạt.
- **Script triển khai và ảnh container:** `bash deploy/hp/tests/run.sh --static` và `bash deploy/hp/tests/run.sh --host` đạt; `docker build --target api` và `docker build --target ingestion` chạy tuần tự đều đạt, và các ảnh `:gate` tạm đã được xoá (còn lại `0` container/unit).
- **AppHost stand-in + `k6 run load/smoke.js`:** `PASS` (`3622` yêu cầu ở `180.26/s`, `0.00%` lỗi, `7244/7244` check đạt `100.00%`, `avg=4.8ms`, `p(95)=14.23ms`, ngưỡng `p(95)<100ms`; trạng thái run/secret Aspire dùng một lần đã được dọn sạch).
- **Tuân thủ liên repo (`bash scripts/check-conformance.sh`):** Thoát với mã `0` trên cả bốn repo (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend`, `ariadnev-feed-infra`) sau khi PR frontend #53 được merge tại `8afff77` (`API-09` `0 | PASS` trên cả `backend` và `frontend`).
- **Sự đồng ý của chủ dự án (`O-12`):** `"đồng ý release backend 0.3.0 vào main nha"` (ghi nhận lúc 2026-11-24 14:34 +07, được dán nguyên văn vào PR #45).
