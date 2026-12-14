---
source: docs/adr/0037-collect-star-snapshots-and-rank-repositories.md
source_sha256: a8c0a2cc84a205facea205013a86985889c51b11348b233ee85e945af9a1b40f
---

# 0037 Thu thập ảnh chụp số sao và xếp hạng repository

## Trạng thái

Được chủ dự án chấp thuận ngày 2026-12-14 (Asia/Saigon). Dựa trên [ADR 0019](0019-define-product-scope-and-sources.md), vốn đã chấp thuận ảnh chụp số sao từ GitHub API để tính điểm tăng trưởng, cùng Search API và GH Archive để khám phá ứng viên.
Đã sửa đổi ngày 2026-12-15 (chờ chủ dự án duyệt): repository đã tạm dừng có thể hoạt động lại, và việc loại trừ gắn với chính repository thay vì với tên được liệt kê (xem Khám phá và theo dõi). Trưởng dự án quyết định cả hai luật theo ủy quyền của chủ dự án; ủy quyền đó không duyệt ADR nào.

Các lựa chọn dưới đây được chốt trong phiên xác thực của [kế hoạch xếp hạng tăng trưởng repository](../../../plans/261214-2002-repository-growth-rankings/plan.md), theo ủy quyền của chủ dự án. Ủy quyền đó không duyệt ADR nào, không cho phép merge vào `main` và không tạo tài khoản nào.

## Bối cảnh

Giai đoạn 2 của [lộ trình](../roadmap/roadmap.md) xếp hạng repository GitHub theo mức tăng sao trong một ngày, một tuần và một tháng, và hiển thị lịch sử sao. Một lần đọc từ GitHub không cho được lịch sử này, nên sản phẩm phải lưu mỗi ngày một số sao cho mỗi repository. Việc đó thêm một module và schema, một bảng phân vùng, một thông tin xác thực đi ra ngoài và hai host đích bên ngoài.

Số đo ngày 2026-12-14 cho biết cỡ của tập ứng viên. Truy vấn `stars:>=500 pushed:>=2026-12-07` khớp 27.200 repository, `created:>=2026-11-14 stars:>=50` khớp 5.469 và `stars:>=500` khớp 127.638. GH Archive của ngày UTC 2026-12-12 nặng 117 MB đã nén, có 4.685 bản ghi `WatchEvent` trên 3.446 repository, trong đó 4 repository có từ 25 bản ghi và 79 repository có từ 5 bản ghi.

## Quyết định

### Module và lưu trữ

- Module `Repositories` sở hữu schema `repositories` ([ADR 0026](0026-ingest-feeds-through-module-schemas-and-the-outbox.md)). Cả hai host đều nạp module. Chỉ host Ingestion ghi dữ liệu khám phá, ảnh chụp và bảng xếp hạng; API chỉ đọc.
- `star_snapshots` được phân vùng theo khoảng, mỗi tháng một phân vùng theo `snapshot_date`, bằng SQL trong migration EF. Bộ thu thập tạo phân vùng trước hai tháng và không có phân vùng mặc định.
- Dòng ảnh chụp giữ khóa UUID v7 như mọi bảng. Việc này tốn thêm khoảng 25% dung lượng, và dự án không xin ngoại lệ.
- Ảnh chụp được giữ theo ngày trong 13 tháng, sau đó chỉ giữ các dòng ngày thứ Hai.
- Giai đoạn 2 chỉ hỗ trợ GitHub. GitLab vẫn thuộc phạm vi sản phẩm của ADR 0019 và được hoãn; chưa giai đoạn nào trong lộ trình nhận phần này.

### Khám phá và theo dõi

- Ứng viên đến từ hai truy vấn Search API, `created:>=today-30d stars:>=50` và `stars:>=500 pushed:>=today-7d`, và từ GH Archive với công tắc bật tắt riêng.
- Một repository từ GH Archive được tra cứu khi có ít nhất 5 bản ghi `WatchEvent` trong một ngày UTC, và được nhận khi có ít nhất 50 sao. GH Archive chỉ là gợi ý, không bao giờ là nguồn số liệu xếp hạng.
- Loại bỏ repository fork, đã lưu trữ, bị vô hiệu hóa và mirror. Một danh sách loại trừ thủ công trong cấu hình xử lý lạm dụng và cày sao; Giai đoạn 2 không có phát hiện tự động. Mọi ngưỡng đều là giá trị cấu hình.
- Tối đa 50.000 repository ở trạng thái hoạt động. Một repository bị tạm dừng sau 60 ngày có mức tăng ròng trong 30 ngày dưới 10 sao và không có vị trí trong top 1.000, và vẫn giữ lịch sử. Khi chạm trần, ứng viên mới đẩy ra repository đang hoạt động có mức tăng ròng 30 ngày thấp nhất trong số đã được theo dõi ít nhất 30 ngày và không có vị trí trong top 1.000.
- Một repository đã tạm dừng, dù do nhiều ngày ít biến động hay bị đẩy ra khi chạm trần, quay lại qua quy trình nhận thông thường khi đã tăng ít nhất `Eviction:PauseBelowGain` (10) sao kể từ lần đọc cuối trước khi tạm dừng. Trần áp dụng cho nó như cho mọi ứng viên mới, và lịch sử được giữ lại. Thời gian tạm dừng để lại một khoảng trống và không nội suy gì: repository vào bảng xếp hạng ngày sau một ngày, nhưng chỉ vào bảng tuần và tháng khi ngày đầu cửa sổ tương ứng có ảnh chụp. Sau đợt tạm dừng dài hơn 30 ngày, job bảo trì hằng ngày đo mức tăng so với ảnh chụp cuối cùng trước khi tạm dừng. Chỉ đáp ứng lại tiêu chí nhận là chưa đủ, vì một repository 500 sao ít biến động nhưng vẫn push sẽ tự đảo ngược việc bị loại ra của mình mỗi ngày.
- Việc loại trừ gắn với node ID GitHub của repository ngay lần đầu tên được liệt kê khớp với một ứng viên hoặc một bản ghi đang theo dõi. Nó được lưu thành một bản ghi `excluded` không chiếm chỗ dưới trần, job bảo trì hằng ngày cũng so khớp cả bí danh, và bản ghi đã loại trừ không bao giờ hoạt động lại. Xóa tên khỏi danh sách không gỡ việc loại trừ đã có; việc đó cần một thay đổi trạng thái thủ công, có sao lưu. Rủi ro còn lại được chấp nhận: repository nằm trong danh sách mà đổi tên trước khi từng xuất hiện làm ứng viên dưới tên đã liệt kê thì không bị bắt. Muốn khép khoảng hở này, job bảo trì phải tra các tên được liệt kê qua GitHub, điều mà Giai đoạn 2 không bổ sung.
- Mỗi ngày một đợt quét, bắt đầu lúc 00:00 UTC, đọc mọi repository đang theo dõi. Không có nhóm nóng quét theo giờ.
- Repository đổi tên được theo dõi bằng node ID, và tên cũ trỏ sang tài nguyên mới. Repository chỉ chuyển sang `gone` khi GitHub báo không tìm thấy node, không bao giờ do lỗi khác. Nó được đọc lại mỗi ngày trong 30 ngày, trở về `active` nếu có phản hồi, nếu không thì ảnh chụp của nó bị xóa.

### Xếp hạng

- Ngày được tính theo UTC. 00:00 UTC là 07:00 ở Asia/Saigon, và giao diện hiển thị giờ theo múi của người xem.
- Mỗi kỳ xếp hạng theo số sao tăng ròng tuyệt đối trong cửa sổ trượt 1, 7 hoặc 30 ngày, tính lại hằng ngày. Khi hòa, repository có phần trăm tăng cao hơn đứng trước, sau đó theo `owner/name` tăng dần.
- Repository cần tăng ít nhất 1 sao và có ảnh chụp tại đầu cửa sổ. Khi GitHub tạo repository vào đúng hoặc sau đầu cửa sổ, mốc gốc còn thiếu được tính là 0 và phần trăm tăng là null, vì số sao thật lúc đó bằng không. Các trường hợp khác chỉ hiển thị phần trăm khi có từ 100 sao ở đầu cửa sổ. Không giá trị thiếu nào khác được điền vào.
- API liệt kê top 100 và mỗi lần chạy lưu top 1.000. Hạng trước là vị trí trong lần chạy cùng kỳ của ngày trước đó.
- Không nạp bù: lịch sử bắt đầu từ ảnh chụp đầu tiên và trang ghi rõ từ khi nào. Một kỳ chỉ được công bố khi ngày mốc gốc của nó có ảnh chụp, nên bảng xếp hạng tháng xuất hiện sau 30 ngày.
- Bảng xếp hạng được tính khi đợt quét đã phủ ít nhất 99% repository đang hoạt động. Đến 06:00 UTC, job thử lại mỗi 15 phút; sau đó nó vẫn công bố, ghi lại độ phủ và tăng bộ đếm công bố trễ.

### Trang hiển thị gì

- Không đo được lượt bỏ sao và dòng sao thêm vào, bớt đi từ ảnh chụp số đếm. Các trường này là tùy chọn trong view model; trang vẽ thay đổi ròng theo ngày.
- Mô tả được hiển thị đúng như GitHub công bố, không dịch trước khi có tính năng AI ở Giai đoạn 6.
- Phần tin tức trên trang repository để trống đến Giai đoạn 4. Repository liên quan là tối đa bốn repository đang theo dõi có chung topic, nếu không thì chung ngôn ngữ, xếp theo mức tăng tuần.
- Các ô trang chủ `top-repos`, `rising` và `languages` đọc từ bảng xếp hạng; `pulse` và `live` giữ trạng thái chưa có dữ liệu.

### Thông tin xác thực và host đích

- Token là personal access token loại fine-grained, chỉ đọc repository công khai, có hạn dùng và runbook xoay vòng. Token chỉ đến host Ingestion, qua `Repositories__GitHub__Token`, và không bao giờ bị ghi log, đưa vào trace, trả về hay lưu trong cơ sở dữ liệu.
- Chủ dự án tạo tài khoản máy riêng và token. Dùng token trên tài khoản của chính chủ dự án, hoặc token loại classic làm phương án dự phòng, cũng cần chủ dự án quyết định.
- Hai host `api.github.com` và `data.gharchive.org` đi qua `AddressGuard` với `UseProxy = false`, có timeout kết nối, timeout tổng và giới hạn kích thước phản hồi.
- Mỗi lần chạy job được giành bằng một dòng `job_runs` có khóa duy nhất, nên instance Ingestion thứ hai không thể chạy cùng một đợt quét.

### Tích lũy dữ liệu và phát triển cục bộ

- 30 ngày dữ liệu được tích lũy trên stack production ở ASUS ([ADR 0034](0034-host-ariadnevfeed-on-asus.md)) nếu đã chuyển đổi khi bản phát hành backend đầu tiên ra mắt, nếu chưa thì trên stack diễn tập ở ASUS. Lúc chuyển đổi, schema `repositories` được đưa sang production bằng dump và restore sau khi sao lưu, và chủ dự án xác nhận lần restore đó.
- Dữ liệu cho hành trình cục bộ đến từ một seeder chỉ tồn tại trong bản build Debug, ghi lịch sử giả lập qua chính kho ảnh chụp thật.

## Giới hạn của nhà cung cấp

Đối chiếu với tài liệu chính thức ngày 2026-12-14.

| Sự kiện | Tình trạng |
|---|---|
| GraphQL cho phép 5.000 điểm mỗi giờ với token người dùng. Giới hạn phụ gồm 100 request đồng thời và 2.000 điểm mỗi phút trên endpoint GraphQL. | Đã xác minh: [giới hạn GraphQL](https://docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api) |
| Search cho phép 30 request đã xác thực mỗi phút (không tính tìm mã nguồn) và trả tối đa 1.000 kết quả mỗi lần tìm. | Đã xác minh: [REST search](https://docs.github.com/en/rest/search/search) |
| Token fine-grained đọc được dữ liệu repository công khai qua GraphQL. | Đã xác minh khi đọc hai trang cùng nhau: GraphQL nhận [personal access token](https://docs.github.com/en/graphql/guides/forming-calls-with-graphql), và mọi [token fine-grained](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) đều có quyền đọc repository công khai. Cần xác nhận bằng một lần gọi thật trước khi dựa vào. |
| GitHub gửi header phản hồi chứa ngày hết hạn của token. | `[UNVERIFIED]`: không tìm thấy trong các trang tài liệu đã kiểm tra. |

## Điều khoản tập dữ liệu GH Archive

Dự án GH Archive [nêu rõ](https://github.com/igrigorik/gharchive.org) rằng mã nguồn và tài liệu theo MIT, nội dung trang theo CC-BY-4.0, còn tập dữ liệu "includes material that may be subject to third party rights" (có nội dung có thể chịu quyền của bên thứ ba). Vì vậy các giấy phép đó không bao trùm chính dữ liệu. AriadnevFeed chỉ đếm sự kiện và không lưu nội dung nào của archive. Ngày 2026-12-14, chủ dự án chấp nhận dùng GH Archive chỉ ở mức đếm số sự kiện, và việc rà soát pháp lý điều khoản tập dữ liệu thực hiện ở Giai đoạn 9. Chủ dự án có thể tắt GH Archive bất cứ lúc nào.

## Hệ quả

- Không dựng lại được lịch sử: nó bắt đầu từ lần theo dõi đầu tiên, và ảnh chụp đã mất không thể bù lại.
- Đợt quét bắt đầu trễ làm cửa sổ lệch đi vài giờ.
- GitHub có thể đổi cách tính điểm hoặc giới hạn phụ, và token hết hạn làm việc thu thập dừng lại.
- Trần 50.000 tương ứng tối đa khoảng 18,25 triệu dòng mỗi năm, chừng 2,5 đến 3,5 GB, đây là ước tính còn phải đo. Một đợt quét hằng ngày tốn khoảng 500 điểm GraphQL trong số 120.000 điểm mỗi ngày mà giới hạn theo giờ cho phép. Kế hoạch không phát sinh chi phí và không thêm gói runtime.

## Phương án bị loại

- **Lấy GH Archive làm nguồn đúng cho xếp hạng:** ADR 0019 đã loại; sự kiện không có lượt bỏ sao và không đầy đủ.
- **Nhóm nóng quét theo giờ:** tốn thêm dung lượng và request mà không phục vụ kết quả nào đã nêu cho Giai đoạn 2.
- **Module read model riêng nạp bằng sự kiện:** thêm một chặng cho dữ liệu chỉ có một bên ghi.
- **Nội suy mốc gốc còn thiếu:** tạo ra số liệu không có thật.
- **Từ chối ứng viên mới khi chạm trần:** repository tăng nhanh sẽ bị chặn cho đến đợt tạm dừng đầu tiên.

## Nguồn

- [Kế hoạch xếp hạng tăng trưởng repository](../../../plans/261214-2002-repository-growth-rankings/plan.md), Validation Log
- [ADR 0019 Xác định phạm vi sản phẩm và điều kiện nguồn](0019-define-product-scope-and-sources.md)
- [Chi phí và giới hạn](../roadmap/cost-and-limits.md)
