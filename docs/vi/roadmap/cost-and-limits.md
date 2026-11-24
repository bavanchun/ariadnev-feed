---
source: docs/roadmap/cost-and-limits.md
source_sha256: 815da6e0f57c6b85627195e6c2a6b95796cd5573f060268f9283f834cf5a7aec
---

# Chi phí và hạn mức tại thời điểm nghiên cứu

Số liệu lấy từ [nghiên cứu nguồn dữ liệu và dịch vụ ngày 2026-11-22](../../../plans/reports/researcher-261122-2159-data-sources-and-services.md). Giá tại thời điểm nghiên cứu chưa gồm thuế và có thể thay đổi theo nhà cung cấp. Các số ước lượng được ghi rõ bên dưới.

## GitHub GraphQL và lưu trữ snapshot

| Hạng mục | Bằng chứng hoặc ước lượng |
|---|---|
| Hạn mức GraphQL chính | 5.000 điểm/giờ cho token người dùng đã xác thực, theo kiểm chứng của nghiên cứu. |
| Cỡ lô và chi phí đo được | Tối đa 100 ID trong một lệnh `nodes(ids:)`. Phép thử trực tiếp đo một điểm cho lô lấy số sao và số fork. |
| Quét 50.000 repo mỗi ngày | Ước tính 500 lệnh gọi và 500 điểm/ngày theo mức phí đo được. |
| Nhóm đang nóng chụp mỗi giờ | Ước tính 20 điểm/giờ cho 2.000 repo hoặc 50 điểm/giờ cho 5.000 repo. |
| Số dòng | Quét 50.000 repo mỗi ngày sinh khoảng 18,25 triệu dòng/năm. Nhóm nóng 2.000 repo chụp mỗi giờ thêm khoảng 17,5 triệu dòng/năm. |
| Dung lượng | Nghiên cứu ước tính khoảng 2–5 GB/năm cho 20–50 triệu dòng snapshot với một chỉ mục kết hợp, chưa tính vector và bảng tin. |

Nhóm đang nóng chụp mỗi giờ chi phối tốc độ tăng dung lượng. Cần tính thời gian lưu giữ và tổng hợp dữ liệu khi lập kế hoạch Giai đoạn 2.

## PostgreSQL managed và VPS

| Hạng mục | Bằng chứng hoặc ước lượng |
|---|---|
| Gói lưu trữ PostgreSQL miễn phí | Đã kiểm chứng Supabase Free có 500 MB và Neon Free có 1 GB mỗi project. Cả hai thấp hơn dung lượng ước tính của một năm snapshot. |
| Supabase Pro | Giá công bố từ 25 USD/tháng, gồm 8 GB đĩa theo gói được nghiên cứu. |
| Neon Launch | Đơn giá công bố là 0,106 USD/CU-giờ và 0,35 USD/GB-tháng. Nghiên cứu ước tính khoảng 21 USD/tháng với 0,25 CU chạy liên tục và 5 GB lưu trữ. |
| Cấu hình VPS | Nghiên cứu ước tính RAM 4 GB là mức tối thiểu thực tế khi giới hạn bộ nhớ từng container, còn 8 GB thoải mái hơn. |
| Chi phí VPS | Ví dụ giá công bố cho RAM 4 GB gồm DigitalOcean Basic 24 USD/tháng và Hetzner CPX22 ở Singapore 26,99 EUR/tháng. Chưa xác minh cấu hình DigitalOcean này có ở Singapore. Trang đặt máy Hetzner báo không có hàng khi tra cứu. |
| Máy chủ production (hiện tại) | Chi phí VPS và PostgreSQL managed được hoãn lại trong thời gian máy HP của chủ dự án chạy backend ([ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md)). |

Dự trù khoảng 20–25 USD/tháng cho database khi dung lượng snapshot tăng. Chọn và tính giá VPS cùng database trong một khu vực khi lập kế hoạch production.

## Embedding trên Cloudflare Workers AI

| Hạng mục | Bằng chứng hoặc ước lượng |
|---|---|
| Hạn mức miễn phí hằng ngày | 10.000 neuron/ngày, làm mới lúc 00:00 UTC. Request trên Workers Free lỗi khi dùng hết hạn mức. |
| Giới hạn request embedding | Đã kiểm chứng 3.000 request/phút. |
| Đơn giá trả phí | 0,011 USD mỗi 1.000 neuron. Workers Paid có giá từ 5 USD/tháng tại thời điểm nghiên cứu. |
| Số văn bản qua `bge-m3` | Với 1.075 neuron cho một triệu token, hạn mức miễn phí xử lý ước tính 46.500–93.000 văn bản ngắn mỗi ngày, tương ứng 200–100 token mỗi văn bản. Đây là ước lượng theo ngân sách token. |

Giai đoạn 6 cần đánh giá độ phù hợp của kết quả tiếng Việt và lên kế hoạch tạo lại embedding khi đổi mô hình. Ước lượng số văn bản chỉ phản ánh hạn mức xử lý.
