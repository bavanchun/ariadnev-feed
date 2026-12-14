---
source: docs/roadmap/evidence/web-shell-evidence.md
source_sha256: c6b84536dfa4df1cd850dedaad353e4a5af38f64051f507e2e040bf6fbfeee6a
---

# Bằng chứng khung web: frontend `v0.2.1` (`bavanchun/ariadnev-feed-frontend`)

- **Ngày ghi:** 2026-12-14 (Asia/Saigon)
- **Trạng thái giai đoạn:** Giai đoạn 1B và 3 **chưa đóng**. Chỉ đóng sau khi có [bản ghi đăng nhập thật của chủ dự án](#73-bản-ghi-đăng-nhập-của-chủ-dự-án) ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)) và việc đóng được duyệt. Tài liệu này chưa ghi phê duyệt đóng nào.

## Phát hành

- **PR phát hành:** [#99](https://github.com/bavanchun/ariadnev-feed-frontend/pull/99) (`release/0.2.1` vào `main`, merge commit `30c02951496c7c1d9c33a8f0b802af1076aafb3b`, merge ngày 2026-12-14 lúc 10:17).
- **Tag:** `v0.2.1` (đối tượng tag có chú thích `770e26857ac872e8a13f72eb124256836b61d82e`) trên `30c0295`.
- **CI khi push `main`:** [run 49204281407](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49204281407) trên `30c0295`, thành công.
- **PR merge ngược:** [#101](https://github.com/bavanchun/ariadnev-feed-frontend/pull/101) (`main` vào `develop`, merge commit `a490d6beef23626149c0e7d12343fbe9ababca62`).
- **Chủ dự án đồng ý merge vào `main`**, trích trong nội dung #99 (nói lúc 10:20 ngày 2026-12-14 giờ Asia/Saigon, theo ghi chép ở đó): "Đồng ý merge frontend release/0.2.1 vào main, gắn tag v0.2.1, merge main về develop; #73 (đăng nhập GitHub thật) vẫn để sau."

## Việc đã merge kể từ `v0.2.0`

| Mảng | Pull request |
|---|---|
| Các bài kiểm khi đã đăng nhập | frontend [#85](https://github.com/bavanchun/ariadnev-feed-frontend/pull/85), [#86](https://github.com/bavanchun/ariadnev-feed-frontend/pull/86), [#89](https://github.com/bavanchun/ariadnev-feed-frontend/pull/89), [#91](https://github.com/bavanchun/ariadnev-feed-frontend/pull/91), [#92](https://github.com/bavanchun/ariadnev-feed-frontend/pull/92); backend [#68](https://github.com/bavanchun/ariadnev-feed-backend/pull/68), [#71](https://github.com/bavanchun/ariadnev-feed-backend/pull/71) |
| Lỗi sản phẩm | [#80](https://github.com/bavanchun/ariadnev-feed-frontend/pull/80), [#87](https://github.com/bavanchun/ariadnev-feed-frontend/pull/87), [#88](https://github.com/bavanchun/ariadnev-feed-frontend/pull/88), [#90](https://github.com/bavanchun/ariadnev-feed-frontend/pull/90) |
| Độ tin cậy CI và pull request còn mở | frontend [#49](https://github.com/bavanchun/ariadnev-feed-frontend/pull/49), [#75](https://github.com/bavanchun/ariadnev-feed-frontend/pull/75), [#78](https://github.com/bavanchun/ariadnev-feed-frontend/pull/78), [#79](https://github.com/bavanchun/ariadnev-feed-frontend/pull/79); backend [#70](https://github.com/bavanchun/ariadnev-feed-backend/pull/70) |
| Lượt tải đầu của trang đích | [#84](https://github.com/bavanchun/ariadnev-feed-frontend/pull/84) |
| Trước khi phát hành | [#93](https://github.com/bavanchun/ariadnev-feed-frontend/pull/93) (chờ hydration; đóng [#81](https://github.com/bavanchun/ariadnev-feed-frontend/issues/81)), [#97](https://github.com/bavanchun/ariadnev-feed-frontend/pull/97) (project đã đăng nhập và journey còn nguyên trong tiến trình worker của Playwright), [#98](https://github.com/bavanchun/ariadnev-feed-frontend/pull/98) (tuỳ chọn backend cho các lượt E2E) |

## CI trên `develop`

- **Commit nền của bản phát hành `9db4624783c3f6beb5ff06524d7802fad805472c`:** [run 49181452636](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49181452636), mọi job đạt. Các shard E2E 1 đến 5 đạt 198, 196, 200, 189 và 173 bài (tổng 956).
- **Pull request merge ngược:** [run 49204954583](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49204954583). Lần chạy 1 hỏng một phép so sánh hình ảnh ở `e2e (1)` (`account-api-keys`, giao diện tối, điện thoại: lệch 1,214% so với giới hạn 0,50%). Chạy lại job hỏng thì đạt. Chưa rõ nguyên nhân; theo dõi ở [#102](https://github.com/bavanchun/ariadnev-feed-frontend/issues/102).
- **Push merge ngược `a490d6b`:** [run 49206040228](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49206040228), thành công (lần chạy 1, mọi job). Các shard E2E 1 đến 5 đạt 198, 196, 200, 189 và 173 bài (tổng 956).

CI không có backend nên không chạy project đã đăng nhập hay journey từ web tới API.

## Các lượt chạy local với backend

Cả hai dùng backend ở `77c27f34b391b51252f24f86e42e8eb278e455a3` với đăng nhập phát triển giả lập, ngày 2026-12-14.

- **Project đã đăng nhập** (lệnh trong README không có `E2E_SIGNED_IN`, sau bản sửa ở #97, commit nhánh frontend `41f2c3841eb1324e6ec3e4242a1795774aa0ee2b`): 110 bài, 78 đạt, 32 hỏng, cả 32 đều ở `admin.visual.spec.ts` ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)). Lượt chạy trước đó trên `develop` `28d732773e7bd4d24b619e8dade55e83d0c2e848` với `E2E_SIGNED_IN=1` cho cùng số liệu. Theo ghi nhận ở #99, commit nền của bản phát hành chỉ khác `28d7327` ở `playwright.config.ts` và hai file README.
- **Journey từ web tới API** (`tests/e2e/journey` và `tests/e2e/auth-flow`, backend chạy với `--seed-feed`, có đặt `OIDC_ISSUER`): 7 đạt. Journey chỉ chạy local.

## Các ngoại lệ đang áp dụng

- 32 khung admin còn hỏng cho tới khi có API admin ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)).
- Các khung tài khoản chạy thật được kiểm theo hình học, không theo điểm ảnh ([#86](https://github.com/bavanchun/ariadnev-feed-frontend/pull/86)).
- Lượt tải đầu của `/` là 294,2 kB gzip so với giới hạn 200 kB. Chủ dự án chấp nhận ngày 2026-12-13 cho việc đóng giai đoạn; giới hạn giữ nguyên và [#72](https://github.com/bavanchun/ariadnev-feed-frontend/issues/72) vẫn mở.
- Bài E2E cho [#63](https://github.com/bavanchun/ariadnev-feed-frontend/issues/63) được hoãn tới khi có nguồn bản tin hoặc repo; phần xử lý 404 đã có unit test.
- Không chạy lại Lighthouse. Số byte gzip đo trước và sau trong #84 cùng [run 49104272854](https://github.com/bavanchun/ariadnev-feed-frontend/actions/runs/49104272854) trên runner hosted được dùng thay.

## Issue khác còn mở

- [#82](https://github.com/bavanchun/ariadnev-feed-frontend/issues/82): service worker nên precache những chunk build nào.
- [#94](https://github.com/bavanchun/ariadnev-feed-frontend/issues/94): bài kiểm chuyển động overlay và toast phụ thuộc thời gian thực.
- [#100](https://github.com/bavanchun/ariadnev-feed-frontend/issues/100): nền của một mục menu trong kit bị so sánh trước khi ổn định.
- [#102](https://github.com/bavanchun/ariadnev-feed-frontend/issues/102): lần lệch hình ảnh nêu trên.

## #73 Bản ghi đăng nhập của chủ dự án

**Đang chờ.** Chủ dự án chưa chạy lần đăng nhập GitHub thật qua ứng dụng web. Mục này sẽ giữ bản ghi mười dòng (chỉ tên, trạng thái và có/không; không bao giờ ghi token, giá trị cookie hay mã).
