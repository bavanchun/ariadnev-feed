---
source: docs/adr/0020-require-consent-for-behavioural-data.md
source_sha256: 9b459355da0cadc6ec27ffeb65ab52e44ed6ad84254e44a8d86e89dc2cf17a20
---

# 0020 Yêu cầu đồng ý trước khi thu thập dữ liệu hành vi

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Người dùng có thể dùng feed public với chủ đề và nguồn tự chọn. Gợi ý theo hành vi cần thêm lịch sử đọc, lưu và gắn sao. Nghiên cứu ngày 2026-11-22 ghi nhận Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15 của Việt Nam có hiệu lực từ 2026-01-01 và lưu ý dữ liệu hành vi trực tuyến là dữ liệu nhạy cảm.

## Quyết định

Chỉ thu thập hành vi để gợi ý khi người dùng chủ động đồng ý cho mục đích này. Ghi nhận sự đồng ý và phiên bản điều khoản, cho phép rút lại và xoá dữ liệu hành vi liên quan khi rút. Cung cấp feed mặc định mà không yêu cầu đồng ý theo dõi. Tham vấn chuyên gia pháp lý trước khi mở public.

## Hệ quả

Tách đồng ý thu thập hành vi khỏi việc tạo tài khoản. Kiểm thử rút lại và xoá dữ liệu ở giai đoạn cá nhân hoá. Rà soát pháp lý cần xem xét các nghĩa vụ đánh giá, chuyển dữ liệu và việc lưu trữ xuyên biên giới. ADR này ghi quyết định sản phẩm và bối cảnh nghiên cứu, không đưa ra ý kiến pháp lý.

## Phương án đã loại

- Thu thập lịch sử hành vi mặc định hoặc gộp đồng ý vào quy trình tạo tài khoản. Cách này làm mất quyền chọn có bị theo dõi hay không.
- Chỉ đổi cách hiển thị gợi ý khi người dùng yêu cầu xoá. Thiết kế đã duyệt yêu cầu xoá dữ liệu hành vi.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu nguồn dữ liệu và dịch vụ](../../../plans/reports/researcher-261122-2159-data-sources-and-services.md)
- [Phase hồ sơ quyết định](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
