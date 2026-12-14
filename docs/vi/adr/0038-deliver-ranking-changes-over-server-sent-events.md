---
source: docs/adr/0038-deliver-ranking-changes-over-server-sent-events.md
source_sha256: 5e059fffaf71129c1a8d59bf8021a9a799d6a80158b1bac151f79f31a3d60b4b
---

# 0038 Đẩy thay đổi xếp hạng qua server-sent events

## Trạng thái

Đề xuất ngày 2026-12-14 (Asia/Saigon). Được chấp thuận khi chủ dự án duyệt pull request thêm ADR này. Lần duyệt đó cũng bao gồm ngoại lệ cho luật API-02 trong [luật hợp đồng API](../rules/api-contract.md).

## Bối cảnh

Điều kiện hoàn thành Giai đoạn 2 trong [lộ trình](../roadmap/roadmap.md) yêu cầu server-sent events (SSE) đẩy thay đổi xếp hạng. Host Ingestion công bố bảng xếp hạng mỗi ngày một lần ([ADR 0037](0037-collect-star-snapshots-and-rank-repositories.md)). Host API không có đường ra mạng công cộng và không tiêu thụ từ broker. Trình duyệt chỉ gọi BFF trên Cloudflare Workers ([ADR 0014](0014-use-tanstack-start-workers-bff.md)). Luồng SSE là `text/event-stream`, loại mà API-02 chưa cho phép.

## Quyết định

### Luồng của API

- `GET /v1/rankings/events` không yêu cầu đăng nhập và trả về `text/event-stream`. Tài nguyên gốc quảng bá nó qua quan hệ `liveUpdates`.
- Sự kiện chỉ là thông báo: ID sự kiện là ngày số liệu (as-of), tên là `rankings-published`, dữ liệu gồm ngày, các kỳ và thời điểm công bố. Client tải lại các tài nguyên đang hiển thị.
- Luồng gửi gợi ý `retry` 10 giây và một dòng chú thích heartbeat mỗi 20 giây, rồi đóng sau 15 phút. Khi kết nối lại, `Last-Event-ID` phát lại tối đa 7 lần công bố gần nhất; ID sai định dạng bị bỏ qua.
- Mỗi instance API nhận tối đa 1.000 kết nối, vượt quá thì trả 503 kèm `Retry-After`. Trần tính theo instance, không bao giờ theo IP client: mọi trình duyệt đều đến từ địa chỉ của Cloudflare Worker, nên trần theo IP sẽ bóp tất cả cùng lúc.
- Mỗi người nghe có một hàng đợi nhỏ có giới hạn, và mọi luồng đều kết thúc khi host dừng.

### Phát hiện lần công bố mới

Mỗi instance API hỏi bảng `repositories.ranking_publications` trong cơ sở dữ liệu 15 giây một lần, bất kể số kết nối, rồi phát lần công bố mới hơn cho người nghe của chính nó. Không thêm exchange trên broker và không dùng pub/sub của Valkey. Việc công bố chỉ diễn ra mỗi ngày một lần, cơ sở dữ liệu vốn đã là nguồn đúng để phát lại, và hàng đợi `platform.events` hiện có là hàng đợi công việc kiểu cạnh tranh người tiêu thụ, không thể phát tán đến nhiều instance API nếu không đổi topology ([ADR 0009](0009-use-valkey-and-rabbitmq.md)).

### Route của BFF

`GET /api/live/rankings` chuyển tiếp luồng phản hồi từ upstream, nên trình duyệt không bao giờ gọi backend. Route chỉ chuyển `Last-Event-ID`, không gửi cookie hay token lên upstream và hủy request upstream khi trình duyệt ngắt kết nối. `/api/*` vốn đã nằm ngoài cache của service worker.

### Ngoại lệ cho API-02

Chỉ quan hệ `liveUpdates` được trả `text/event-stream`. Mọi tài nguyên khác giữ media type HAL. Lỗi trên endpoint luồng, kể cả 406 và 503, vẫn là Problem Details (API-04). Không nới lỏng test nào hiện có; thao tác mới có các phép khẳng định riêng.

## Sự kiện về nền tảng

Đối chiếu với tài liệu chính thức ngày 2026-12-14.

| Sự kiện | Tình trạng |
|---|---|
| ASP.NET Core 10 có `TypedResults.ServerSentEvents` trên `IAsyncEnumerable<SseItem<T>>`. | Đã xác minh: [tham chiếu API](https://learn.microsoft.com/en-us/dotnet/api/microsoft.aspnetcore.http.typedresults.serversentevents?view=aspnetcore-10.0) |
| .NET 10 mô tả kết quả đó thế nào trong tài liệu OpenAPI được sinh ra. | `[UNVERIFIED]`: các trang tài liệu .NET 10 đã kiểm tra không nói gì. |
| Worker được kích hoạt bằng HTTP không có giới hạn cứng về thời lượng khi client còn kết nối, và thời gian chờ mạng không tính vào CPU. | Đã xác minh: [giới hạn Workers](https://developers.cloudflare.com/workers/platform/limits/) |
| Proxy read timeout của Cloudflare là 125 giây, nên heartbeat 20 giây nằm an toàn bên trong. | Đã xác minh: [giới hạn kết nối](https://developers.cloudflare.com/fundamentals/reference/connection-limits/) |
| Luồng đi qua Worker và Cloudflare Tunnel mà không bị đệm. | `[UNVERIFIED]`: sẽ kiểm tra trên luồng đã triển khai. |

## Hệ quả

- Một lần công bố dự kiến đến được trình duyệt đang kết nối trong vòng 30 giây sau khi commit.
- Mỗi tab đang mở giữ một request Worker và một kết nối API, và mỗi luồng hiện trong trace dưới dạng một span dài tối đa 15 phút.
- Mỗi instance API thêm một truy vấn cơ sở dữ liệu nhỏ mỗi 15 giây.
- Khi có nhiều instance, tổng trần kết nối tăng theo số instance.
- Endpoint luồng không yêu cầu đăng nhập, nên một client có thể chiếm nhiều trong 1.000 chỗ. Trần toàn cục giới hạn bộ nhớ, không bảo đảm công bằng.
- Nếu Cloudflare đệm hoặc cắt luồng, bước kiểm tra phát hành sẽ dừng bản phát hành và thiết kế được xem lại. Các trang vẫn hoạt động khi không có cập nhật trực tiếp.

## Phương án bị loại

- **WebSocket:** không cần giao tiếp hai chiều.
- **Phát tán qua Durable Object:** thêm nhiều thành phần cho khoảng một sự kiện mỗi ngày.
- **Exchange fan-out của RabbitMQ hoặc pub/sub của Valkey:** thêm topology hay kênh mới cho một sự kiện mà cơ sở dữ liệu đã ghi lại.
- **Mỗi kết nối tự hỏi cơ sở dữ liệu:** tải tăng theo số client.
- **Tài nguyên HAL "lần công bố mới nhất" do BFF hỏi định kỳ:** lộ trình yêu cầu SSE. Đây vẫn là phương án dự phòng nếu chủ dự án từ chối ngoại lệ.

## Nguồn

- [Kế hoạch xếp hạng tăng trưởng repository](../../../plans/261214-2002-repository-growth-rankings/plan.md), Validation Log
- [ADR 0009 Dùng Valkey và RabbitMQ](0009-use-valkey-and-rabbitmq.md)
- [ADR 0014 Dùng TanStack Start trên Workers làm BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0037 Thu thập ảnh chụp số sao và xếp hạng repository](0037-collect-star-snapshots-and-rank-repositories.md)
