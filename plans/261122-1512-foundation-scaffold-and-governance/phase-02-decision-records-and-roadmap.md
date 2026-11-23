---
phase: 2
title: "Phase 2: Decision records and roadmap"
status: complete
priority: P1
effort: 1d
dependencies: []
---

# Phase 2: Decision records and roadmap

## Overview

Ghi mọi quyết định đã chốt thành hồ sơ quyết định (ADR) và viết lộ trình các giai đoạn sau, để worker về sau không phải đoán lại lý do hay thứ tự công việc.

## Context

- Repo: workspace. Làm trong một git worktree riêng tạo bằng `ak-worktree` từ `origin/develop`, không làm trong thư mục gốc. Chạy song song với phase 1, không chung file.
- Phase này có hai lượt: lượt chính ở đợt A, và một lượt ngắn sau đợt B để ghi kết quả thử nghiệm của phase 3, 4, 5 vào ba ADR. Phase chỉ được đánh dấu xong sau lượt thứ hai.
- Nguồn: [hợp đồng brainstorm](../reports/brainstorm-261122-1931-ariadnevfeed-foundation.md) và ba báo cáo nghiên cứu trong `plans/reports/`.
- ADR ghi quyết định và lý do; luật thi hành nằm ở `docs/rules/` của phase 1. Không chép luật vào ADR.

## Skills

`ak-worktree`, `ak-docs` (viết và rà tài liệu), `ak-mermaidjs-v11` (sơ đồ nhúng trong Markdown), `ak-project-organization` (bố cục thư mục `docs/`), `ak-git`.

## Requirements

- [x] Mỗi ADR theo một khuôn: Trạng thái, Bối cảnh, Quyết định, Hệ quả, Phương án đã loại, Nguồn.
- [x] Tên file `docs/adr/NNNN-<kebab-case>.md`, đánh số từ `0001`, không tái sử dụng số.
- [x] Bản dịch tiếng Việt ở `docs/vi/adr/` cùng tên file, có `source` và `source_sha256`.
- [x] Số liệu phiên bản lấy từ báo cáo nghiên cứu, ghi kèm ngày kiểm chứng 2026-11-22.
- [x] Lộ trình ghi rõ điều kiện vào và điều kiện xong của từng giai đoạn.

## ADR list

| Số | Quyết định | Điểm phải ghi |
|---|---|---|
| 0001 | Dùng ADR và quy ước viết | Khuôn mẫu, khi nào cần ADR |
| 0002 | Bốn repo: workspace và ba repo con | Vì sao không monorepo, không submodule; repo con bị workspace bỏ qua |
| 0003 | GitFlow, dùng chung tài khoản, GitHub Pro | Agent tự merge vào `develop`; `main` cần chủ dự án đồng ý. Rủi ro đã chấp nhận, ghi tường minh: số duyệt bắt buộc là 0 và workflow CI do chính PR định nghĩa, nên GitHub không chặn được một PR tự nới CI của mình. Biện pháp giảm: hợp đồng CI trong job `policy`, mã băm gói policy, hook của agent, cổng tuân thủ ở mỗi mốc. Hook của agent chỉ có ở Claude Code. Điều kiện xét lại: khi mở repo public hoặc có người thứ hai tham gia |
| 0004 | Chính sách giấy phép hai tầng | Danh sách thư viện đã loại và lý do: MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer, Terraform, Redis 8 |
| 0005 | Backend .NET 10 LTS | Vì sao không .NET 11; mốc nâng lên .NET 12 LTS |
| 0006 | Clean Architecture với hai host | Hai host dùng chung ba tầng, chia thư mục theo module; một database, mỗi module một schema và chỉ module sở hữu được ghi. Phương án đã loại: mỗi dịch vụ một bộ tầng riêng, mỗi dịch vụ một database |
| 0007 | Dispatcher, outbox và consumer tự viết | Được dựng ngay ở Giai đoạn 0; Wolverine là phương án dự phòng và điều kiện chuyển sang |
| 0008 | PostgreSQL managed, UUID v7, EF Core kèm Dapper | Phân vùng bảng bằng SQL trong migration; `uuidv7()` cần PostgreSQL 18 |
| 0009 | Valkey thay Redis, RabbitMQ làm broker | Client vẫn là StackExchange.Redis |
| 0010 | REST Level 3 bằng HAL-FORMS, phiên bản trong đường dẫn, OpenAPI 3.1 | Lớp HAL-FORMS tự viết; OpenAPI không mô tả được link theo trạng thái |
| 0011 | ASP.NET Core Identity và OpenIddict | OpenIddict chưa hỗ trợ DCR và CIMD; MCP cần endpoint đăng ký tự viết hoặc client đăng ký trước |
| 0012 | Quan sát bằng OpenTelemetry và bộ Grafana | Một container `grafana/otel-lgtm` ở local; vài gói instrumentation còn ở dạng prerelease |
| 0013 | Aspire 17 cho môi trường local | AppHost dạng `Microsoft.NET.Sdk` với `AddDotnetProject`; cần Aspire CLI; Aspire không nằm trên đường chạy production. Lượt hai ghi kết quả thử build AppHost trên môi trường sạch của phase 3 |
| 0014 | Frontend TanStack Start trên Cloudflare Workers theo mô hình BFF | Cookie `__Host-`; token không xuống trình duyệt |
| 0015 | Chuỗi công cụ frontend | Biome, TypeScript 7, Vitest, Playwright, Orval, Paraglide; phương án lùi khi TypeScript 7 gây lỗi. Lượt hai ghi kết quả thử chuỗi công cụ và quyết định `nodejs_compat` của phase 4 |
| 0016 | OpenTofu, state trên R2 | Ghim provider; mã hoá state và plan; token phạm vi hẹp. Lượt hai ghi kết quả thử khoá state và loại token GitHub mà chủ dự án chọn, theo phase 5 |
| 0017 | Tài liệu song ngữ, tiếng Anh là gốc | Cơ chế `source_sha256` |
| 0018 | Phát luật từ workspace xuống bốn repo | `policy/` là nguồn, `.policy/` là bản nhận ở cả bốn repo; mã băm gói ghim trong workflow dùng chung để không tự chứng thực; hợp đồng CI; quy trình đổi luật |
| 0019 | Phạm vi và nguồn dữ liệu của sản phẩm | Reddit và Product Hunt bị chặn bởi điều khoản; Lobsters cần hỏi quản trị viên; GH Archive chỉ dùng làm gợi ý |
| 0020 | Dữ liệu cá nhân và đồng ý | Luật 91/2025 có hiệu lực từ 2026-01-01; cần tư vấn pháp lý trước khi mở public; không phải ý kiến pháp lý |

## Roadmap content

File `docs/roadmap/roadmap.md` chứa bảng dưới đây, mỗi giai đoạn là một plan riêng.

| Giai đoạn | Nội dung | Điều kiện vào |
|---|---|---|
| 0 | Khung và bộ luật (plan này) | không |
| 1A | Lát cắt backend đầu tiên trên nền dispatcher và outbox đã có: một nguồn RSS đi qua outbox, RabbitMQ, Ingestion, Postgres, REST HAL-FORMS; một trace xem được trong Grafana; đăng nhập GitHub qua OpenIddict; bật Renovate sau khi chủ dự án cài ứng dụng | xong 0 |
| 1B | Hai hoặc ba prototype HTML, chốt một hướng, dựng design system | xong 0; chạy song song 1A |
| 2 | Top repo tăng trưởng: phát hiện ứng viên, snapshot sao, xếp hạng, trang repo, SSE | xong 1A |
| 3 | Vỏ web: BFF, i18n, PWA, bảng điều khiển bento kéo thả | xong 1A và 1B |
| 4 | Feed tin: Hacker News, RSS Anh và Việt, GitHub Releases, dev.to | xong 2 |
| 5 | Tài khoản: repo đã lưu, nhập star, bộ sưu tập, API key, trang admin | xong 3 |
| 6 | Tìm kiếm full-text và embedding; cá nhân hoá có đồng ý; AI tự gắn key | xong 4 và 5 |
| 7 | Bề mặt cho agent: API public có giới hạn tần suất, MCP server, llms.txt và bản Markdown, WebMCP | xong 5 |
| 8 | Bản tin hằng ngày và email | xong 4 |
| 9 | Production: VPS, Postgres managed, áp IaC, giám sát, thử tải, rà soát pháp lý | trước khi mở public |
| Tuỳ chọn | Reddit, Product Hunt, Lobsters | có văn bản cho phép của từng bên |

Kèm theo: `docs/roadmap/cost-and-limits.md` chép lại các ràng buộc đã có trong báo cáo nguồn dữ liệu (hạn mức GitHub GraphQL, ước lượng dung lượng snapshot, chi phí Postgres managed và VPS, hạn mức Workers AI), đánh dấu số nào là ước lượng. Không tra cứu thêm ở phase này.

Lộ trình cũng ghi lớp kiểm thử nào bắt đầu ở giai đoạn nào: đơn vị, tích hợp, kiến trúc, hợp đồng, e2e khói và tải khói có từ Giai đoạn 0; e2e xuyên web và API từ Giai đoạn 3; thử tải theo kịch bản thật ở Giai đoạn 9.

## Architecture overview

File `docs/architecture/overview.md` gồm ba sơ đồ Mermaid: bối cảnh hệ thống (trình duyệt, Workers, API, Ingestion, Postgres, Valkey, RabbitMQ, bộ Grafana), hướng phụ thuộc giữa các project backend, và luồng thay đổi hợp đồng API giữa backend và frontend.

## Implementation Steps

1. Tạo worktree và nhánh `docs/decision-records` từ `origin/develop`.
2. Viết `docs/adr/0001` trước để cố định khuôn mẫu, rồi viết `0002` đến `0020`.
3. Viết `docs/roadmap/roadmap.md` và `docs/roadmap/cost-and-limits.md`.
4. Viết `docs/architecture/overview.md` với ba sơ đồ; kiểm cú pháp Mermaid.
5. Dịch sang tiếng Việt dưới `docs/vi/adr/`, `docs/vi/roadmap/`, `docs/vi/architecture/`, điền `source_sha256`. Sau khi phase 1 đã merge, rebase rồi chạy `bash .policy/check-docs-parity.sh .`.
6. Kiểm mọi liên kết tương đối bằng một lượt `grep` các đường dẫn `](` và xác nhận file tồn tại.
7. Mở PR vào `develop`, tự rà, merge bằng squash.
8. Lượt hai, sau khi phase 3, 4, 5 đã merge: đọc kết quả thử nghiệm trong ba PR đó, cập nhật ADR 0013, 0015, 0016 và bản dịch qua một PR `docs/adr-verification-results`.

## Todo

- [x] Viết ADR 0001 đến 0020 theo khuôn
- [x] Viết `roadmap.md` với đủ mười hai dòng giai đoạn và bảng lớp kiểm thử theo giai đoạn
- [x] Viết `cost-and-limits.md`, đánh dấu số ước lượng
- [x] Viết `overview.md` với ba sơ đồ Mermaid
- [x] Dịch tiếng Việt và điền `source_sha256`
- [x] Kiểm liên kết và merge vào `develop`
- [x] Lượt hai: ghi kết quả thử nghiệm vào ADR 0013, 0015, 0016

## Success Criteria

- `ls docs/adr/*.md | wc -l` trả về 20 và mỗi file có đủ sáu đề mục của khuôn.
- Mỗi file dưới `docs/adr/`, `docs/roadmap/`, `docs/architecture/` có bản dịch cùng tên dưới `docs/vi/` với `source_sha256` khớp.
- Không ADR nào chứa phiên bản thư viện mà không ghi ngày kiểm chứng.
- Ba sơ đồ Mermaid render được (kiểm bằng `ak-mermaidjs-v11`).
- Không file nào vượt 800 dòng.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| ADR mâu thuẫn với luật của phase 1 | Một con số hoặc tên thư viện khác nhau giữa `docs/adr/` và `docs/rules/` | Phase 7 đối chiếu; bên sai sửa theo hợp đồng brainstorm |
| Kết quả thử nghiệm của đợt B trái với quyết định đã ghi | Ví dụ khoá state trên R2 không hoạt động | Lượt hai sửa ADR theo kết quả thật và nêu biện pháp thay thế; không giữ câu chữ cũ |
