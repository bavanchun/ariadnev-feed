---
source: docs/adr/0027-issue-tokens-to-the-bff-through-openiddict.md
source_sha256: 3d18990d47e43253ae5ccc68e84cdee80fa0a7be5f3235178be3f8a5ffecbf62
---

# 0027 Cấp token cho BFF qua OpenIddict

## Trạng thái

Đã chấp thuận ngày 2026-11-23 (trưởng dự án duyệt theo quyền uỷ thác của chủ dự án).
Đã sửa đổi ngày 2026-11-24 ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)): vòng khoá Data Protection được mã hoá bằng chứng chỉ lưu trong vault, và cơ chế xoay chứng chỉ (bản hiện tại và bản trước đó, chứng chỉ Data Protection trước đó chỉ dùng giải mã, cảnh báo hết hạn trước 60 ngày và diễn tập xoay vòng) khép lại yêu cầu "xoay chứng chỉ trước lưu lượng production" của mục 6; bảo vệ khoá bằng KMS vẫn còn mở. Cloudflare đứng trước API với luật bỏ qua cache, và các phản hồi `401` bearer gửi `Cache-Control: no-store`.

## Bối cảnh

ADR 0011 chọn ASP.NET Core Identity và OpenIddict ngay trong host .NET API làm ranh giới định danh và phân quyền dùng chung, còn ADR 0014 đặt Backend-for-Frontend (BFF) của ứng dụng web trên Cloudflare Workers để token luôn ở phía máy chủ và không bao giờ đi vào JavaScript trình duyệt (FE-02, FE-03). Giai đoạn 1A triển khai đăng nhập GitHub và cấp token cho client BFF bên thứ nhất, đồng thời tuân thủ đánh phiên bản đường dẫn dưới `/v1` (API-01), thuộc tính cookie chặt chẽ (SEC-04), thu thập dữ liệu cá nhân tối thiểu, và cho phép kiểm thử E2E tự động tại máy local mà không cần người đăng nhập GitHub thật.

## Quyết định

### 1. Issuer và các endpoint OpenID Connect dưới `/v1/`

- Chạy máy chủ OpenIddict 7.9.0 và OpenIddict client ngay trong `AriadnevFeed.Api`, với issuer `{api-origin}/v1/` (ở máy local là `http://localhost:18081/v1/`). Ngoài môi trường `Development`, `Identity:Issuer` là bắt buộc và phải là URI `https` tuyệt đối có đường dẫn kết thúc gọn bằng `/v1/` không kèm query hay fragment.
- Phục vụ mọi endpoint OIDC dưới `/v1/`: discovery tại `GET /v1/.well-known/openid-configuration`, JWKS tại `GET /v1/.well-known/jwks`, authorization tại `GET /v1/connect/authorize` (passthrough, điều hướng trình duyệt cấp cao nhất), token tại `POST /v1/connect/token` (`authorization_code` và `refresh_token`), UserInfo tại `GET /v1/connect/userinfo`, thu hồi tại `POST /v1/connect/revoke`, kết thúc phiên tại `GET /v1/connect/endsession` (passthrough), và callback từ GitHub tại `GET /v1/connect/github/callback`.
- Giữ các endpoint giao thức OIDC này ngoài hợp đồng REST OpenAPI 3.1 tự sinh (`api/openapi/v1.json`); chúng được mô tả bởi tài liệu OpenID Connect discovery.

### 2. Nhà cung cấp GitHub phía trên và liên kết tài khoản

- Dùng web provider client của OpenIddict (`AddGitHub`) với **không yêu cầu OAuth scope nào**. Backend chỉ đọc các trường hồ sơ công khai của GitHub (`id`, `login`, `name`, `avatar_url`) và không thu thập địa chỉ email ở Giai đoạn 1A.
- Liên kết đăng nhập ngoài bằng mã số bất biến `id` của GitHub (`IdentityUserLogin` ánh xạ sang `ApplicationUser` với `Id` kiểu UUID v7 sinh ở ứng dụng). Lưu `DisplayName`, `GitHubLogin` và `AvatarUrl` (chỉ khi đặt tại `https://avatars.githubusercontent.com`). Các cuộc đua đăng nhập lần đầu đồng thời cho cùng tài khoản GitHub được hoà giải trong `UserAccounts` bằng savepoint PostgreSQL, phục hồi khi trùng khoá (`23505`) và `DuplicateUserName`, cùng khoá mức dòng (`SELECT ... FOR UPDATE`) trước khi cập nhật hồ sơ để các callback song song không bao giờ lỗi `500`.
- Kiểm tra nghiêm ngặt URL quay về trên `/v1/connect/github/callback` để chỉ chấp nhận đường dẫn tương đối `/v1/connect/authorize?...`; URL quay về không an toàn trả `400` Problem Details và không có header `Location`.

### 3. Client BFF bảo mật bên thứ nhất, scope và token

- Khởi tạo và quản lý client bảo mật bên thứ nhất `ariadnev-feed-web` (`OpenIddictClientSeeder`) với `client_secret_basic`, bắt buộc PKCE `S256` (gỡ hẳn `plain`), `response_type=code`, `response_mode=query` và đồng ý ngầm định.
- Cấu hình redirect URI qua `Identity:Clients:Web:RedirectUris` (local `http://localhost:3000/auth/callback`, production `https://feed.ariadnev.com/auth/callback`) và post-logout redirect URI (`http://localhost:3000/`, `https://feed.ariadnev.com/`). `OpenIddictClientSeeder` chặn khởi động nếu bất kỳ redirect URI hoặc post-logout redirect URI nào bị trống, sai định dạng, là đường dẫn tương đối hoặc không phải HTTP/HTTPS.
- Đăng ký các scope `openid`, `profile`, `offline_access` và `api` (audience `ariadnev-feed-api`). Các claim trong ID token và UserInfo trả `sub` (UUID v7 người dùng), `name`, `preferred_username` (GitHub login) và `picture` tuỳ chọn (URL ảnh đại diện), không bao giờ có `email`.
- Định dạng và thời hạn token:
  - Authorization code: 2 phút.
  - Access token: 15 phút, mã hoá JWE (mờ với BFF), được `OpenIddictValidationAspNetCore` xác thực cục bộ cho các endpoint REST (`GET /v1/me` đòi scope `api` và audience `ariadnev-feed-api`).
  - ID token: 15 phút, ký RS256.
  - Refresh token: 14 ngày, xoay vòng mỗi lần sử dụng (refresh token xoay vòng với khoảng dung sai tái sử dụng mặc định của OpenIddict; tái sử dụng ngoài khoảng dung sai sẽ thu hồi cả chuỗi token, nên BFF phải tuần tự hoá các lần refresh theo từng phiên).
- Dọn định kỳ các authorization và token hết hạn qua `TokenPruningService`.

### 4. Cookie đăng nhập của backend và quy tắc kết thúc phiên

- Cấp cookie đăng nhập ngắn hạn chỉ trên origin của API (scheme `AriadnevFeed.SignIn`): tên `__Host-ariadnev-signin`, `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`, cookie phiên với thời hạn tuyệt đối 30 phút (`SlidingExpiration = false`). BFF không bao giờ xem hay chuyển tiếp cookie này, và các endpoint REST (`GET /v1/me`) từ chối yêu cầu chỉ có cookie với mã `401`.
- Vì tiền tố `__Host-` đòi hỏi `Secure`, đăng nhập local chạy trên Chromium hoặc Firefox (hai trình duyệt chấp nhận cookie `Secure` trên `http://localhost`); Safari thì không.
- `GET /v1/connect/endsession` đòi cả `id_token_hint` hợp lệ lẫn `post_logout_redirect_uri` đã đăng ký. ID token đã hết hạn vẫn được chấp nhận làm gợi ý vì phiên BFF sống lâu hơn hạn 15 phút của ID token. `EndSessionEndpoint` chỉ đăng xuất `__Host-ariadnev-signin` khi `sub` trong cookie đăng nhập đã xác thực trùng với `sub` của `id_token_hint` hợp lệ; nếu không khớp thì giữ nguyên cookie và vẫn chuyển hướng bình thường. Yêu cầu thiếu, giả mạo hoặc chưa đăng ký trả `400` Problem Details mà không xoá `__Host-ariadnev-signin`.
- `prompt=none` trên `GET /v1/connect/authorize` khi chưa có cookie đăng nhập đang hoạt động hiện bắt đầu chuyển sang thử thách GitHub thay vì trả về `login_required`. BFF bên thứ nhất không dùng xác thực im lặng (`prompt=none`); nếu một client sau này cần đến nó, `AuthorizationEndpoints` sẽ cần kiểm tra tường minh `prompt=none`.

### 5. Trình thay thế đăng nhập phát triển và bộ bảo vệ khởi động môi trường

- Cung cấp project phát triển/kiểm thử độc lập (`tests/Support/GitHubStandIn`), đặt ngoài mọi host triển khai và các tầng nghiệp vụ, chỉ khởi chạy local khi gọi `aspire run` kèm cờ `-- --github-stand-in`. Nó đi qua đúng các endpoint `/v1/connect/*`, client BFF, kiểm tra PKCE và cấp token với một thành viên phát triển cố định để kiểm thử tự động và luồng frontend local không bị chặn bởi đăng nhập GitHub của con người.
- Để tương thích với `ak secrets run` ở máy local (vốn yêu cầu tên biến môi trường chuẩn POSIX), `AriadnevFeed.AppHost` áp dụng `SecretParameterAliases` để `Parameters__web_client_secret` / `ARIADNEV_WEB_CLIENT_SECRET`, `Parameters__github_client_id` / `GITHUB_OAUTH_CLIENT_ID` và `Parameters__github_client_secret` / `GITHUB_OAUTH_CLIENT_SECRET` tự động dự phòng mỗi khi cấu hình `Parameters:*` hoặc user secret tương ứng chưa được đặt.
- `IdentityStartupGuard` chặn khởi động ngay lập tức ngoài môi trường `Development` nếu có bất kỳ ghi đè `Identity:GitHub:{AuthorizationEndpoint,TokenEndpoint,UserInformationEndpoint}`, `Identity:UseEphemeralKeys`, hoặc `Identity:AuthorizationCodeLifetime` / `Identity:RefreshTokenReuseLeeway` khác mặc định, nếu thiếu `Identity:Issuer` hoặc nó không phải URI tuyệt đối `https://.../v1/`, hay thiếu `Identity:SigningCertificate:Path`, `Identity:EncryptionCertificate:Path` hoặc `Identity:Clients:Web:ClientSecret`.

### 6. Khoá, chứng chỉ và rủi ro tồn dư được chấp nhận

- Lưu bền vững khoá ASP.NET Core Data Protection vào `identity.data_protection_keys` qua `IdentityDbContext` (`IDataProtectionKeyContext`) để nhiều phiên bản API dùng chung khoá bảo vệ cookie và state.
- Ở `Development`, OpenIddict dùng chứng chỉ phát triển (hoặc khoá tạm thời khi bật `Identity:UseEphemeralKeys` cho test tích hợp). Ngoài `Development`, chứng chỉ ký và mã hoá X.509 được nạp từ tệp PKCS#12 cấu hình dưới `Identity:SigningCertificate` và `Identity:EncryptionCertificate`.
- **Rủi ro tồn dư được chấp nhận (DOC-03) — vòng khoá khi lưu nghỉ**: Các dòng khoá Data Protection trong `identity.data_protection_keys` và tệp chứng chỉ cấu hình chưa được mã hoá khi lưu nghỉ bằng khoá chủ KMS hay Vault ở Giai đoạn 1A. Kiểm soát truy cập database và quyền tệp máy chủ giảm thiểu lộ lọt cho tới khi Giai đoạn 9 (Sẵn sàng production) đưa vào bảo vệ khoá bằng KMS/Vault và xoay chứng chỉ trước khi mở công khai.
- **Rủi ro tồn dư được chấp nhận (DOC-03) — khoảng thời gian access token sau đăng xuất và header lưu đệm trên `401` bearer**: Access token được xác thực cục bộ không qua tra cứu bản ghi token trên từng yêu cầu, nên một access token đã cấp vẫn có thể được chấp nhận tối đa hết thời hạn 15 phút sau khi đăng xuất. Khoảng cửa sổ này được chấp nhận cho Giai đoạn 1 vì access token không bao giờ rời khỏi BFF phía máy chủ (FE-03), BFF thu hồi refresh token và huỷ đối tượng phiên khi đăng xuất kể cả khi lệnh thu hồi thất bại, và người dùng bị xoá đã nhận `401` từ `/v1/me`. Cần xem xét lại trước Giai đoạn 5 (khi đổi vai trò hoặc khoá tài khoản phải có hiệu lực dưới 15 phút) hoặc Giai đoạn 7 (nếu cấp token cho bất kỳ client nào ngoài BFF bên thứ nhất). Tương tự, phản hồi `401` từ lớp xác thực bearer không gửi `Cache-Control: private, no-store` và `Vary: Authorization`, được chấp nhận cho Giai đoạn 1 vì `401` mặc định không được lưu đệm và chưa có CDN đứng trước API; sẽ xem xét lại khi có lớp đệm phía trước API (Giai đoạn 9).

## Hệ quả

- `GET /v1/me` và các endpoint có xác thực về sau dùng chung một chính sách kiểm tra bearer token (`ApiScope`) mà không dính tới cookie trình duyệt.
- BFF (Giai đoạn 3, ADR 0014, ADR 0023) tích hợp theo tài liệu OIDC discovery chuẩn tại `/v1/.well-known/openid-configuration` và tuần tự hoá yêu cầu refresh theo phiên để phù hợp cơ chế xoay refresh token.
- Kiểm thử phát triển local và test tích hợp CI (`GitHubSignInFlowTests`, `OAuthSecurityTests`, `OpenIddictDiscoveryTests`, `CurrentUserTests`) xác minh trọn luồng OAuth/OIDC, thuộc tính cookie, quy tắc kết thúc phiên và bộ bảo vệ ngoài `Development` mà không cần gọi mạng ngoài.
- Giai đoạn 9 phải đóng rủi ro tồn dư về mã hoá vòng khoá khi lưu nghỉ trước khi mở lưu lượng production.

## Phương án bị từ chối

- **Dịch vụ định danh tách riêng (ví dụ Keycloak)**: Đã từ chối ở ADR 0011; thêm một dịch vụ có trạng thái phải triển khai, vá lỗi và bảo mật khi chính API .NET có thể chạy OpenIddict trong schema `identity` của nó.
- **Token OAuth/OIDC giữ ở trình duyệt (client công khai SPA)**: Đã từ chối ở ADR 0014; phơi bày bearer và refresh token trước XSS và vi phạm FE-02, FE-03.
- **Đặt endpoint OIDC ngoài `/v1` (`/.well-known/*`, `/connect/*`)**: Vi phạm đánh phiên bản đường dẫn API-01. OpenIddict 7.9.0 hỗ trợ `/v1/` làm đường dẫn issuer và phục vụ gọn gàng discovery, JWKS và các route connect ngay dưới `/v1/`.

## Nguồn

- [ADR 0011 Dùng ASP.NET Core Identity và OpenIddict](0011-use-identity-and-openiddict.md)
- [ADR 0014 Dùng TanStack Start trên Cloudflare Workers với BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0023 Lưu phiên BFF trong Durable Objects](0023-store-bff-sessions-in-durable-objects.md)
- [Luật hợp đồng API](../rules/api-contract.md)
- [Luật bảo mật](../rules/security.md)
- [Kế hoạch lát cắt backend đầu tiên](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md)
