---
source: docs/roadmap/evidence/backend-release-0-2-0.md
source_sha256: c9b8e2bf9dafdcef212be6f8304d45dc39ca798b6987a8267933d4c683bf92d7
---

# Báo cáo phát hành backend `v0.2.0`

- **Ngày:** `2026-11-24` (+07)
- **Repository:** `bavanchun/ariadnev-feed-backend`
- **Tag phát hành:** `v0.2.0` (tag có chú thích trên `main`)
- **Kế hoạch và bằng chứng liên quan:** [plan.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md), [phase-12-release-v0-2-0.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/phase-12-release-v0-2-0.md), [slice-evidence.md](backend-first-slice-evidence.md)

## Sản phẩm phát hành và kiểm chứng sau merge (`Gate 3 B4`)

| Sản phẩm / Kiểm tra | Giá trị / Bằng chứng | Kết quả |
|---|---|---|
| Commit cắt trước changelog trên `develop` | `0df4f778de2b6e4d01aecda69284207d94d9252d` ([backend#32](https://github.com/bavanchun/ariadnev-feed-backend/pull/32); gói chính sách `45fe938ee16e67a0625f848cc62f894dd27429163442852184008270f214dc5f` từ workspace `947b87381490ea620bd745d8783751f0f1d468f8`) | Đã kiểm chứng |
| Commit changelog trên `release/0.2.0` | `37e52776ab7ca243b0148443ec7ba5ac18d5ed44` (`chore(release): generate the 0.2.0 changelog`, sinh bằng `git-cliff 2.14.2`, không chỉnh sửa) | Đã kiểm chứng |
| PR phát hành (`release/0.2.0` -> `main`) | [backend#33](https://github.com/bavanchun/ariadnev-feed-backend/pull/33) (`chore(release): 0.2.0`); lượt CI của PR `45275699699` PASS; merge bằng merge commit hai cha `0d9491c0dc20ca61781f9df1edfae88b61d7bb3a` (các cha `d43aa17416dc1cacca0449c7b8d49a8b362b433f` và `37e52776ab7ca243b0148443ec7ba5ac18d5ed44`); lượt push lên `main` `45276451976` PASS | PASS |
| Tag có chú thích `v0.2.0` | `git cat-file -t v0.2.0` = `tag`; đối tượng tag `06ea8ecadf85590192de3c747221ab7d557f0f15`; `git rev-parse 'v0.2.0^{commit}'` = `0d9491c0dc20ca61781f9df1edfae88b61d7bb3a` == `origin/main` | PASS |
| PR merge ngược (`main` -> `develop`) | [backend#34](https://github.com/bavanchun/ariadnev-feed-backend/pull/34) (`chore(release): merge main back into develop`); lượt CI của PR `45276522900` PASS; merge bằng merge commit hai cha `07009df8dc5dcecf46f29b04f3aa00adc02e1485`; lượt chạy `develop` sau merge `45277481878` PASS; `git merge-base --is-ancestor origin/main origin/develop` thoát với `0` | PASS |

### Các PR bổ trợ đóng Gate 3

- [workspace#30](https://github.com/bavanchun/ariadnev-feed/pull/30) (`b698a3b`): Đóng bằng chứng thoát Giai đoạn 1A ([slice-evidence.md](backend-first-slice-evidence.md))
- [backend#31](https://github.com/bavanchun/ariadnev-feed-backend/pull/31) (`571ca29`): Cập nhật hướng dẫn đăng nhập trong README và cách xử lý thông tin đăng nhập
- [workspace#31](https://github.com/bavanchun/ariadnev-feed/pull/31) (`947b873`): ADR 0030 đo độ dài tiêu đề commit không tính hậu tố squash ở cuối, kèm gói chính sách cập nhật
- [backend#32](https://github.com/bavanchun/ariadnev-feed-backend/pull/32) (`0df4f77`): Đồng bộ lại gói chính sách của backend (`45fe938ee16e67a0625f848cc62f894dd27429163442852184008270f214dc5f`)
- [infra#12](https://github.com/bavanchun/ariadnev-feed-infra/pull/12) (`f96f277`): Đồng bộ lại gói chính sách của infra

### Bị loại theo `GIT-05` / `Gate 3 Q3`

- PR Renovate [backend#30](https://github.com/bavanchun/ariadnev-feed-backend/pull/30) (`chore(deps): update dependency dotnet-sdk to v10.0.404`) được chủ ý loại khỏi `v0.2.0` và vẫn để mở cho chủ dự án.

## Tóm tắt cổng phát hành trước khi cắt

Chạy trên nhánh `release/0.2.0` tại commit cắt `0df4f778de2b6e4d01aecda69284207d94d9252d` (gốc `origin/main` `d43aa17416dc1cacca0449c7b8d49a8b362b433f`):

### Kiểm tra tĩnh, build, migration, hợp đồng, chính sách và bảo mật

| Kiểm tra | Lệnh | Kết quả |
|---|---|---|
| Restore | `dotnet restore AriadnevFeed.slnx --locked-mode` | PASS |
| Build | `dotnet build AriadnevFeed.slnx --no-restore -warnaserror` | PASS (`0` cảnh báo, `0` lỗi) |
| Định dạng | `dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes` | PASS (sạch) |
| Migration | `DOTNET_EF=.local/ef/dotnet-ef bash tools/check-migrations.sh` (`dotnet-ef` `10.0.15`) | PASS (cả 4 `DbContext` đều sạch: `PlatformDbContext`, `IngestionDbContext`, `IdentityDbContext`, `FeedDbContext`) |
| Sai lệch OpenAPI | `git diff --exit-code -- api/openapi/v1.json` | PASS (sạch) |
| Phá vỡ tương thích OpenAPI | `oasdiff breaking` so với `origin/main` (`--fail-on ERR`) | PASS (`0` lỗi, `15` phần bổ sung) |
| Danh sách gói được phép | `bash tools/check-packages.sh` | PASS (`217` gói) |
| Giấy phép | `bash tools/check-licences.sh` | PASS (`224` gói) |
| Đồng bộ tài liệu | `bash .policy/check-docs-parity.sh .` | PASS |
| Quét secret | `gitleaks git --config .policy/gitleaks.toml --redact --no-banner .` | PASS (`34` commit, `0` rò rỉ) |
| Vòng lặp thông điệp commit | `origin/main..HEAD` với `.policy/hooks/check-commit-msg.sh` | PASS (`16/16` commit đạt, `0` bị từ chối) |

### Toàn bộ bộ test (chạy trước AppHost)

- Lệnh: `dotnet test --solution AriadnevFeed.slnx`
- **Tổng:** `246` đạt, `0` lỗi, `0` bỏ qua
  - `AriadnevFeed.Domain.Tests`: `21` đạt
  - `AriadnevFeed.Application.Tests`: `35` đạt
  - `AriadnevFeed.ArchitectureTests`: `15` đạt
  - `AriadnevFeed.Api.ContractTests`: `53` đạt
  - `AriadnevFeed.Api.IntegrationTests`: `52` đạt
  - `AriadnevFeed.Ingestion.IntegrationTests`: `70` đạt

### Cổng phát hành AppHost stand-in + k6 (`TEST-04`, `k6 v2.4.0`)

- `git diff origin/main -- load/smoke.js` xác nhận không thay đổi ngưỡng hay hồ sơ tải (`vus: 10`, `duration: '20s'`; chỉ thêm các check cho `GET /v1/feed/items?limit=20`).
- `k6 run load/smoke.js` **PASS** với các ngưỡng như định nghĩa trong `load/smoke.js`:
  - `checks`: `rate=100.00%` (`7608/7608`, ngưỡng `rate==1`) — PASS
  - `http_req_failed`: `rate=0.00%` (`0/3804`, ngưỡng `rate==0`) — PASS
  - `http_req_duration`: `p(95)=4.99ms`, `avg=2.12ms`, `max=35.35ms` (ngưỡng `p(95)<100`) — PASS
  - Khối lượng: `3804` yêu cầu HTTP qua `1902` vòng lặp
- Kiểm chứng môi trường và dọn dẹp: cổng `18080` và `18081` được xác nhận trống trước và sau; sau 20 giây chờ DCP dọn dẹp bất đồng bộ, không còn tiến trình, container Aspire, khoá `Parameters:web-client-secret` đã lưu hay thư mục run của dashboard nào sót lại.

## Sai lệch so với `phase-12-release-v0-2-0.md` (`Gate 3 B4`)

1. Cài `dotnet-ef` ghim ở `10.0.15` vào `.local/ef` trước khi chạy `tools/check-migrations.sh`.
2. Chạy toàn bộ `dotnet test --solution AriadnevFeed.slnx` **trước** khi khởi động AppHost, không bao giờ chạy đồng thời.
3. Khởi động AppHost bằng `/Users/vchun/Codes/My-projects/AriadnevFeed/backend/.local/aspire/aspire run --detach --non-interactive --nologo --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in` với một `ARIADNEV_WEB_CLIENT_SECRET` dùng một lần (`openssl rand -hex 24`) chỉ đặt trong môi trường tiến trình; kiểm tra cổng `18080`/`18081` trống trước và sau; xác nhận không có khoá `web-client-secret` nào được lưu; chỉ xoá đúng một thư mục mới tạo trong `$HOME/.aspire/dashboard/runs/` sau 20 giây chờ DCP dọn dẹp bất đồng bộ.
4. Xác nhận `git diff origin/main -- load/smoke.js` không thay đổi dòng ngưỡng nào; chạy `k6 run load/smoke.js` với ngưỡng giữ nguyên.
5. Bổ sung `git diff --exit-code -- api/openapi/v1.json` và `oasdiff breaking` so với `origin/main` (`--fail-on ERR`).
6. Bổ sung `gitleaks git --config .policy/gitleaks.toml --redact --no-banner .` thay cho `lefthook run pre-commit` trên cây sạch.
7. Bổ sung một vòng lặp chạy lại thông điệp commit tường minh cho `origin/main..HEAD` (đạt `16/16`) cùng các kiểm tra sau merge về merge commit hai cha, tag có chú thích và `origin/main` là tổ tiên của `origin/develop`.

## Tuân thủ liên repo (`API-09` / `Gate 3 Q4`)

- `bash scripts/check-conformance.sh` đạt mọi kiểm tra ở `ariadnev-feed` (workspace) và `ariadnev-feed-infra`, đạt 11/12 kiểm tra ở `ariadnev-feed-backend` và `ariadnev-feed-frontend`, với **chỉ** `API-09` đỏ (`Frontend OpenAPI bytes differ from backend origin/develop. Run frontend/scripts/api-sync.sh.`).
- Theo `gate-3-decisions.md` Q4 (`API-09` đưa backend lên trước), `v0.2.0` được duyệt phát hành khi `API-09` còn đỏ.
- Ô nghiệm thu `check-conformance.sh` xanh trong [plan.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md) vẫn ĐỂ MỞ (`- [ ]`) cho tới khi repo frontend chạy `api:sync` và `check-conformance.sh` báo xanh.

## Các việc tiếp theo của Gate 3 đã ghi nhận

Các việc tiếp theo không chặn, ghi nhận theo `gate-3-decisions.md` (hoãn sang các giai đoạn backend/production sau; không việc nào chặn `v0.2.0`):

- **Minor 1 (`global.json` `rollForward`)**: Quyết định chính sách `rollForward` của `global.json`.
- **Minor 2 (`FetchFailureKind.Unexpected`)**: Đưa vào một `FetchFailureKind` riêng cho lỗi ngoài dự kiến.
- **Minor 3**: Không có.
- **Minor 4 (bộ lọc timeout của `HttpFeedFetcher`)**: Làm nhất quán bộ lọc huỷ do hết thời gian kết nối của `HttpFeedFetcher`.
- **Minor 5 (`AGENTS.md` EN+VI)**: Nêu tên `ModuleDbContextFactory<T>` trong `AGENTS.md` và `docs/vi/_root/AGENTS.md` của backend.
- **Minor 6 (Runbook migration)**: Ghi chú hành vi dựng lại index không đồng thời trong runbook migration production đầu tiên của Giai đoạn 9.
- **Minor 7**: Không có.
- **Minor 8**: Theo dõi dưới `Gate 3 Q4` (`API-09` đỏ cho tới khi frontend `api:sync`).
- **Minor 9 (Mức sẵn sàng production ở Giai đoạn 9)**: Cấu hình forwarded header cho proxy TLS, công tắc lưu trạng thái dashboard, và OAuth App GitHub production riêng cùng web client secret.
- **Quyết định của chủ dự án sau giai đoạn (`GIT-04` so với quy trình phát hành giai đoạn)**: Sau Giai đoạn 1, chủ dự án quyết định xem `GIT-04` ("an agent never merges into `main`") hay ngoại lệ được cấp trước của quy trình phát hành giai đoạn mới là văn bản quy tắc chính thức.
