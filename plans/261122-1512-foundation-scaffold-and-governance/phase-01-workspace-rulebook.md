---
phase: 1
title: "Phase 1: Workspace rulebook and shared policy assets"
status: todo
priority: P1
effort: 1.5d
dependencies: []
---

# Phase 1: Workspace rulebook and shared policy assets

## Overview

Viết bộ luật có mã định danh và đóng gói các tài sản cưỡng chế dùng chung (hook, workflow, danh sách giấy phép, hợp đồng API mầm) mà ba repo con sẽ chép về. Phase này phải merge vào `develop` của workspace trước khi phase 3, 4, 5, 6 bắt đầu.

## Context

- Repo: workspace, thư mục gốc `/Users/vchun/Codes/My-projects/AriadnevFeed`.
- Chạy song song với phase 2; hai phase không chung file nào.
- Các file Markdown ở gốc repo (`AGENTS.md`, `CLAUDE.md`) nằm ngoài `plans/` và `docs/`. Chủ dự án duyệt plan này chính là yêu cầu tạo các file đó.

## Skills

`ak-docs` (viết `AGENTS.md`, `CLAUDE.md` và tài liệu luật), `ak-folder-context` (ngữ cảnh theo thư mục), `ak-github` (thiết lập quyền truy cập workflow), `ak-security` (cấu hình quét secret), `ak-git` (commit và PR), `ak-docs-seeker` (tra phiên bản công cụ trước khi ghim).

## Requirements

- [ ] Mỗi luật có bốn phần: mã, phát biểu một câu dạng mệnh lệnh, lý do, cơ chế cưỡng chế.
- [ ] Bản gốc tiếng Anh ở `docs/rules/`; bản dịch tiếng Việt ở `docs/vi/rules/` cùng tên file, đầu file ghi `source` và `source_sha256` của bản gốc.
- [ ] `AGENTS.md` dưới 200 dòng; `CLAUDE.md` có dòng đầu là `@AGENTS.md`.
- [ ] Mọi luật cứng phải trỏ tới một cơ chế máy kiểm được. Luật chỉ kiểm bằng review phải ghi rõ vì sao chưa tự động hoá được.
- [ ] Mã luật chỉ xuất hiện trong tài liệu và thông báo lỗi của công cụ, không xuất hiện trong tên file code, tên test, comment code hay commit.

## Rule catalogue

Định dạng mã: `<NHÓM>-<số hai chữ số>`. Nội dung bắt buộc của từng file:

**`docs/rules/00-core.md`** (được chép nguyên văn xuống repo con)

| Mã | Luật |
|---|---|
| CORE-01 | Giấy phép hai tầng. Thư viện liên kết vào code: MIT, Apache-2.0, BSD, ISC, PostgreSQL, MPL-2.0. Dịch vụ và công cụ chạy độc lập, không sửa mã: mọi giấy phép được OSI công nhận. Cấm ở cả hai tầng: thương mại, BSL, SSPL, RSAL, SSAL, giấy phép chỉ cho dùng phi thương mại. |
| CORE-02 | Nhánh theo GitFlow: `main`, `develop`, `feature/*`, `bugfix/*`, `chore/*`, `docs/*`, `release/x.y.z`, `hotfix/x.y.z`. Phần sau tiền tố viết kebab-case. |
| CORE-03 | Commit và tiêu đề PR theo Conventional Commits, viết tiếng Anh, không nhắc tới công cụ AI. |
| CORE-04 | Không push thẳng vào `main` và `develop`. Vào `develop` bằng squash merge; `release/*` và `hotfix/*` vào `main` bằng merge commit rồi merge ngược về `develop`. |
| CORE-05 | Merge vào `main` chỉ sau khi chủ dự án đồng ý trong phiên làm việc; ghi câu đồng ý vào mô tả PR. |
| CORE-06 | Không commit secret, file dotenv, khoá riêng, dữ liệu cá nhân. Tài liệu chỉ ghi tên biến. |
| CORE-07 | Code, comment, commit viết tiếng Anh. Tài liệu có bản gốc tiếng Anh và bản dịch tiếng Việt; khi lệch nhau bản tiếng Anh có hiệu lực. |
| CORE-08 | Không đưa mã plan, số phase, mã luật vào tên file code, tên test, comment code, tên migration hay commit. |
| CORE-09 | Ghim phiên bản chính xác. Trước khi thêm hoặc nâng một phụ thuộc phải tra tài liệu hiện hành và kiểm giấy phép theo CORE-01. |
| CORE-10 | Không thêm TODO, mã giữ chỗ, dữ liệu giả hay mock chỉ để qua một bước kiểm tra. |
| CORE-11 | Chỉ sửa file thuộc phạm vi nhiệm vụ. Thay đổi hợp đồng giữa các repo đi theo quy trình hợp đồng ở `api-contract.md`. |
| CORE-12 | Xong việc nghĩa là: kiểm tra local xanh, CI xanh, tài liệu bị ảnh hưởng đã cập nhật cả hai ngôn ngữ. |
| CORE-13 | Không tắt, bỏ qua hay nới một bước kiểm tra để cho qua. Ngoại lệ cần một ADR được chủ dự án duyệt. |
| CORE-14 | Action trong workflow ghim bằng SHA đầy đủ. |

**Các file chuyên đề** (mỗi file tự đặt nhóm mã riêng):

| File | Nhóm | Nội dung bắt buộc |
|---|---|---|
| `git-workflow.md` | GIT | Vòng đời nhánh theo CORE-02 và CORE-04; cách cắt `release/*`; đánh số bằng GitVersion; changelog bằng git-cliff; agent được tự merge vào `develop` khi CI xanh. |
| `backend-architecture.md` | BE | Hướng phụ thuộc Domain ← Application ← Infrastructure ← host; hai host `Api` và `Ingestion`; dispatcher, outbox và consumer tự viết; cấm MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer; kiểu sinh từ proto không vào Domain và Application; nullable bật, cảnh báo là lỗi. |
| `api-contract.md` | API | Đường dẫn bắt đầu bằng `/v1`; media type `application/prs.hal-forms+json` và `application/hal+json`; `_links`, `_embedded`, `_templates`; lỗi theo RFC 9457; phân trang cursor; ETag; header giới hạn tần suất; OpenAPI 3.1 sinh lúc build và commit vào repo; quy trình đổi hợp đồng: backend đổi trước, kiểm thay đổi phá vỡ, frontend đồng bộ file rồi sinh lại client. |
| `data-and-messaging.md` | DATA | Khoá chính UUID v7 sinh phía ứng dụng; migration EF Core, bảng phân vùng viết bằng SQL trong migration; sao lưu trước khi đổi schema hoặc dữ liệu; mỗi module một schema Postgres và chỉ module sở hữu được ghi; sự kiện qua outbox, consumer idempotent qua inbox; proto có package đánh phiên bản, không tái sử dụng số field. |
| `frontend.md` | FE | TanStack Start, SSR; trình duyệt không gọi backend, chỉ gọi server function (BFF); token không bao giờ xuống trình duyệt; client API chỉ được sinh, không viết tay; không có chuỗi giao diện ghi cứng, dùng message của Paraglide; token thiết kế chỉ định nghĩa ở một nơi; tôn trọng `prefers-reduced-motion`; prototype nằm trong `prototypes/` và không được import vào `src/`. |
| `testing.md` | TEST | Bốn lớp backend (đơn vị, tích hợp bằng Testcontainers, kiến trúc, hợp đồng); frontend có đơn vị và e2e; tải bằng k6 ở mốc phát hành; không sửa test cho yếu đi để qua; test tích hợp dùng dịch vụ thật trong container, không mock hạ tầng. |
| `security.md` | SEC | Quét secret bằng gitleaks ở hook và CI; khoá AI của người dùng mã hoá, không ghi log, không trả lại qua API; URL do người dùng nhập là không tin cậy, chặn địa chỉ nội bộ; cookie phiên `HttpOnly`, `Secure`, `SameSite=Lax`, tiền tố `__Host-`; dữ liệu hành vi chỉ thu khi có bản ghi đồng ý. |
| `observability.md` | OBS | Trace, metric, log xuất qua OTLP; dùng `ILogger`, không ghi dữ liệu cá nhân hay secret vào log; mỗi dịch vụ có health check; span đặt tên theo quy ước OpenTelemetry. |
| `dependencies-and-licences.md` | DEP | Danh sách cho phép và danh sách cấm theo CORE-01; Central Package Management và lock file ở backend; pnpm có `packageManager` ghim; Renovate với tuổi phát hành tối thiểu; quy trình thêm phụ thuộc mới. |
| `documentation.md` | DOC | Cấu trúc `docs/`; quy ước bản dịch và `source_sha256`: file `docs/<đường dẫn>` có bản dịch ở `docs/vi/<đường dẫn>`, còn `README.md` và `AGENTS.md` ở gốc repo có bản dịch ở `docs/vi/_root/`, `CLAUDE.md` và `.policy/` không cần dịch; khi nào cần ADR; giới hạn 800 dòng mỗi file. |
| `agent-workflow.md` | AGENT | Việc nào gọi skill `ak-*` nào; thứ tự đọc luật trước khi làm; cách báo cáo khi bị chặn; không tự mở rộng phạm vi. |
| `enforcement-matrix.md` | (không có) | Một dòng cho mỗi mã luật: cơ chế (hook, CI, test, ruleset, review) và file cấu hình thực hiện. |

## Shared policy assets

Thư mục `policy/` là nguồn duy nhất; repo con nhận bản chép trong `.policy/` kèm file `CHECKSUMS`.

| File | Vai trò |
|---|---|
| `policy/repos.txt` | Danh sách repo: tên GitHub, thư mục local, loại (`workspace`, `dotnet`, `node`, `opentofu`). |
| `policy/hooks/check-commit-msg.sh` | Kiểm Conventional Commits bằng biểu thức chính quy; dùng cho hook `commit-msg` và cho tiêu đề PR trong CI. |
| `policy/hooks/check-branch-name.sh` | Kiểm tên nhánh theo CORE-02. |
| `policy/lefthook-base.yml` | Hook chung: `commit-msg`, `pre-commit` (gitleaks trên phần staged), `pre-push` (tên nhánh, chặn push vào `main` và `develop`). |
| `policy/gitleaks.toml` | Cấu hình quét secret. |
| `policy/licences-allowed.txt`, `policy/licences-denied.txt` | Mã SPDX theo hai tầng của CORE-01. |
| `policy/contracts/openapi-seed-v1.json` | Hợp đồng OpenAPI 3.1 mầm, chỉ mô tả `GET /v1` trả về tài nguyên gốc HAL-FORMS. Phase 3 và 4 cùng dựa vào file này để làm song song. |
| `policy/sync.sh` | Chép `docs/rules/00-core.md` và các file trên vào `<repo>/.policy/`, ghi `CHECKSUMS`. Chỉ ghi vào thư mục repo được truyền vào. |
| `.github/workflows/policy.yml` | Workflow tái sử dụng (`workflow_call`): kiểm commit, tiêu đề PR, tên nhánh, gitleaks, checksum của `.policy/`, actionlint và zizmor. |
| `.claude/settings.json` | Luật `permissions.deny` cho Claude Code: push ép, push thẳng `main` hoặc `develop`, cờ bỏ qua hook. |

## Implementation Steps

1. Tạo nhánh `docs/workspace-rulebook` từ `develop`.
2. Tra phiên bản hiện hành của lefthook, gitleaks, actionlint, zizmor bằng `ak-docs-seeker`; ghi phiên bản và SHA của action vào `dependencies-and-licences.md`.
3. Viết `docs/rules/00-core.md`, rồi mười một file chuyên đề theo bảng trên.
4. Viết `enforcement-matrix.md`; đối chiếu để không sót mã luật nào.
5. Viết `AGENTS.md` (bản đồ repo, mười hai luật không thương lượng, nơi tìm luật, lệnh kiểm tra trước khi kết thúc, bảng skill) và `CLAUDE.md`.
6. Tạo các file trong `policy/`, `.github/workflows/policy.yml`, `.claude/settings.json`.
7. Dịch sang tiếng Việt vào `docs/vi/rules/` và `docs/vi/_root/AGENTS.md`, điền `source_sha256`.
8. Cho phép repo cùng chủ dùng workflow tái sử dụng: `gh api -X PUT repos/bavanchun/ariadnev-feed/actions/permissions/access -f access_level=user`.
9. Chạy thử `policy/sync.sh` vào một thư mục tạm và kiểm `CHECKSUMS`.
10. Mở PR vào `develop`, tự rà theo `ak-code-review`, merge.

## Todo

- [ ] Viết `00-core.md` với đủ CORE-01 đến CORE-14
- [ ] Viết mười một file luật chuyên đề
- [ ] Viết `enforcement-matrix.md`, không sót mã luật
- [ ] Viết `AGENTS.md` dưới 200 dòng và `CLAUDE.md`
- [ ] Tạo tài sản trong `policy/` và hai script hook
- [ ] Tạo `policy/contracts/openapi-seed-v1.json`
- [ ] Tạo workflow tái sử dụng `policy.yml` với action ghim SHA
- [ ] Tạo `.claude/settings.json` với luật deny
- [ ] Dịch tiếng Việt và điền `source_sha256`
- [ ] Bật quyền truy cập workflow cho repo cùng chủ
- [ ] Merge vào `develop` và ghi lại SHA để phase 3, 4, 5 tham chiếu

## Success Criteria

- `grep -c '^| CORE-' docs/rules/00-core.md` trả về 14.
- Mọi mã luật trong `docs/rules/*.md` đều có một dòng trong `enforcement-matrix.md`.
- `bash policy/hooks/check-commit-msg.sh` chấp nhận `feat(api): add root resource` và từ chối `update stuff`.
- `bash policy/hooks/check-branch-name.sh` chấp nhận `feature/api-root` và từ chối `my-branch`.
- `wc -l AGENTS.md` dưới 200; dòng đầu của `CLAUDE.md` là `@AGENTS.md`.
- Mỗi file trong `docs/rules/` có file cùng tên trong `docs/vi/rules/` với `source_sha256` khớp.
- `actionlint` không báo lỗi trên `policy.yml`.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Luật viết ra nhưng không cơ chế nào kiểm | Ma trận có nhiều dòng "review" | Thêm cơ chế hoặc ghi lý do; không để trống |
| Bản tiếng Việt lệch bản gốc | `source_sha256` không khớp | CI của workspace (phase 6) báo đỏ; sửa bản dịch |
| Repo con không gọi được workflow tái sử dụng | CI repo con báo không tìm thấy workflow | Kiểm lại bước 8; nếu GitHub từ chối thì chép job vào từng repo và ghi ADR |
