---
source: docs/adr/0016-use-opentofu-with-r2-state.md
source_sha256: b2d4aa37da441a37437b27f5228c231132f74cd3788f5cfe0d5be3ad5e298625
---

# 0016 Dùng OpenTofu với state mã hoá trên R2

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Cấu hình quản trị repo được quản lý dưới dạng mã. Stack cần state dùng chung, cơ chế tránh thao tác đồng thời và mã hoá state cùng plan đã lưu.

## Quyết định

Dùng OpenTofu với backend Cloudflare R2 tương thích S3 và `use_lockfile = true`. Mã hoá state và plan đã lưu ở phía client. Nghiên cứu ngày 2026-11-22 đã kiểm chứng OpenTofu 1.13.9 và provider `integrations/github` 6.13.0. Ghim chính xác phiên bản provider và giữ tệp khoá. Giới hạn token R2 ở quyền truy cập object trong bucket state. Ưu tiên token GitHub fine-grained có hạn, phạm vi đúng bốn repo.

## Hệ quả

Giữ state và plan ngoài Git. Tài liệu OpenTofu và R2 đều mô tả cơ chế ghi có điều kiện dùng để khoá, nhưng chưa kiểm chứng cạnh tranh khoá trên R2 từ đầu đến cuối. Ghi cả lệnh và kết quả của hai phiên thử, gồm việc phiên thứ hai có bị từ chối không, object khoá có xuất hiện và được dọn không, cùng loại token GitHub chủ dự án chọn. Chỉ ghi loại và phạm vi token, không ghi giá trị.

## Phương án đã loại

- Terraform. Giấy phép BSL nằm ngoài chính sách đã chọn.
- Lưu state riêng trên mỗi máy. Người vận hành đồng thời sẽ thiếu điểm điều phối chung.

## Nguồn

- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase hạ tầng và quản trị](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [ADR 0004](0004-apply-two-licence-tiers.md)
