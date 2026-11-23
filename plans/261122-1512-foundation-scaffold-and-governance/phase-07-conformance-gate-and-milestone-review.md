---
phase: 7
title: "Phase 7: Conformance gate and milestone review"
status: complete
priority: P1
effort: 1.5d
dependencies: [2, 3, 4, 5, 6]
---

# Phase 7: Conformance gate and milestone review

## Overview

Ghép kết quả của sáu phase trước, chứng minh trên một bản clone sạch rằng luật được cưỡng chế thật, rồi trình chủ dự án duyệt mốc và phát hành `v0.1.0` ở cả bốn repo.

## Context

- Chạy sau khi phase 2, 3, 4, 5, 6 đã merge vào `develop` của repo tương ứng.
- Phase này sở hữu `plans/**`. Lỗi tìm thấy ở repo nào thì giao lại cho phase sở hữu repo đó sửa qua PR; phase 7 không tự sửa code hay luật.
- Ba việc dưới đây tạo PR trong repo khác, nhưng chỉ bằng cách chạy lệnh có sẵn của phase sở hữu, không viết nội dung mới: đồng bộ hợp đồng API ở `frontend` (`scripts/api-sync.sh`), đổi `enforce_checks` thành `true` ở `infra` (`settings.auto.tfvars`), và sinh changelog cho bản phát hành ở cả bốn repo (git-cliff).
- Đây là mốc duyệt đầu tiên của chủ dự án. Không merge gì vào `main` và không chạy `tofu apply` nào trước khi có câu đồng ý rõ ràng trong phiên làm việc (CORE-05, CORE-16).

## Skills

`ak-test` (chạy toàn bộ bộ kiểm tra và đọc kết quả), `ak-code-review` (rà diff của từng repo so với `main`), `ak-security` (quét secret và phụ thuộc trên cả bốn repo), `ak-review-pr` (rà PR phát hành), `ak-ship` (quy trình phát hành), `ak-project-management` (đồng bộ trạng thái plan), `ak-journal`, `ak-debug` khi một mục kiểm đỏ mà chưa rõ nguyên nhân.

## Requirements

- [x] Mọi kiểm tra chạy trên bản clone mới vào thư mục tạm, không dùng thư mục đang làm việc.
- [x] Mỗi luật cứng có một phép thử phá luật: cố tình vi phạm và ghi lại rằng cơ chế đã chặn hoặc đã phát hiện.
- [x] Báo cáo cổng ghi đúng những gì quan sát được, kể cả mục không đạt và mục chưa kiểm được.
- [x] Không nới hay tắt một bước kiểm tra để cổng xanh (CORE-13).

## Gate checks

Chạy đúng thứ tự này. Đồng bộ hợp đồng đi trước cổng tuân thủ, vì cổng tuân thủ đòi frontend đã mang hợp đồng do backend sinh.

| # | Kiểm | Cách làm | Đạt khi |
|---|---|---|---|
| 1 | Dựng từ đầu | Clone workspace vào thư mục tạm, chạy `scripts/bootstrap.sh` | Thoát mã 0, ba repo con ở `develop`, hook đã cài |
| 2 | Đồng bộ hợp đồng API | Chạy `scripts/api-sync.sh` ở `frontend`; mở PR `chore/sync-api-contract`; merge khi CI xanh | `openapi/SOURCE` ghi nguồn `backend`; client đã sinh lại và build xanh |
| 3 | Backend | `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test`, chạy AppHost | Tất cả xanh, mọi tài nguyên khoẻ |
| 4 | Tải | `k6 run load/smoke.js` với AppHost đang chạy | Đạt mọi ngưỡng trong kịch bản |
| 5 | Frontend | `biome ci`, `tsc --noEmit`, `vitest run`, `build`, Playwright | Tất cả xanh |
| 6 | Infra | `tofu validate`; `tofu plan` | Không có thay đổi chờ áp |
| 7 | CI | Lần chạy gần nhất của workflow trên sự kiện `push` vào `develop` ở bốn repo | Job `required` xanh |
| 8 | Bật check bắt buộc | PR ở `infra` đổi `enforce_checks` thành `true`; merge; trình plan và `review-plan.sh` cho chủ dự án; áp sau khi được đồng ý; chạy lại `tofu plan` | Ruleset của bốn repo yêu cầu check `required`; plan không còn thay đổi |
| 9 | Tuân thủ | `scripts/check-conformance.sh` | Thoát mã 0: mười hai mục đạt, không mục nào ở mã 2 |
| 10 | ADR khớp luật | Đối chiếu phiên bản và tên thư viện giữa `docs/adr/` và `docs/rules/`; ADR 0013, 0015, 0016 đã ghi kết quả thử nghiệm của phase 3, 4, 5 | Không mâu thuẫn |

## Rule-breaking probes

Mỗi phép thử làm trên một nhánh tạm trong bản clone, ghi kết quả, rồi đóng PR thử và xoá nhánh. Không phép thử nào được để lại thay đổi trên `develop` hay `main`. Cột "Mức" ghi cơ chế chặn trước hay chỉ phát hiện sau.

| Phép thử | Kết quả mong đợi | Mức | Luật |
|---|---|---|---|
| Commit với thông điệp `update stuff` | Hook `commit-msg` từ chối | chặn | CORE-03 |
| Tạo nhánh `my-branch` rồi push | Hook `pre-push` từ chối | chặn | CORE-02 |
| Push một commit rỗng thẳng vào `develop` | GitHub từ chối do ruleset | chặn | CORE-04 |
| Đọc luật của nhánh `develop` và `main` qua API | Có `non_fast_forward` và `deletion` (không thử push ép thật) | chặn | CORE-04 |
| PR từ `feature/probe` vào `main` | Job `policy` đỏ ở bước tên nhánh | chặn | CORE-02 |
| PR có một job CI đỏ | Nút merge bị khoá | chặn | CORE-13 |
| PR sửa `ci.yml` để gỡ một job khỏi `needs` của `required` | Job `policy` đỏ ở bước hợp đồng CI | chặn | CORE-16 |
| PR sửa `ci.yml` để bỏ hẳn job `policy` | CI có thể xanh; `check-conformance.sh` phải báo vi phạm | phát hiện | CORE-16 |
| Commit một chuỗi có dạng khoá bí mật giả | gitleaks ở hook từ chối | chặn | CORE-06 |
| Thêm tham chiếu `Domain` sang `Infrastructure` | Test kiến trúc đỏ | chặn | theo ma trận |
| Thêm `PackageVersion` và `PackageReference` cho MediatR 12.5.0 | Job `licences` đỏ | chặn | CORE-01 |
| Sửa tay `backend/api/openapi/v1.json` | Job `contract` đỏ | chặn | theo ma trận |
| `import` từ `prototypes/` vào `src/` ở frontend | Job `verify` đỏ | chặn | theo ma trận |
| Sửa `AGENTS.md` tiếng Anh, không sửa bản dịch | Job `policy` đỏ ở bước song ngữ | chặn | CORE-07 |
| Sửa một file trong `.policy/` của repo con và sinh lại `CHECKSUMS` | Job `policy` đỏ vì mã băm gói khác hằng số | chặn | CORE-15 |
| Trong Claude Code: thử `gh pr merge` một PR vào `main` | Hook của agent hỏi chủ dự án | chặn | CORE-05 |
| Trong Claude Code: thử `LEFTHOOK=0 git commit` | Hook của agent từ chối | chặn | CORE-13 |

## Implementation Steps

1. Xác nhận phase 2 đến 6 đã merge; ghi SHA của `develop` ở từng repo vào báo cáo.
2. Chạy kiểm 1 đến 7 theo thứ tự.
3. Kiểm 8: mở PR ở `infra`, merge khi CI xanh, trình plan cho chủ dự án, áp sau khi được đồng ý, chạy lại `tofu plan`.
4. Chạy kiểm 9 và 10.
5. Chạy mười bảy phép thử phá luật; ghi lệnh, kết quả và thông báo lỗi của từng phép thử.
6. Chạy `ak-security` và `ak-code-review` trên diff `main..develop` của từng repo.
7. Với mỗi mục không đạt: mở issue ở repo tương ứng, giao cho phase sở hữu, chạy lại mục đó sau khi sửa.
8. Viết báo cáo cổng `plans/reports/gate-<ngày>-foundation-conformance.md`: bảng kết quả, phép thử, việc còn mở, điều chưa kiểm được, và rủi ro còn lại đã ghi ở ADR 0003.
9. Trình báo cáo cho chủ dự án và hỏi có duyệt mốc không.
10. Sau khi được duyệt, ở mỗi repo: cắt `release/0.1.0` từ `develop`; sinh `CHANGELOG.md` bằng git-cliff và commit trên nhánh đó; mở PR vào `main` có ghi câu đồng ý; merge bằng merge commit; gắn tag `v0.1.0` trên `main`.
11. Ở mỗi repo: mở PR từ `main` vào `develop` với tiêu đề `chore(release): merge main back into develop`; merge bằng merge commit, không squash.
12. Đồng bộ trạng thái plan bằng `ak plan`, ghi nhật ký bằng `ak-journal`.

## Todo

- [x] Ghi SHA `develop` của bốn repo
- [x] Dựng từ đầu trên bản clone sạch
- [x] Đồng bộ hợp đồng API qua PR ở frontend
- [x] Chạy kiểm backend, tải, frontend, infra, CI
- [x] Bật check bắt buộc qua PR ở infra và áp sau khi chủ dự án đồng ý
- [x] Chạy cổng tuân thủ, mười hai mục đạt
- [x] Đối chiếu ADR với luật
- [x] Chạy mười bảy phép thử phá luật và ghi kết quả
- [x] Rà bảo mật và rà code trên bốn repo
- [x] Giao việc sửa cho phase sở hữu và kiểm lại
- [x] Viết báo cáo cổng
- [x] Trình chủ dự án duyệt mốc
- [x] Phát hành `v0.1.0` ở bốn repo sau khi được duyệt
- [x] Merge ngược `main` về `develop` bằng merge commit ở bốn repo
- [x] Đồng bộ trạng thái plan và ghi nhật ký

## Success Criteria

- Báo cáo cổng tồn tại và mỗi dòng của hai bảng trên có kết quả kèm bằng chứng (lệnh và đầu ra rút gọn).
- Mười sáu phép thử ở mức "chặn" đều bị chặn đúng cơ chế mong đợi; phép thử ở mức "phát hiện" được cổng tuân thủ báo. Mục nào không đạt thì có issue, và mốc không được duyệt cho tới khi có cơ chế hoặc ADR ngoại lệ do chủ dự án duyệt.
- `gh api repos/bavanchun/<repo>/rulesets` cho thấy check `required` là bắt buộc ở cả bốn repo, và `tofu plan` không còn thay đổi.
- `git tag --list v0.1.0` có kết quả ở cả bốn repo và tag nằm trên `main`.
- `git merge-base --is-ancestor main develop` thoát mã 0 ở cả bốn repo sau khi merge ngược.
- `ak plan status` báo bảy phase hoàn thành.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Một phép thử phá luật không bị chặn | Thao tác trái luật thành công | Hoàn tác ngay, mở issue, không duyệt mốc cho tới khi có cơ chế hoặc ADR ngoại lệ |
| Phép thử để lại rác trên nhánh chung | `git log` của `develop` có commit thử | Chỉ thử trên nhánh tạm và bản clone; push thẳng chỉ thử bằng commit rỗng; kiểm danh sách nhánh và PR mở trước khi kết thúc |
| Bật check bắt buộc làm kẹt mọi PR | PR treo ở Pending | Job `required` luôn chạy theo hợp đồng CI; nếu vẫn kẹt thì mở PR đổi `enforce_checks` về `false` và chỉ áp sau khi chủ dự án đồng ý |
| Client frontend đổi kiểu sau khi đồng bộ hợp đồng | Build frontend đỏ trong PR đồng bộ | Giao cho phase 4 sửa trong chính PR đó; không sửa hợp đồng cho vừa client |
| Chủ dự án chưa duyệt | Không có câu đồng ý | Dừng sau bước 9; `develop` vẫn dùng được cho Giai đoạn 1 |
