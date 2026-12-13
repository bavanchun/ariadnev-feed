---
source: docs/adr/0002-use-four-repositories.md
source_sha256: 7e007aba5d9835cecb38325c36c26f44acd62113ce636706fd12306196a191e4
---

# 0002 Dùng bốn repo

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

Được [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) sửa đổi ngày 2026-12-13: bốn repo là repo công khai.

## Bối cảnh

Dự án cần một nơi quản lý quy định dùng chung và lịch sử phát hành riêng cho backend, web và hạ tầng.

## Quyết định

Duy trì bốn repo private. Workspace sở hữu tài liệu, policy và điều phối dùng chung. Ba repo con được checkout độc lập tại `backend/`, `frontend/` và `infra/`. Tệp `.gitignore` của workspace bỏ qua ba đường dẫn đó.

## Hệ quả

Mỗi repo con có thể build và phát hành riêng. Thay đổi xuyên qua ranh giới API cần phối hợp các pull request và có hợp đồng OpenAPI theo phiên bản. Xem [tổng quan kiến trúc](../architecture/overview.md#thay-đổi-hợp-đồng-api).

## Phương án đã loại

- Monorepo. Có thể áp dụng thay đổi xuyên stack cùng lúc, nhưng lịch sử phát hành và CI của ba phần sẽ gắn với nhau.
- Git submodule. Mỗi đợt phát hành độc lập còn phải cập nhật commit tham chiếu ở workspace.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Quy tắc bỏ qua tệp của workspace](../../../.gitignore)
