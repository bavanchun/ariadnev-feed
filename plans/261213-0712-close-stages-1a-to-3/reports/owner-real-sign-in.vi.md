# Đăng nhập GitHub thật của chủ dự án (frontend #73)

Bản dịch của `owner-real-sign-in.md`; nếu hai bản khác nhau, bản tiếng Báº¡n là bản gốc.

Đã đối chiếu với `develop` của frontend tại `1f5ec9e` và của backend tại `77c27f3` (13/12/2026). Đây là bài kiểm tra đăng nhập duy nhất dùng GitHub OAuth App thật, nên chỉ báº¡n chạy, trên chiếc MacBook đang giữ các giá trị của OAuth App. Dành khoảng 20 phút; riêng lần khởi động backend đầu tiên có thể mất tới 15 phút.

Không bao giờ gửi, dán hay chụp màn hình token, client secret, mã ủy quyền (authorization code), giá trị cookie, URL có `code=` hoặc `state=`, hay log của script khởi động. Bản ghi ở cuối chỉ hỏi tên, mã trạng thái và có/không.

## Trước khi bắt đầu

- **Công cụ:** Docker Desktop đang chạy; .NET SDK đúng phiên bản trong `global.json` của backend; Aspire CLI 17.0.0 (README backend, mục "Set up"); Node.js 24.22.3; pnpm 12.21.0 (pnpm tự chuyển sang phiên bản này); Python 3; git. macOS đã có sẵn `lsof` và `curl`.
- **Mã nguồn:** thư mục workspace chứa `backend/` và `frontend/`, cả hai ở nhánh `develop` và đã kéo bản mới nhất (`git pull --ff-only`). Ở trạng thái khác, script khởi động sẽ từ chối chạy.
- **Cổng:** không tiến trình nào khác đang giữ cổng 3000 hoặc 18081. Ở máy cục bộ, backend chỉ chấp nhận địa chỉ quay về `http://localhost:3000/auth/callback`.
- **Trình duyệt:** Chrome (hoặc Chromium) hoặc Firefox. Safari từ chối cookie `Secure` trên `http://localhost`.
- **GitHub OAuth App:** app phát triển cục bộ của báº¡n, không bao giờ dùng app production. "Authorization callback URL" của nó phải đúng là `http://localhost:18081/v1/connect/github/callback`.

### Bí mật: cần gì và đặt ở đâu

| Tên | Là gì | Cách đưa vào |
|---|---|---|
| `GITHUB_OAUTH_CLIENT_ID` | Client ID của GitHub OAuth App cục bộ | Script khởi động hỏi, chữ gõ vào không hiện ra. Dán từ vault hoặc trình quản lý mật khẩu |
| `GITHUB_OAUTH_CLIENT_SECRET` | Client secret của GitHub OAuth App cục bộ | Như trên: lời nhắc ẩn |
| `ARIADNEV_WEB_CLIENT_SECRET` | Bí mật dùng chung giữa web app và backend cục bộ | Không cần làm gì: mỗi lần chạy script tự tạo một giá trị ngẫu nhiên mới. Nếu báº¡n export giá trị riêng (mục vault `ARIADNEV_WEB_CLIENT_SECRET`), nó chỉ được chứa chữ cái, chữ số và `. _ ~ -` |

Nếu muốn, báº¡n có thể export trước bước 1 ngay trong shell của mình, không hiện giá trị, mỗi tên một dòng:

```bash
IFS= read -r -s GITHUB_OAUTH_CLIENT_ID && export GITHUB_OAUTH_CLIENT_ID
IFS= read -r -s GITHUB_OAUTH_CLIENT_SECRET && export GITHUB_OAUTH_CLIENT_SECRET
```

Script chỉ đưa hai giá trị GitHub cho tiến trình backend. Bí mật dùng chung của web app được ghi vào `frontend/.dev.vars` (quyền 600), vì web app chỉ đọc cấu hình từ tệp đó; biến export trong shell không tới được nó. Script dừng sẽ xoá tệp này. Không bao giờ gõ giá trị nào vào ô nhập tham số của Aspire dashboard: nó lưu những gì báº¡n gõ xuống đĩa.

## Các bước

1. Từ thư mục gốc của workspace, chạy `bash plans/261213-0712-close-stages-1a-to-3/reports/owner-real-sign-in-start.sh`. Nếu các script được gửi riêng cho báº¡n, chạy chúng ở thư mục nào cũng được và thêm `--backend <đường dẫn tới backend> --frontend <đường dẫn tới frontend>`. Chờ dòng `Ready.` rồi chép ba dòng ngay dưới (`started`, `backend`, `frontend`) cho dòng 1 của bản ghi. Nếu script dừng vì lỗi, nó đã tự dừng mọi thứ nó khởi động; hãy gửi dòng báo lỗi, không gửi log.
2. Mở một cửa sổ ẩn danh mới trong Chrome hoặc Firefox. Mở công cụ nhà phát triển, vào thẻ Network và bật "Preserve log" (Firefox: "Persist Logs").
3. Vào `http://localhost:3000/sign-in` và chọn "Tiếp tục với GitHub" ("Continue with GitHub"). Nếu trang báo đăng nhập bằng GitHub chưa được kết nối, dừng ở đây và ghi điều đó vào dòng 2.
4. Trang của chính GitHub tại `github.com` mở ra. Đăng nhập nếu được hỏi và chấp thuận app.
5. Báº¡n phải được đưa thẳng vào `/home` ở trạng thái đã đăng nhập, không hiện trang nào ở giữa.
6. Trong công cụ nhà phát triển, mở Application (Firefox: Storage), rồi Cookies của `http://localhost:3000`, và tìm `__Host-av-session`. Kiểm tra: `HttpOnly` và `Secure` được đánh dấu, `SameSite` là `Lax`, `Path` là `/`, `Domain` là `localhost` không có dấu chấm ở đầu (cookie chỉ thuộc máy chủ này). Không chép và không chụp giá trị. Nhân tiện, xem các cookie khác, Local Storage, Session Storage và IndexedDB xem có thứ gì giống token không: một chuỗi dài bắt đầu bằng `eyJ`, hoặc một chuỗi ngẫu nhiên dài. Chỉ trả lời có hoặc không, không bao giờ chép nó.
7. Mở `http://localhost:3000/account`. Hồ sơ phải hiện tên GitHub của báº¡n.
8. Mở `http://localhost:3000/admin`. Báº¡n phải thấy màn hình 403 dành cho thành viên: có nút "Về trang chủ" ("Go home") và không mời đăng nhập bằng tài khoản quản trị. Trong thẻ Network, tài liệu `admin` phải có mã trạng thái 403.
9. Trong thẻ Network, chọn bộ lọc Fetch/XHR và gõ `18081` vào ô lọc. Không được có dòng nào. Các lần chuyển trang khi đăng nhập và đăng xuất đi qua `localhost:18081` và `github.com` là bình thường; chúng nằm ở mục "Doc" hoặc "All", không nằm ở Fetch/XHR.
10. Đăng xuất từ menu ảnh đại diện ("Đăng xuất" / "Sign out"). Tải lại `http://localhost:3000/account`. Báº¡n phải trở lại là khách (bị chuyển tới trang đăng nhập), và `__Host-av-session` phải biến mất khỏi danh sách cookie.
11. Đóng cửa sổ ẩn danh. Chạy `bash plans/261213-0712-close-stages-1a-to-3/reports/owner-real-sign-in-stop.sh`. Nó phải kết thúc bằng `port 3000: free` và `port 18081: free`. Script này chỉ dừng những gì script khởi động đã chạy, xoá `.dev.vars`, và xoá mọi giá trị tham số cùng dữ liệu dashboard mà Aspire lưu cho backend này trong `~/.aspire` (kể cả giá trị bạn từng lưu ở lần chạy trước; client ID và secret của GitHub thì bạn vẫn giữ trong vault).

## Bản ghi gửi lại

Mười dòng. Chỉ có/không, cùng tên và mã trạng thái. Nếu dòng nào là "không", thêm vài chữ của riêng báº¡n: tên màn hình, nội dung thanh báo lỗi, hoặc mã trạng thái.

1. Ngày giờ, tên và phiên bản trình duyệt, và hai commit `backend`, `frontend` từ bước 1.
2. Trang của chính GitHub tại `github.com` đã mở và báº¡n chấp thuận ở đó: có/không
3. Vào thẳng `/home` ở trạng thái đã đăng nhập, không có trang nào ở giữa: có/không
4. `/account` hiện tên GitHub của báº¡n: có/không
5. `/admin` hiện màn hình 403 cho thành viên ("Về trang chủ", không mời đăng nhập quản trị) và tài liệu có mã 403: có/không
6. `__Host-av-session` sau khi đăng nhập có `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, chỉ thuộc máy chủ (`localhost`, không có dấu chấm đầu): có/không
7. Sau khi đăng xuất, báº¡n là khách trên `/account` và `__Host-av-session` đã biến mất: có/không
8. Không có giá trị nào giống token trong cookie khác, Local Storage, Session Storage hay IndexedDB: có/không
9. Không có yêu cầu Fetch/XHR nào tới `localhost:18081` khi ở `/home`, `/account` và `/admin`: có/không
10. Script dừng đã in `port 3000: free` và `port 18081: free`: có/không

## Những gì đã đổi so với tờ hướng dẫn ngày 26/11/2026

- Web app giờ chỉ đọc `API_BASE_URL`, `PUBLIC_ORIGIN`, `OIDC_ISSUER`, `OIDC_CLIENT_ID` và `OIDC_CLIENT_SECRET` từ `frontend/.dev.vars`. Script khởi động ghi tệp này, script dừng xoá nó.
- Script khởi động build web app rồi phục vụ bản build trên cổng 3000 (`vite preview`, giống cách các bài test chạy), thay cho `pnpm dev`.
- Bí mật của web client không còn phải lấy từ vault: mỗi lần chạy script tự tạo một giá trị, và backend nhận giá trị đó ở mỗi lần khởi động.
- `GET /v1/me` giờ trả về `roles`, và web app chỉ mở trang quản trị cho vai trò `admin`. Ở máy cục bộ, tài khoản GitHub thật không có vai trò nào, nên `/admin` vẫn phải hiện 403.
- Dòng 9 giờ nói rõ cách phân biệt yêu cầu của trang (Fetch/XHR) với các lần chuyển hướng khi đăng nhập và đăng xuất, vốn có đi qua `localhost:18081`.
