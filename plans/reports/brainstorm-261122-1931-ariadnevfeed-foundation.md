# AriadnevFeed: hợp đồng brainstorm nền móng

Ngày: 2026-11-22. Trạng thái: đã phỏng vấn xong, chưa lập kế hoạch, chưa có code.
Thư mục dự án đang trống và chưa là git repo.

## Outcome

Một sản phẩm public tại `feed.ariadnev.com` cho dev, song ngữ Việt/Anh, gồm:

- Feed tin công nghệ gom từ nhiều nguồn.
- Kho repo đã lưu của từng người dùng, nhập được star GitHub, có bộ sưu tập public.
- Bảng top repo tăng trưởng theo ngày, tuần, tháng, kèm trang repo có lịch sử sao.
- Bản tin hằng ngày có URL riêng theo ngày và gửi email.
- Command palette, phím tắt, tìm kiếm.
- Tóm tắt và dịch bằng AI là tuỳ chọn, người dùng tự gắn API key.
- Bề mặt cho AI agent: REST API public, MCP server từ xa, llms.txt và bản Markdown, WebMCP.

Dự án vừa là sản phẩm chạy thật, vừa là portfolio backend .NET của chủ dự án.

## Quyết định đã chốt

### Sản phẩm

| Hạng mục | Quyết định |
|---|---|
| Đối tượng | Public ngay từ v1 |
| Đăng nhập | GitHub, Google, email |
| Ngôn ngữ | Giao diện song ngữ Việt/Anh; nội dung giữ ngôn ngữ gốc |
| Nguồn tin | Hacker News, Lobsters, RSS blog kỹ thuật, GitHub Releases, GitHub/GitLab, Reddit, dev.to, Product Hunt |
| Trending | Kết hợp: trang trending làm nguồn phát hiện ứng viên, snapshot tự chụp làm số liệu xếp hạng |
| AI | Tuỳ chọn, BYOK; key mã hoá phía server |
| Nội dung public | Không dùng AI, xếp hạng thuần theo điểm số |

| Trang chủ | Bảng điều khiển bento tuỳ biến: kéo thả, đổi kích thước, thêm bớt ô, lưu bố cục theo người dùng |
| Cá nhân hoá | Gợi ý theo hành vi (đọc, lưu, star), chỉ bật khi người dùng đồng ý điều khoản; không đồng ý thì không thu thập hành vi |
| Realtime | SSE cho tin mới và thay đổi thứ hạng |
| Quản trị | Khu vực /admin trong web, phân quyền theo vai trò |
| Nhà cung cấp AI (BYOK) | Anthropic, OpenAI, Gemini, OpenRouter và mọi endpoint tương thích OpenAI |
| Thứ tự sau nền móng | Top repo tăng trưởng làm trước |
| Feed mặc định | Ai cũng tự chọn được chủ đề, ngôn ngữ lập trình và nguồn; gợi ý theo hành vi là lớp bật thêm sau khi đồng ý |
| Quy mô trending | Theo dõi khoảng 20–50 nghìn repo; chụp hằng ngày, nhóm đang nóng chụp hằng giờ |
| Nội dung tin | Chỉ lưu tiêu đề, trích đoạn, ảnh đại diện, điểm số và link gốc; không lưu toàn văn |
| Nguồn tiếng Việt | Có ở v1, qua RSS do admin quản lý; mỗi bài gắn nhãn ngôn ngữ |
| Di động | Responsive đầy đủ và PWA: cài được, đọc lại bản tin khi mất mạng |

### Thiết kế

| Hạng mục | Quyết định |
|---|---|
| Ngôn ngữ thiết kế | Bento hiện đại, tối trầm, một màu nhấn, có light mode |
| Màu nhấn | Xanh cyan |
| Kiểu chữ | Chưa chốt font cụ thể; phải chọn kỹ theo từng vai trò và từng ngôn ngữ, quyết định bằng trang mẫu chữ thật |
| Chuyển động | Mọi hiệu ứng phải mượt và chỉn chu; cần một hệ motion có token thời lượng, easing, ngân sách khung hình và chế độ giảm chuyển động |
| Nhận diện | Mới, token đặt tên trung tính để các sản phẩm Ariadnev khác dùng lại |

### Frontend

- TanStack Start, SSR trên Cloudflare Workers, cache ở edge.
- Tailwind v4 và shadcn/ui với design token riêng.
- Dữ liệu lấy từ API .NET qua client sinh tự động từ OpenAPI.

### Backend

| Hạng mục | Quyết định |
|---|---|
| Ngôn ngữ | .NET (ASP.NET Core), bản LTS mới nhất tại thời điểm lập kế hoạch |
| Kiến trúc | Clean Architecture nhiều tầng |
| Dịch vụ | Hai dịch vụ: API (REST public, MCP) và Ingestion Worker (thu thập, tính xếp hạng) |
| Giao tiếp nội bộ | gRPC giữa hai dịch vụ, sự kiện qua RabbitMQ |
| Database | PostgreSQL managed, tách khỏi máy chạy backend; khoá chính UUID v7 |
| Truy cập dữ liệu | EF Core cho nghiệp vụ và migration, Dapper cho truy vấn xếp hạng nặng |
| Cache | Redis |
| Xác thực | ASP.NET Core Identity và OpenIddict làm máy chủ OAuth/OIDC cho web, API bên thứ ba và MCP |
| Chuẩn API | Richardson Level 3 đầy đủ (HATEOAS), tài liệu OpenAPI 3.x |
| Hypermedia | HAL-FORMS: `_links`, `_embedded` và `_templates` mô tả hành động kèm trường nhập |
| Phiên bản API | Trong đường dẫn, bắt đầu từ `/v1` |
| Phiên web | BFF: tầng web giữ token phía server, trình duyệt chỉ có cookie HttpOnly; có chống CSRF |
| Thư viện | Chỉ dùng mã nguồn mở giấy phép tự do; chỗ thiếu thì tự viết lớp mỏng (dispatcher CQRS, outbox, consumer RabbitMQ) |
| Email | Dịch vụ email giao dịch sau một interface đổi được nhà cung cấp; gửi từ ariadnev.com với SPF, DKIM, DMARC |
| Truy cập API | Ẩn danh có giới hạn theo IP; API key cho người dùng đăng nhập; giới hạn tần suất đếm bằng Redis |
| Tìm kiếm | Postgres full-text và pgvector |
| Embedding | Workers AI của Cloudflare, Ingestion Worker gọi qua HTTP |
| Giám sát | OpenTelemetry, Prometheus, Loki, Tempo, Grafana |
| Local | .NET Aspire dựng toàn bộ môi trường |

### Hạ tầng và quy trình

- Bốn môi trường: local, preview theo PR, staging, production.
- Hạ tầng bằng code (Terraform).
- Ba repo: frontend, backend, infra. Cả ba private.
- Kiểm thử: unit, integration bằng Testcontainers, architecture test, contract test, E2E bằng Playwright, load test bằng k6.
- Nơi deploy: frontend trên Cloudflare; backend nhiều khả năng lên VPS, quyết sau. Backend đóng gói bằng container chuẩn để chạy được ở VPS lẫn dịch vụ container managed.
- Cloudflare giữ vai trò DNS, CDN, WAF, nơi chạy tầng web, và cron kích hoạt.

### Cách làm việc

- Thiết kế: làm hai hoặc ba prototype HTML tương tác (font thật, chuyển động thật, dữ liệu mẫu) để so sánh, chốt một hướng rồi mới dựng frontend thật. Không dùng Figma. Prototype không đi vào sản phẩm.
- Thứ tự: prototype thiết kế và nền móng backend chạy song song; repo frontend thật bắt đầu sau khi chốt thiết kế.
- Điểm duyệt: chỉ dừng ở các mốc lớn (xong nền móng, xong khối top repo); quyết định kiến trúc mới phát sinh thì hỏi ngay.
- Ngôn ngữ: code, comment, commit bằng tiếng Anh; tài liệu chính có cả bản tiếng Việt và tiếng Anh.

## Constraints

- Nền móng phải chỉn chu từ đầu: môi trường, CI, quy ước, kiểm thử có trước khi viết tính năng.
- AI agent viết code, chủ dự án review; backend phải đọc được và đúng chuẩn với một dev .NET.
- Không dùng công nghệ lỗi thời: mỗi thư viện phải tra tài liệu hiện hành (context7) trước khi chốt phiên bản.
- Key AI của người dùng là dữ liệu nhạy cảm: mã hoá, không ghi log, không trả lại qua API.
- Ưu tiên chi phí thấp; chưa có ngân sách hạ tầng cụ thể.
- Endpoint AI tuỳ chỉnh do người dùng nhập là đầu vào không tin cậy: server phải chặn gọi vào địa chỉ nội bộ (SSRF) và giới hạn thời gian, kích thước phản hồi.
- Gợi ý theo hành vi cần bản ghi đồng ý có phiên bản điều khoản, rút lại được, và xoá được dữ liệu hành vi khi rút.

## Non-goals

- Không dùng AI do nền tảng trả tiền cho nội dung public.
- Không bình luận, vote hay tính năng cộng đồng ở v1.
- Không microservices nhiều hơn hai dịch vụ.
- Không Kafka, không Keycloak.
- Không deploy production trong giai đoạn nền móng.

## Acceptance criteria cho giai đoạn nền móng

1. Một lệnh dựng được toàn bộ môi trường local: API, Ingestion Worker, Postgres, Redis, RabbitMQ, bộ Grafana, web.
2. Một lát cắt xuyên suốt chạy thật: một nguồn tin được thu thập qua RabbitMQ, lưu Postgres, phục vụ qua REST có link hypermedia, hiển thị trên web SSR.
3. Một trace OpenTelemetry đi xuyên web, API, broker, Worker và xem được trong Grafana.
4. CI chặn merge khi lint, build, unit, integration, architecture test hoặc contract test đỏ.
5. Tài liệu OpenAPI sinh từ code và client frontend sinh từ tài liệu đó, không viết tay.
6. Có trang mẫu design system: token màu, thang chữ đã thử với tiếng Việt và tiếng Anh, token motion, các thẻ bento mẫu ở dark và light.
7. Đăng nhập GitHub hoạt động từ đầu đến cuối qua OpenIddict.

## Trade-offs

**Backend .NET trong container thay vì TypeScript trên Workers.** Phụ thuộc nhất vào giả định giá trị portfolio và chất lượng review ở ngôn ngữ sở trường lớn hơn chi phí vận hành. Hỏng trước tiên ở chi phí: hai dịch vụ cùng Redis, RabbitMQ và bộ Grafana không nằm vừa hạn mức miễn phí của Azure Container Apps.

**Ba repo thay vì monorepo.** Phụ thuộc vào giả định contract API ổn định. Hỏng trước tiên khi một thay đổi cần sửa cả API và web: phải hai PR và phát hành file OpenAPI ở giữa. Giảm nhẹ bằng cách backend phát hành OpenAPI thành artifact có phiên bản.

**HATEOAS đầy đủ.** Phụ thuộc vào giả định có client tận dụng link. Hỏng trước tiên ở công sức: mọi endpoint phải sinh link, payload to hơn, OpenAPI mô tả hypermedia kém. Có lợi cho agent tự khám phá API.

**Nhiều công nghệ để làm portfolio.** Mỗi thứ đã được gán một việc thật: Redis cho cache, giới hạn tần suất và bảng xếp hạng; RabbitMQ cho đường ống thu thập; gRPC cho hai dịch vụ gọi nhau. Rủi ro là thời gian tới bản chạy được kéo dài.

## Unresolved questions

1. Production chạy ở đâu và ngân sách hằng tháng bao nhiêu. Stack hiện tại gần như chắc chắn vượt hạn mức miễn phí; phương án là một máy ảo chạy compose hoặc ghép các gói managed miễn phí.
2. Postgres managed của nhà cung cấp nào (Supabase hay Neon) và ở region nào so với VPS. Hyperdrive không còn cần vì .NET nối thẳng.
3. Native AOT không còn là yêu cầu vì backend dự kiến chạy liên tục trên VPS; chỉ xét lại nếu quay về container tự tắt.
4. Kho phiên cho BFF đặt ở đâu khi tầng web chạy trên Workers còn Redis nằm cạnh backend.
5. Giấy phép từng thư viện .NET phải được kiểm tra khi chọn; MediatR và MassTransit được cho là đã chuyển sang thương mại nên mặc định không dùng.
6. Điều khoản và hạn mức của Reddit, Product Hunt, và việc đọc trang github.com/trending (không có API chính thức, dễ gãy).
7. Font cụ thể cho từng vai trò và ngôn ngữ.
8. Nhà cung cấp email cụ thể (so sánh hạn mức miễn phí khi lập kế hoạch).
9. WebMCP còn là chuẩn sớm; mức hỗ trợ của trình duyệt cần kiểm tra lại khi làm.
10. Thứ tự các giai đoạn sau khối top repo: phạm vi v1 rất rộng, cần chia pha trong kế hoạch.
11. Tài liệu song ngữ dễ lệch nhau: cần quy ước bản nào là gốc và cách kiểm tra hai bản khớp.
12. Nghĩa vụ pháp lý về dữ liệu cá nhân (luật Việt Nam, GDPR nếu có người dùng châu Âu) chưa được rà soát; cần ý kiến chuyên môn trước khi mở public.
13. Hạn mức miễn phí và giới hạn hằng ngày của Workers AI cho embedding chưa kiểm tra; cần phương án khi vượt hạn mức.
14. Bảng điều khiển kéo thả với SSR: bố cục mặc định cho khách chưa đăng nhập và cách tránh nhảy bố cục khi tải.

## Nguồn đã tra

- Cloudflare docs: Hyperdrive nối được Postgres bên ngoài; D1 trần 10 GB mỗi database và xử lý truy vấn đơn luồng; TanStack Start được hỗ trợ chính thức qua Cloudflare Vite plugin; MCP server từ xa dùng Streamable HTTP.
- Context7: OpenAPI Specification có bản 3.2.0.
- Chưa tra: phiên bản và API hiện hành của các thư viện .NET (Aspire, OpenIddict, EF Core, thư viện messaging). Việc này thuộc bước lập kế hoạch.
