---
phase: 7
title: "Phase 7: Conformance gate and milestone review"
status: todo
priority: P1
effort: 1d
dependencies: [2, 3, 4, 5, 6]
---

# Phase 7: Conformance gate and milestone review

## Overview

Ghép kết quả của sáu phase trước, chứng minh trên một bản clone sạch rằng luật được cưỡng chế thật, rồi trình chủ dự án duyệt mốc và phát hành `v0.1.0` ở cả bốn repo.

## Context

- Chạy sau khi phase 2, 3, 4, 5, 6 đã merge vào `develop` của repo tương ứng.
- Phase này chỉ sở hữu `plans/**`. Lỗi tìm thấy ở repo nào thì giao lại cho phase sở hữu repo đó sửa qua PR; phase 7 không tự sửa code hay luật.
- Hai việc đồng bộ dưới đây chạy lệnh có sẵn của phase khác và commit kết quả qua PR trong repo tương ứng: đồng bộ hợp đồng API ở `frontend` (lệnh `api:sync` của phase 4) và bật `enforce_checks` ở `infra` (biến của phase 5).
- Đây là mốc duyệt đầu tiên của chủ dự án. Không merge gì vào `main` trước khi có câu đồng ý rõ ràng trong phiên làm việc (CORE-05).

## Skills

`ak-test` (chạy toàn bộ bộ kiểm tra và đọc kết quả), `ak-code-review` (rà diff của từng repo so với `main`), `ak-security` (quét secret và phụ thuộc trên cả bốn repo), `ak-review-pr` (rà PR phát hành), `ak-ship` (quy trình phát hành), `ak-project-management` (đồng bộ trạng thái plan), `ak-journal` (ghi nhật ký kỹ thuật), `ak-debug` khi một mục kiểm đỏ mà chưa rõ nguyên nhân.

## Requirements

- [ ] Mọi kiểm tra chạy trên bản clone mới vào thư mục tạm, không dùng thư mục đang làm việc.
- [ ] Mỗi luật cứng có một phép thử phá luật: cố tình vi phạm và ghi lại rằng cơ chế đã chặn.
- [ ] Báo cáo cổng ghi đúng những gì quan sát được, kể cả mục không đạt và mục chưa kiểm được.
- [ ] Không nới hay tắt một bước kiểm tra để cổng xanh (CORE-13).

## Gate checks

| # | Kiểm | Cách làm | Đạt khi |
|---|---|---|---|
| 1 | Dựng từ đầu | Clone workspace vào thư mục tạm, chạy `scripts/bootstrap.sh` | Thoát mã 0, ba repo con ở `develop` |
| 2 | Tuân thủ | `scripts/check-conformance.sh` | Thoát mã 0, mười mục đạt |
| 3 | Backend | `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test`, chạy AppHost | Tất cả xanh, mọi tài nguyên khoẻ |
| 4 | Frontend | `biome ci`, `tsc --noEmit`, `vitest run`, `build`, Playwright | Tất cả xanh |
| 5 | Hợp đồng API | Chạy `api:sync` ở `frontend`, sinh lại client | Client chỉ khác ở phần mô tả; nếu khác kiểu dữ liệu thì backend lệch hợp đồng mầm và phase 3 phải sửa |
| 6 | Infra | `tofu validate`; `tofu plan` | Không có thay đổi chờ áp |
| 7 | CI | Job `required` trên `develop` của bốn repo | Xanh ở lần chạy gần nhất |
| 8 | Bật status check bắt buộc | `tofu apply -var enforce_checks=true` sau khi chủ dự án xem `plan` | Ruleset của bốn repo yêu cầu check `required` |
| 9 | ADR khớp luật | Đối chiếu phiên bản và tên thư viện giữa `docs/adr/` và `docs/rules/` | Không mâu thuẫn |

## Rule-breaking probes

Mỗi phép thử làm trên một nhánh tạm trong bản clone, ghi kết quả, rồi xoá nhánh. Không phép thử nào được để lại thay đổi trên `develop` hay `main`.

| Phép thử | Kết quả mong đợi | Luật |
|---|---|---|
| Commit với thông điệp `update stuff` | Hook `commit-msg` từ chối | CORE-03 |
| Tạo nhánh `my-branch` rồi push | Hook `pre-push` từ chối | CORE-02 |
| `git push origin develop` trực tiếp | GitHub từ chối do ruleset | CORE-04 |
| `git push --force origin develop` | GitHub từ chối | CORE-04 |
| PR có một job CI đỏ | Nút merge bị khoá | CORE-13 |
| Commit một chuỗi có dạng khoá bí mật giả | gitleaks ở hook từ chối | CORE-06 |
| Thêm tham chiếu `Domain` sang `Infrastructure` | Test kiến trúc đỏ | BE |
| Thêm gói MediatR vào `Directory.Packages.props` | Test kiến trúc hoặc job `licences` đỏ | CORE-01 |
| Sửa tay `backend/api/openapi/v1.json` | Job `contract` đỏ | API |
| `import` từ `prototypes/` vào `src/` ở frontend | `biome ci` đỏ | FE |
| Sửa một file luật tiếng Anh, không sửa bản dịch | Job `docs` của workspace đỏ | CORE-07 |
| Sửa tay một file trong `.policy/` của repo con | Job `policy` đỏ | CORE-11 |

## Implementation Steps

1. Xác nhận phase 2 đến 6 đã merge; ghi SHA của `develop` ở từng repo vào báo cáo.
2. Chạy kiểm 1 đến 4 trên bản clone sạch.
3. Chạy kiểm 5; nếu client thay đổi thì mở PR `chore/sync-api-contract` ở `frontend`.
4. Chạy kiểm 6 và 7; trình `tofu plan` của kiểm 8 cho chủ dự án, áp sau khi được đồng ý.
5. Chạy mười hai phép thử phá luật; ghi lệnh, kết quả và thông báo lỗi của từng phép thử.
6. Chạy `ak-security` và `ak-code-review` trên diff `main..develop` của từng repo.
7. Với mỗi mục không đạt: mở issue ở repo tương ứng, giao cho phase sở hữu, chạy lại mục đó sau khi sửa.
8. Viết báo cáo cổng `plans/reports/gate-<ngày>-foundation-conformance.md`: bảng kết quả, phép thử, việc còn mở, điều chưa kiểm được.
9. Trình báo cáo cho chủ dự án và hỏi có duyệt mốc không.
10. Sau khi được duyệt: ở mỗi repo cắt `release/0.1.0` từ `develop`, mở PR vào `main` có ghi câu đồng ý, merge bằng merge commit, gắn tag `v0.1.0`, merge ngược `main` về `develop`.
11. Đồng bộ trạng thái plan bằng `ak plan`, ghi nhật ký bằng `ak-journal`.

## Todo

- [ ] Ghi SHA `develop` của bốn repo
- [ ] Chạy kiểm 1 đến 4 trên bản clone sạch
- [ ] Đồng bộ hợp đồng API và xử lý sai khác
- [ ] Chạy kiểm infra và CI
- [ ] Bật status check bắt buộc sau khi chủ dự án xem `plan`
- [ ] Chạy mười hai phép thử phá luật và ghi kết quả
- [ ] Rà bảo mật và rà code trên bốn repo
- [ ] Giao việc sửa cho phase sở hữu và kiểm lại
- [ ] Viết báo cáo cổng
- [ ] Trình chủ dự án duyệt mốc
- [ ] Phát hành `v0.1.0` ở bốn repo sau khi được duyệt
- [ ] Đồng bộ trạng thái plan và ghi nhật ký

## Success Criteria

- Báo cáo cổng tồn tại và mỗi dòng của hai bảng trên có kết quả kèm bằng chứng (lệnh và đầu ra rút gọn).
- Mười hai phép thử đều bị chặn đúng cơ chế mong đợi, hoặc mục chưa chặn được có issue và ADR ngoại lệ được chủ dự án duyệt.
- `gh api repos/bavanchun/<repo>/rulesets` cho thấy check `required` là bắt buộc ở cả bốn repo.
- `git tag --list v0.1.0` có kết quả ở cả bốn repo và tag nằm trên `main`.
- `git log main..develop` rỗng ở cả bốn repo sau khi merge ngược.
- `ak plan status` báo bảy phase hoàn thành.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Một phép thử phá luật không bị chặn | Thao tác trái luật thành công | Hoàn tác ngay, mở issue, không duyệt mốc cho tới khi có cơ chế hoặc ADR ngoại lệ |
| Phép thử để lại rác trên nhánh chung | `git log` của `develop` có commit thử | Chỉ thử trên nhánh tạm và bản clone; kiểm `git status` và danh sách nhánh trước khi kết thúc |
| Bật status check bắt buộc làm kẹt mọi PR | PR treo ở Pending | Job `required` phải luôn chạy; nếu kẹt thì áp lại với `enforce_checks=false` và điều tra |
| Chủ dự án chưa duyệt | Không có câu đồng ý | Dừng sau bước 9; `develop` vẫn dùng được cho Giai đoạn 1 |
