---
title: "Foundation scaffold and governance"
description: "Dựng bộ luật, khung bốn repo và cơ chế cưỡng chế để mọi worker phát triển AriadnevFeed về sau đều bám cùng một chuẩn."
status: complete
priority: P1
effort: 12.5d
branch: develop
tags: [infra, backend, frontend, docs, critical]
blockedBy: []
blocks: []
created: 2026-11-22
---

# Foundation scaffold and governance

## Overview

Dựng bộ luật, khung bốn repo và cơ chế cưỡng chế để mọi worker phát triển AriadnevFeed về sau đều bám cùng một chuẩn. Plan này là Giai đoạn 0 của lộ trình: kết thúc plan chưa có nghiệp vụ sản phẩm nào, nhưng mỗi repo build được, test được, có CI chặn vi phạm và có luật viết rõ kèm cơ chế kiểm tra.

Nguồn quyết định: [hợp đồng brainstorm](../reports/brainstorm-261122-1931-ariadnevfeed-foundation.md). Nguồn phiên bản và giấy phép: báo cáo [backend](../reports/researcher-261122-2159-dotnet-backend-stack.md), [frontend và quản trị](../reports/researcher-261122-2159-frontend-infra-governance.md), [nguồn dữ liệu](../reports/researcher-261122-2159-data-sources-and-services.md).

## Scope

| Trong plan này | Ngoài plan này (xem lộ trình ở Phase 2) |
|---|---|
| Bộ luật có mã định danh, bản gốc tiếng Anh và bản dịch tiếng Việt | Thực thể và sự kiện nghiệp vụ, nguồn tin, lát cắt thu thập đầu tiên |
| Hồ sơ quyết định (ADR) và lộ trình các giai đoạn | Đăng nhập, OpenIddict, MCP |
| Khung backend .NET 10: HAL-FORMS, dispatcher, outbox, consumer, sáu project test, kịch bản k6, Aspire | Prototype thiết kế, design system, component giao diện, BFF |
| Khung frontend TanStack Start, chỉ một trang trạng thái | Triển khai production, VPS, DNS |
| OpenTofu quản lý cấu hình bốn repo GitHub, ruleset trên `main` và `develop` | Tài nguyên Cloudflare ngoài bucket lưu state |
| Gói policy dùng chung, hook của agent, script tuân thủ, bản phát hành `v0.1.0` | Renovate (Giai đoạn 1A) |

## Phases

| # | Phase | Repo sở hữu | Phụ thuộc | Status |
|---|---|---|---|---|
| 1 | [Bộ luật workspace và gói policy dùng chung](./phase-01-workspace-rulebook.md) | workspace | không | Complete |
| 2 | [Hồ sơ quyết định và lộ trình](./phase-02-decision-records-and-roadmap.md) | workspace | không | Complete |
| 3 | [Khung backend](./phase-03-backend-scaffold.md) | backend | 1 | Complete |
| 4 | [Khung frontend](./phase-04-frontend-scaffold.md) | frontend | 1 | Complete |
| 5 | [Khung infra và quản trị GitHub](./phase-05-infra-scaffold-and-github-governance.md) | infra | 1 | Complete |
| 6 | [Công cụ workspace](./phase-06-workspace-tooling.md) | workspace | 1 | Complete |
| 7 | [Cổng tuân thủ và duyệt mốc](./phase-07-conformance-gate-and-milestone-review.md) | chỉ `plans/` | 2, 3, 4, 5, 6 | Complete |

Thứ tự chạy song song: đợt A gồm phase 1 và 2; đợt B gồm phase 3, 4, 5, 6 sau khi phase 1 đã merge vào `develop` của workspace; đợt C là phase 7. Phase 2 có thêm một lượt ngắn sau đợt B để ghi kết quả thử nghiệm vào ba ADR.

## Coordination rules

- Ba phase thuộc repo workspace (1, 2, 6) mỗi phase làm trong một git worktree riêng. Thư mục gốc `/Users/vchun/Codes/My-projects/AriadnevFeed` luôn ở nhánh `develop` và không ai checkout nhánh khác tại đó.
- Sau khi phase 1 merge, điều phối viên ghi SHA của `develop` ở workspace, gọi là `POLICY_SHA`, và đưa cho các worker đợt B. Repo con lấy gói policy từ một worktree tại đúng SHA đó, không lấy từ cây đang làm việc.
- Không phase nào sửa file ngoài phần mình sở hữu. Cần đổi file của phase khác thì báo điều phối viên.

## File ownership

| Phase | Sở hữu |
|---|---|
| 1 | `AGENTS.md`, `CLAUDE.md`, `docs/rules/**`, `docs/vi/rules/**`, `docs/vi/_root/AGENTS.md`, `policy/**`, `.policy/**`, `.github/workflows/policy.yml`, `.claude/settings.json` |
| 2 | `docs/adr/**`, `docs/roadmap/**`, `docs/architecture/**`, và bản dịch tương ứng dưới `docs/vi/` |
| 3 | toàn bộ `backend/**` |
| 4 | toàn bộ `frontend/**` |
| 5 | toàn bộ `infra/**` |
| 6 | `scripts/**`, `README.md`, `docs/README.md`, `docs/vi/README.md`, `docs/vi/_root/README.md`, `.github/workflows/ci.yml`, `.github/pull_request_template.md`, `lefthook.yml`, `cliff.toml`, `.gitignore` |
| 7 | `plans/**`; ở repo khác chỉ chạy lệnh có sẵn của phase sở hữu (đồng bộ hợp đồng, đổi `enforce_checks`, sinh changelog) |

## Owner prerequisites

Những việc chỉ chủ dự án làm được. Thiếu việc nào thì phase tương ứng dừng ở bước đó và báo lại, không tìm đường vòng.

1. GitHub Pro cho tài khoản `bavanchun`: chủ dự án xác nhận đã nâng cấp ngày 2026-11-22; phase 5 kiểm lại khi áp ruleset đầu tiên.
2. Cài Aspire CLI: chủ dự án đã đồng ý ngày 2026-11-22; worker tải script, đọc và ghi checksum trước khi chạy.
3. Bucket R2 và token chỉ có quyền trên bucket đó, cho state của OpenTofu, trước bước `tofu init` của phase 5: chủ dự án đã đồng ý sẽ tạo. Chỉ cung cấp tên biến, không dán giá trị vào chat.
4. Token GitHub cho IaC và mật khẩu mã hoá state, theo bảng ở phase 5.
5. Đồng ý từng lần `tofu apply` và từng lần merge vào `main`.

## Skills for workers

Mỗi phase có mục "Skills" liệt kê skill `ak-*` phải gọi. Hai quy tắc chung: gọi `ak-docs-seeker` trước khi ghim phiên bản bất kỳ thư viện nào, và gọi `ak-debug` trước khi sửa một lỗi chưa rõ nguyên nhân. Bộ `ak` không có skill riêng cho .NET, nên phase 3 dựa vào bộ luật backend và tài liệu chính thức.

## Success criteria

- [ ] Bốn repo có `AGENTS.md`, `CLAUDE.md` và `.policy/` với mã băm gói khớp hằng số trong workflow dùng chung.
- [ ] Mỗi luật trong `docs/rules/` có mã, lý do, cơ chế cưỡng chế và mức độ (chặn trước, phát hiện sau, chỉ review).
- [ ] `backend`: build không cảnh báo; sáu project test xanh, gồm test outbox giao đúng một lần; AppHost chạy được cả hai dịch vụ cùng Postgres, Valkey, RabbitMQ và bộ Grafana; kịch bản k6 đạt ngưỡng.
- [ ] `frontend`: lint, typecheck, test, build và e2e khói xanh; client sinh từ hợp đồng do backend sinh.
- [ ] `infra`: bốn repo private, nhánh mặc định `develop`, ruleset trên `main` và `develop` yêu cầu check `required`; `tofu plan` không còn thay đổi.
- [ ] Mười bảy phép thử phá luật ở phase 7 cho kết quả đúng mong đợi.
- [ ] `scripts/check-conformance.sh` thoát mã 0 trên một bản clone sạch.
- [ ] Bốn repo có tag `v0.1.0` trên `main` sau khi chủ dự án đồng ý, và `main` là tổ tiên của `develop`.

## Extension trace

Ranh giới dùng chung là cơ chế phát luật từ workspace xuống các repo. Trường hợp kế tiếp có thật: một repo thứ năm (ví dụ ứng dụng di động hoặc trang tài liệu). Phần giữ nguyên: định dạng gói `.policy/`, workflow dùng chung, hợp đồng CI. Phần phải đổi: thêm một dòng vào `policy/repos.txt`, một loại repo vào `ci-required-jobs.txt` nếu là loại mới, và một phần tử vào danh sách repo trong stack GitHub của `infra`. Phase 7 chứng minh điều này bằng cách cho script tuân thủ lặp theo `repos.txt` thay vì ghi cứng tên repo.

## Residual risks accepted

- Workflow CI do chính PR định nghĩa và số duyệt bắt buộc là 0, vì dùng chung một tài khoản. GitHub không chặn được một PR bỏ hẳn job `policy`; việc đó chỉ bị phát hiện ở cổng tuân thủ. Ghi ở ADR 0003.
- Hook của agent chỉ có tác dụng với Claude Code. Công cụ khác chỉ bị ràng buộc bởi hook git, CI và cổng tuân thủ.

## Unresolved questions

1. Chuỗi công cụ frontend có chạy sạch với TypeScript 7 không; phase 4 thử và có phương án lùi.
2. Khoá state của OpenTofu trên R2 chưa được ai xác nhận chạy thực tế; phase 5 thử.
3. Build AppHost trên CI có cần Aspire CLI không; phase 3 thử trước khi viết CI.
4. Công cụ đọc giấy phép gói NuGet và npm chưa được chọn; phase 3 và 4 tra trước khi dùng, phương án lùi là script tự viết.
5. Ruleset trên gói Pro có lọc được nhánh nguồn của PR không; hiện kiểm bằng job `policy`.

## Red Team Review

### Session — 2026-11-22
**Findings:** 16 sau khi gộp từ 38 phát hiện của bốn reviewer (15 accepted, 1 rejected)
**Severity breakdown:** 2 Critical, 10 High, 4 Medium

| # | Finding | Severity | Disposition | Applied To |
|---|---------|----------|-------------|------------|
| 1 | Các phase workspace chạy song song dùng chung một cây làm việc | Critical | Accept | plan.md, Phase 1, 2, 6 |
| 2 | Check `required` do chính PR định nghĩa | Critical | Accept | Phase 1, 5, 7; ADR 0003 |
| 3 | Cổng tuân thủ chạy trước khi đồng bộ hợp đồng API và so từng byte | High | Accept | Phase 4, 6, 7 |
| 4 | Tiêu chí merge ngược `main` về `develop` không thể đạt | High | Accept | Phase 1, 5, 6, 7 |
| 5 | Kiểm checksum `.policy/` tự chứng thực; SHA ghim không được kiểm | High | Accept | Phase 1, 6, 7 |
| 6 | Bố cục `.policy/`, tham số `sync.sh`, tên file không thống nhất | High | Accept | Phase 1, 3, 4, 5, 6 |
| 7 | Kiểm giấy phép và test kiến trúc không bắt được gói bị cấm | High | Accept | Phase 1, 3, 4, 7 |
| 8 | Build AppHost trên CI có thể cần Aspire CLI | High | Accept | Phase 3 |
| 9 | `tofu apply` có thể đổi hiển thị hoặc lưu trữ repo; bật tắt cưỡng chế không qua chủ dự án | High | Accept | Phase 5, 7 |
| 10 | Không gì chặn PR từ nhánh làm việc vào `main` | High | Accept | Phase 1, 5, 7 |
| 11 | Danh sách cấm cho Claude Code thiếu và dễ lách | High | Accept | Phase 1, 7 |
| 12 | Lớp tải k6 bị bỏ khỏi plan | High | Accept | Phase 1, 2, 3, 6, 7 |
| 13 | Xử lý khoá, state và phép thử khoá state thiếu đặc tả | Medium | Accept | Phase 5 |
| 14 | Đặc tả job `required`, dữ liệu PR không tin cậy, công cụ khởi tạo chưa ghim | Medium | Accept | Phase 1, 3, 4 |
| 15 | Lệch giữa các phase: mã luật, số đếm, file gốc không được kiểm song ngữ, cấu hình chưa ai dùng, lớp bọc API thử bằng mock | Medium | Accept | Phase 1, 2, 3, 4, 5, 6 |
| 16 | `cost-and-limits.md` nằm ngoài yêu cầu | Medium | Reject | (không) |

Lý do bác mục 16: file chỉ chép số liệu đã có trong báo cáo nguồn dữ liệu và lộ trình cần chúng để xếp thứ tự giai đoạn; phase 2 đã ghi rõ không tra cứu thêm.

Đơn giản hoá khi áp: bỏ GitVersion (số phiên bản lấy từ tên nhánh `release/x.y.z`), dời Renovate sang Giai đoạn 1A, bỏ bộ nhãn GitHub.

### Whole-Plan Consistency Sweep
- Files reread: plan.md, phase-01 đến phase-07
- Decision deltas checked: 14 (worktree, `POLICY_SHA`, bố cục `.policy/`, mã băm gói, hợp đồng CI, hook của agent, kiểm nhánh theo đích, merge ngược, thứ tự cổng, `enforce_checks` qua PR, danh sách gói cấm, k6, bỏ GitVersion và Renovate và nhãn, dispatcher và outbox)
- Reconciled stale references: 19 cụm từ cũ được tìm trên cả tám file; không còn chỗ nào dùng cách diễn đạt trước khi sửa
- Unresolved contradictions: 0

## Validation Log

### Session 1 — 2026-11-22
**Trigger:** bước validate của chế độ `--parallel`, chạy cùng lúc với red-team
**Questions asked:** 10 (sáu câu đơn và một lượt bốn câu)

#### Questions & Answers

1. **[Risk]** GitHub chỉ cưỡng chế luật trên repo private khi tài khoản là Pro. Bốn repo cưỡng chế luật ở mức nào?
   - Options: GitHub Pro, cưỡng chế phía server (Recommended) | Giữ Free, cưỡng chế phía client | Chuyển repo sang public
   - **Answer:** GitHub Pro, cưỡng chế phía server
   - **Rationale:** quyết định có ruleset hay không.
2. **[Tradeoff]** Agent commit và mở PR dưới danh tính nào?
   - Options: Tài khoản thứ hai làm agent (Recommended) | Dùng chung tài khoản bavanchun | Tạo tài khoản bot riêng
   - **Answer:** Dùng chung tài khoản bavanchun
   - **Custom input:** "cứ dùng chung tài khoản bavanchun đi do dự án tự phát triển nên lúc duyệt tôi cho bạn duyệt luôn không khắt khe việc này nếu sau này tôi public nhiều người dùng thì mới cần khắt khe cái này"
   - **Rationale:** số duyệt bắt buộc là 0; rủi ro còn lại ghi ở ADR 0003.
3. **[Scope]** Repo frontend được scaffold tới đâu?
   - Options: Khung công cụ, chưa có giao diện (Recommended) | Chỉ luật và thư mục prototype | Chưa đụng tới frontend
   - **Answer:** Khung công cụ, chưa có giao diện
4. **[Architecture]** Bản tài liệu nào là bản gốc?
   - Options: Tiếng Anh là gốc (Recommended) | Tiếng Việt là gốc | Luật tiếng Anh, còn lại song ngữ
   - **Answer:** Tiếng Anh là gốc
5. **[Assumptions]** Luật giấy phép áp dụng tới đâu?
   - Options: Hai tầng (Recommended) | Chỉ giấy phép dễ dãi ở mọi nơi | Chỉ cấm thứ phải trả tiền
   - **Answer:** Hai tầng
6. **[Architecture]** Backend nhắm .NET nào?
   - Options: .NET 10 LTS (Recommended) | .NET 11
   - **Answer:** .NET 10 LTS
   - **Custom input:** "chọn .NET 10 LTS đi, dùng các thư viện tốt hiện nay nha open soucre hay của microsoft chính thức cũng được miễn xịn càng tốt nên hãy tìm hiểu thật kỹ lưỡng giúp tôi. Thêm nữa tôi muốn bạn research những skill của bộ /ak phù hợp với từng công việc nào thì thêm vào giúp tôi đi khi cook plan các agent nó biết gọi skill để làm cho thật tốt nên hãy kiểm tra kỹ lưỡng đi"
7. **[Architecture]** Lượt bốn câu về backend và việc của chủ dự án (câu 7 đến 10):
   - Tầng: Dùng chung tầng, chia theo module (Recommended) | Mỗi dịch vụ một bộ tầng riêng. **Answer:** Dùng chung tầng, chia theo module
   - Database: Một database, mỗi module một schema (Recommended) | Mỗi dịch vụ một database. **Answer:** Một database, mỗi module một schema
   - Độ sâu khung: Khung kèm điểm kiểm tối thiểu (Recommended) | Chỉ project rỗng và cấu hình | Thêm cả dispatcher và outbox. **Answer:** Thêm cả dispatcher và outbox
   - Việc của chủ: Đồng ý cả hai (Recommended) | Aspire CLI được, R2 để sau | Tôi tự cài Aspire CLI. **Answer:** Đồng ý cả hai

#### Confirmed Decisions
- GitHub Pro và ruleset: có — chủ dự án đã nâng cấp.
- Danh tính dùng chung, số duyệt 0 — chấp nhận rủi ro, xét lại khi mở public.
- .NET 10 LTS, OpenAPI 3.1 — mọi thư viện đã có bản ổn định.
- Giấy phép hai tầng — Valkey thay Redis, OpenTofu thay Terraform.
- Dùng chung tầng theo module, một database nhiều schema.
- Dispatcher và outbox dựng ngay ở Giai đoạn 0 — phase 3 tăng từ 2 lên 4 ngày.

#### Action Items
- [x] Phase 3 thêm dispatcher, outbox, consumer, inbox và test tương ứng
- [x] Phase 2 cập nhật ADR 0006, 0007 và dòng 1A của lộ trình
- [x] Phase 1 ghi quyết định tầng và database vào `backend-architecture.md` và `data-and-messaging.md`

#### Impact on Phases
- Phase 1: nội dung bắt buộc của hai file luật backend và dữ liệu.
- Phase 2: ADR 0003, 0006, 0007 và lộ trình.
- Phase 3: phạm vi và công sức.
- Phase 5: điều kiện của chủ dự án.

### Verification Results
- **Tier:** Full (7 phase)
- **Claims checked:** 20 bởi reviewer bảo mật, cộng phần truy vết luồng và hợp đồng của ba reviewer còn lại
- **Verified:** 15 | **Failed:** 2 | **Unverified:** 3

#### Failures
1. [Fact Checker] `obj/project.assets.json` không chứa giấy phép — đã đổi sang đọc file `.nuspec` ở phase 3.
2. [Fact Checker] Câu "GitHub tự từ chối thao tác trái luật" quá rộng — đã viết lại ở phase 5 và thêm mục giới hạn cưỡng chế.

Ba mục chưa kiểm chứng được giữ nhãn `[UNVERIFIED]` trong phase 3, 4, 5 và nằm trong danh sách câu hỏi còn mở.

### Whole-Plan Consistency Sweep
- Files reread: plan.md, phase-01 đến phase-07
- Decision deltas checked: 6 (tầng dùng chung, một database, dispatcher và outbox ở Giai đoạn 0, hai điều kiện của chủ dự án đã được đồng ý, GitHub Pro đã nâng cấp)
- Reconciled stale references: phase 2 (ADR 0006, 0007, dòng 1A), phase 3 (phạm vi, công sức, bảng rủi ro), plan.md (phạm vi, công sức, điều kiện của chủ dự án)
- Unresolved contradictions: 0
