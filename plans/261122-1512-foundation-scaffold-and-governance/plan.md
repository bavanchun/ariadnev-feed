---
title: "Foundation scaffold and governance"
description: "Dựng bộ luật, khung bốn repo và cơ chế cưỡng chế để mọi worker phát triển AriadnevFeed về sau đều bám cùng một chuẩn."
status: pending
priority: P1
effort: 8d
branch: develop
tags: [infra, backend, frontend, docs, critical]
blockedBy: []
blocks: []
created: 2026-11-22
---

# Foundation scaffold and governance

## Overview

Dựng bộ luật, khung bốn repo và cơ chế cưỡng chế để mọi worker phát triển AriadnevFeed về sau đều bám cùng một chuẩn. Plan này là Giai đoạn 0 của lộ trình: kết thúc plan chưa có tính năng sản phẩm nào, nhưng mỗi repo build được, test được, có CI chặn vi phạm và có luật viết rõ kèm cơ chế kiểm tra.

Nguồn quyết định: [hợp đồng brainstorm](../reports/brainstorm-261122-1931-ariadnevfeed-foundation.md). Nguồn phiên bản và giấy phép: báo cáo [backend](../reports/researcher-261122-2159-dotnet-backend-stack.md), [frontend và quản trị](../reports/researcher-261122-2159-frontend-infra-governance.md), [nguồn dữ liệu](../reports/researcher-261122-2159-data-sources-and-services.md).

## Scope

| Trong plan này | Ngoài plan này (xem lộ trình ở Phase 2) |
|---|---|
| Bộ luật có mã định danh, bản gốc tiếng Anh và bản dịch tiếng Việt | Mọi tính năng sản phẩm, kể cả lát cắt thu thập tin đầu tiên |
| Hồ sơ quyết định (ADR) và lộ trình các giai đoạn | Đăng nhập, OpenIddict, MCP |
| Khung backend .NET 10 build và test được, Aspire chạy được hạ tầng local | Prototype thiết kế, design system, component giao diện |
| Khung frontend TanStack Start, chỉ một trang trạng thái | Triển khai production, VPS, DNS |
| OpenTofu quản lý cấu hình bốn repo GitHub, ruleset trên `main` và `develop` | Tài nguyên Cloudflare ngoài bucket lưu state |
| Script đồng bộ luật, kiểm tra tuân thủ, bản phát hành `v0.1.0` | |

## Phases

| # | Phase | Repo sở hữu | Phụ thuộc | Status |
|---|---|---|---|---|
| 1 | [Bộ luật workspace và tài sản policy dùng chung](./phase-01-workspace-rulebook.md) | workspace | không | Pending |
| 2 | [Hồ sơ quyết định và lộ trình](./phase-02-decision-records-and-roadmap.md) | workspace | không | Pending |
| 3 | [Khung backend](./phase-03-backend-scaffold.md) | backend | 1 | Pending |
| 4 | [Khung frontend](./phase-04-frontend-scaffold.md) | frontend | 1 | Pending |
| 5 | [Khung infra và quản trị GitHub](./phase-05-infra-scaffold-and-github-governance.md) | infra | 1 | Pending |
| 6 | [Công cụ workspace](./phase-06-workspace-tooling.md) | workspace | 1 | Pending |
| 7 | [Cổng tuân thủ và duyệt mốc](./phase-07-conformance-gate-and-milestone-review.md) | chỉ `plans/` | 2, 3, 4, 5, 6 | Pending |

Thứ tự chạy song song: đợt A gồm phase 1 và 2; đợt B gồm phase 3, 4, 5, 6 sau khi phase 1 đã merge vào `develop` của workspace; đợt C là phase 7.

## File ownership

Không phase nào được sửa file ngoài phần mình sở hữu. Cần đổi file của phase khác thì báo lại cho điều phối viên.

| Phase | Sở hữu |
|---|---|
| 1 | `AGENTS.md`, `CLAUDE.md`, `docs/rules/**`, `docs/vi/rules/**`, `docs/vi/_root/AGENTS.md`, `policy/**`, `.github/workflows/policy.yml`, `.claude/settings.json` |
| 2 | `docs/adr/**`, `docs/roadmap/**`, `docs/architecture/**`, và bản dịch tương ứng dưới `docs/vi/` |
| 3 | toàn bộ `backend/**` |
| 4 | toàn bộ `frontend/**` |
| 5 | toàn bộ `infra/**` |
| 6 | `scripts/**`, `README.md`, `docs/README.md`, `docs/vi/README.md`, `docs/vi/_root/README.md`, `.github/workflows/ci.yml`, `.github/pull_request_template.md`, `lefthook.yml`, `.gitignore` |
| 7 | `plans/**` |

## Owner prerequisites

Ba việc chỉ chủ dự án làm được. Thiếu việc nào thì phase tương ứng dừng ở bước đó và báo lại, không tìm đường vòng.

1. Tài khoản `bavanchun` ở gói GitHub Pro, trước bước áp ruleset của phase 5.
2. Cho phép cài Aspire CLI (script cài đặt tải từ `aspire.dev`), trước phase 3.
3. Tạo bucket R2 và token cho state của OpenTofu, trước bước `tofu init` của phase 5. Chỉ cung cấp tên biến, không dán giá trị vào chat.

## Skills for workers

Mỗi phase có mục "Skills" liệt kê skill `ak-*` phải gọi. Hai quy tắc chung: gọi `ak-docs-seeker` trước khi ghim phiên bản bất kỳ thư viện nào, và gọi `ak-debug` trước khi sửa một lỗi chưa rõ nguyên nhân. Bộ `ak` không có skill riêng cho .NET, nên phase 3 dựa vào bộ luật backend và tài liệu chính thức.

## Success criteria

- [ ] Bốn repo có `AGENTS.md` và `CLAUDE.md`, phần luật lõi ở ba repo con trùng checksum với bản gốc.
- [ ] Mỗi luật trong `docs/rules/` có mã, lý do và cơ chế cưỡng chế; ma trận cưỡng chế không còn dòng nào ghi "chỉ review" mà thiếu lý do.
- [ ] `backend`: build không cảnh báo, test đơn vị, kiến trúc, tích hợp và hợp đồng đều xanh; AppHost chạy được cả hai dịch vụ cùng Postgres, Valkey, RabbitMQ và bộ Grafana.
- [ ] `frontend`: lint, typecheck, test, build và e2e khói đều xanh; client sinh từ OpenAPI khớp file hợp đồng.
- [ ] `infra`: `tofu validate` xanh; bốn repo có nhánh mặc định `develop` và ruleset chặn push thẳng vào `main`, `develop`.
- [ ] Thử push thẳng vào `develop` bị GitHub từ chối; thử commit sai định dạng bị hook từ chối.
- [ ] `scripts/check-conformance.sh` thoát mã 0 trên một bản clone sạch.
- [ ] Bốn repo có tag `v0.1.0` trên `main` sau khi chủ dự án đồng ý.

## Extension trace

Ranh giới dùng chung là cơ chế phát luật từ workspace xuống repo con. Trường hợp kế tiếp có thật: một repo thứ năm (ví dụ ứng dụng di động hoặc trang tài liệu). Phần giữ nguyên: `policy/` và định dạng luật lõi. Phần phải đổi: thêm một dòng vào `policy/repos.txt` và một phần tử vào danh sách repo trong stack GitHub của `infra`. Phase 7 chứng minh điều này bằng cách cho script tuân thủ lặp theo `policy/repos.txt` thay vì ghi cứng tên repo.

## Unresolved questions

1. Hai dịch vụ dùng chung các tầng Domain, Application, Infrastructure chia theo module, hay mỗi dịch vụ một bộ tầng riêng. Plan đang theo phương án dùng chung; sẽ hỏi ở bước validate.
2. Chuỗi công cụ frontend có chạy sạch với TypeScript 7 không; phase 4 có bước thử và phương án lùi.
3. Khoá state của OpenTofu trên R2 chưa được ai xác nhận chạy thực tế; phase 5 có bước thử.
4. Công cụ kiểm tra giấy phép gói NuGet và npm chưa được chọn; phase 3 và 4 phải tra trước khi dùng.
