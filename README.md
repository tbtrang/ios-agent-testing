# iOS Agent Testing

Skill cho **Claude Code** giúp AI agent tự setup, kết nối và kiểm thử **bất kỳ app iOS nào**, trên **iOS Simulator** hoặc **iPhone thật** (qua WebDriverAgent). Đổi app chỉ cần đổi tên.

```
/ios-app-tester elfie            # chạy tất cả test case
/ios-app-tester elfie TC-002     # chỉ chạy 1 test case
/ios-app-tester my-bank setup    # chỉ setup và kết nối app mới
```

## Cài đặt

```bash
git clone https://github.com/tbtrang/ios-agent-testing.git ios-agent-testing
bash ios-agent-testing/ios-app-tester/install.sh
```

Mở phiên Claude Code mới và gõ `/ios-app-tester`.

Đã clone từ trước? Chạy `git pull` trong thư mục `ios-agent-testing` để lấy bản mới.

Cập nhật sau khi `git pull`:

```bash
bash ios-agent-testing/ios-app-tester/install.sh --update
```

## Kiểm thử web: web-app-tester

`web-app-tester` kiểm thử **bất kỳ trang web nào** trên **Google Chrome** (qua Playwright MCP). Chỉ cần đưa 1 URL: skill tự kiểm tra môi trường, tạo cấu hình trang và chạy 4 smoke test có sẵn (mở trang, lỗi console/mạng, điều hướng, hiển thị mobile), rồi viết `report.md` và `bugs.md` cùng định dạng với `ios-app-tester`. Cần có Node.js và Google Chrome.

```bash
bash ios-agent-testing/web-app-tester/install.sh
```

```
/web-app-tester https://example.com    # tạo cấu hình từ URL và chạy smoke test
/web-app-tester example-com TC-003     # chỉ chạy 1 test case của trang đã cấu hình
```

Hướng dẫn từng bước cho người mới: [web-app-tester/GUIDE.md](web-app-tester/GUIDE.md). Tài liệu đầy đủ: [web-app-tester/README.md](web-app-tester/README.md).

## Kiểm tra bảo mật web: web-security-tester

`web-security-tester` kiểm tra bảo mật **thụ động** một trang web từ 1 URL: HTTPS/TLS và chứng chỉ, security header (CSP, HSTS, X-Frame-Options...), cờ cookie, CORS, lộ phiên bản, mixed content, form mật khẩu, thư viện JS có lỗ hổng đã biết, tracker chạy trước khi người dùng đồng ý cookie. Chỉ gửi request như trình duyệt bình thường, không tấn công, chạy được trên production. Report cùng định dạng, kèm cách sửa cho từng lỗi.

```bash
bash ios-agent-testing/web-security-tester/install.sh
```

```
/web-security-tester https://example.com
```

Chi tiết: [web-security-tester/README.md](web-security-tester/README.md).

## Đo tốc độ web: web-performance-tester

`web-performance-tester` đo hiệu năng một trang web từ 1 URL: Core Web Vitals (LCP, CLS, TBT), FCP, TTFB, dung lượng trang, ảnh chưa tối ưu, nén gzip/brotli, cache, HTTP/2, tài nguyên chặn hiển thị, so desktop vs mobile. Đo như một người dùng bình thường (vài lần tải trang), KHÔNG tạo tải nhiều người dùng, an toàn trên production. Report kèm việc cần làm để trang nhanh hơn.

```bash
bash ios-agent-testing/web-performance-tester/install.sh
```

```
/web-performance-tester https://example.com
```

Chi tiết: [web-performance-tester/README.md](web-performance-tester/README.md).

## Skill đi kèm: đẩy kết quả lên BrowserStack

`browserstack-test-report` đọc `report.md` do `ios-app-tester`, `web-app-tester`, `web-security-tester` hoặc `web-performance-tester` tạo ra và đưa lên **BrowserStack Test Management**: tự tạo folder và test case nếu chưa có, tạo Test Run, gửi kết quả PASS/FAIL/BLOCKED kèm ghi chú và bug. Screenshot chỉ được gửi khi bạn đồng ý (`--attach`).

```bash
bash ios-agent-testing/browserstack-test-report/install.sh
```

Đã cài bản cũ (chỉ hỗ trợ iOS)? Thêm `--update` vào cuối lệnh trên.

```
/browserstack-test-report vneid PR-12      # đẩy report mới nhất của app vneid vào project PR-12
```

Lần đầu, skill tạo file `~/.browserstack/credentials` để bạn tự điền Username và Access Key (lấy tại https://www.browserstack.com/accounts/profile/details). Key không bao giờ được đưa vào chat hay repo.

## Tài liệu

- iOS (yêu cầu, các bước setup Simulator và iPhone thật, viết test case, quy tắc an toàn): [ios-app-tester/README.md](ios-app-tester/README.md)
- Web: [web-app-tester/README.md](web-app-tester/README.md)
- Bảo mật web: [web-security-tester/README.md](web-security-tester/README.md)
- Tốc độ web: [web-performance-tester/README.md](web-performance-tester/README.md)

## Tạo file zip để chia sẻ

```bash
ditto -c -k --norsrc --noextattr --keepParent ios-app-tester ios-app-tester.zip
```
