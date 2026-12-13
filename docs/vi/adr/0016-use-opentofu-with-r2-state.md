---
source: docs/adr/0016-use-opentofu-with-r2-state.md
source_sha256: 3d8b83bd510223baaf94722a14e7039598f0b426e250a7bf4bef5af024544be3
---

# 0016 Dùng OpenTofu với state mã hoá trên R2

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

Được [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) sửa đổi ngày 2026-12-13: cấu hình khai báo bốn repo là công khai.

## Bối cảnh

Cấu hình quản trị repo được quản lý dưới dạng mã. Stack cần state dùng chung, cơ chế tránh thao tác đồng thời và mã hoá state cùng plan đã lưu.

## Quyết định

Dùng OpenTofu với backend Cloudflare R2 tương thích S3 và `use_lockfile = true`. Mã hoá state và plan đã lưu ở phía client. Nghiên cứu ngày 2026-11-22 đã kiểm chứng OpenTofu 1.13.9 và provider `integrations/github` 6.13.0. Ghim chính xác phiên bản provider và giữ tệp khoá. Giới hạn token R2 ở quyền truy cập object trong bucket state. Ưu tiên token GitHub fine-grained có hạn, phạm vi đúng bốn repo.

## Hệ quả

Giữ state và plan ngoài Git. Ngày 2026-11-22, khung hạ tầng đã kiểm chứng cơ chế khoá khi hai phiên truy cập R2 đồng thời. Phiên đầu giữ khoá ở lời nhắc xác nhận của `tofu apply`. Phiên thứ hai chạy `tofu plan -lock-timeout=0` và nhận lỗi `412 PreconditionFailed` từ R2 kèm thông tin phiên giữ khoá. Phiên đầu sau đó huỷ lệnh apply và không thay đổi tài nguyên.

Khoá object dự kiến của `use_lockfile` là `github/terraform.tfstate.tflock`. Lần liệt kê bucket sau các lượt apply chỉ trả về `github/terraform.tfstate`. Kết quả này xác nhận không còn object khoá sau khi các thao tác kết thúc. Lỗi cạnh tranh khoá của OpenTofu là bằng chứng về phiên giữ khoá trong lúc thử. Object state tải về có trường `encrypted_data` và không có tên tài nguyên ở dạng văn bản rõ.

Chủ dự án phê duyệt từng lượt áp dụng cấu hình cho từng repo. Cả bốn repo đều private, có nhánh mặc định `develop` và ruleset đang hoạt động trên `main` và `develop`. GitHub chấp nhận ruleset trên các repo private. Chủ dự án đã kiểm chứng GitHub từ chối push thẳng vào `develop` với lỗi `GH013` và yêu cầu pull request.

Chủ dự án chấp nhận các lựa chọn về quyền truy cập và cưỡng chế sau đây cho giai đoạn nền móng.

| Mục | Lựa chọn đã chấp nhận |
|---|---|
| Token truy cập cá nhân GitHub | Token fine-grained có phạm vi toàn bộ repo của tài khoản để dùng lại cho tự động hoá sau này, rộng hơn bốn repo do stack này quản lý. Token hết hạn ngày 2027-11-23. |
| Token R2 | Chỉ có quyền đọc và ghi object trong bucket state. Token hết hạn ngày 2027-11-22. |
| Quyền vault exec | Quyền cho `tofu` không hết hạn và được gắn với đường dẫn đến tệp thực thi. Đường dẫn mới cần cấp quyền lại. |
| Bypass ruleset | Danh sách bypass để trống. Yêu cầu pull request áp dụng cả với chủ dự án. |

## Phương án đã loại

- Terraform. Giấy phép BSL nằm ngoài chính sách đã chọn.
- Lưu state riêng trên mỗi máy. Người vận hành đồng thời sẽ thiếu điểm điều phối chung.

## Nguồn

- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase hạ tầng và quản trị](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [PR khung hạ tầng và kết quả kiểm chứng](https://github.com/bavanchun/ariadnev-feed-infra/pull/1)
- [ADR 0004](0004-apply-two-licence-tiers.md)
