---
source: docs/rules/testing.md
source_sha256: 713f18c1315c26fd7c0a44534656da2b406279ee270963ef00123eefd253e06f
---
# Luật kiểm thử

Nhóm TEST. Áp dụng cho `backend` và `frontend`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| TEST-01 | Chạy sáu lớp test, mỗi lớp ở nơi bảng bên dưới ghi. | Mỗi lớp bắt một loại lỗi khác nhau với chi phí khác nhau. | Các job CI nêu trong bảng; cổng tuân thủ. |
| TEST-02 | Không bao giờ làm yếu test để cho nó qua: không xoá assertion, không nới dung sai, không bỏ qua hay đánh dấu bỏ một ca. Hãy sửa code hoặc ghi một ADR (CORE-13). | Test bị làm yếu che mất lỗi mà nó được viết ra để bắt. | Review; CI chạy toàn bộ bộ test. |
| TEST-03 | Test tích hợp dùng dịch vụ thật (Postgres, Valkey, RabbitMQ) trong container qua Testcontainers. Không mock database hay broker. | Mock thì qua trong khi dịch vụ thật hỏng. | Các project test tích hợp; review. |
| TEST-04 | Chạy kịch bản tải k6 ở mỗi cổng phát hành kể từ `v0.1.0`. | Suy giảm hiệu năng được phát hiện trước khi người dùng phát hiện. | Danh mục kiểm phát hành; ngưỡng của `load/smoke.js` làm lần chạy đỏ. |

| Lớp | Chạy ở đâu | Khi nào |
|---|---|---|
| Đơn vị | `backend`, `Domain.Tests` và `Application.Tests` | mọi pull request |
| Tích hợp (Testcontainers) | `backend`, `Api.IntegrationTests` và `Ingestion.IntegrationTests` | mọi pull request |
| Kiến trúc | `backend`, `ArchitectureTests` | mọi pull request |
| Hợp đồng | `backend`, `Api.ContractTests`; `frontend`, job `contract` | mọi pull request |
| Đầu cuối (Playwright) | `frontend`, job `e2e` | mọi pull request |
| Tải (k6) | `backend`, `load/` | mỗi cổng phát hành từ `v0.1.0` |

TEST-02 chỉ có review vì "yếu hơn" là phán đoán về ý nghĩa, không phải về số dòng khác biệt. Check `required` ít nhất bảo đảm toàn bộ bộ test được chạy ở mọi thay đổi.
