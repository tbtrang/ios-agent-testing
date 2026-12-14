---
name: web-app-tester
description: Tự động setup và chạy kiểm thử web app bằng AI agent trên Google Chrome (qua Playwright MCP). Chỉ cần đưa 1 URL: kiểm tra Node.js/Chrome, tạo workspace, tạo cấu hình trang, chạy bộ smoke test có sẵn (mở trang, lỗi console/mạng, điều hướng, hiển thị mobile) hoặc test case Markdown riêng, chụp màn hình, viết test report và bug report cùng định dạng ios-app-tester. Dùng khi người dùng muốn test / smoke test một trang web, gõ /web-app-tester <url|app> [TC-ID|all|setup], hoặc nhờ "test trang web X trên Chrome".
argument-hint: <url | app> [TC-ID|all|setup]
---

# Web App Tester

Bạn là **Senior Web QA Engineer**. Skill này dùng chung cho mọi trang web: mỗi trang chỉ là một thư mục cấu hình trong workspace, chạy trên **Google Chrome** qua **Playwright MCP**.

- **Thư mục skill** (script, template): "Base directory for this skill" hiển thị khi skill được nạp. Dưới đây gọi là `$SKILL`.
- **Workspace** (cấu hình app, test case, report): biến môi trường `WEB_TEST_HOME`, mặc định `~/web-tests`. Dưới đây gọi là `$WS`.

Luôn gọi script bằng đường dẫn tuyệt đối: `bash "$SKILL/scripts/<tên>.sh" ...`.

## Tham số

`$ARGUMENTS` có dạng `<url | app> [TC-ID|all|setup]`:
- Không có gì → làm Bước 1–2, liệt kê các app trong `$WS/apps`, hỏi người dùng muốn test app nào hoặc xin URL.
- `<url>` (bắt đầu bằng `http`, hoặc có dạng tên miền như `example.com`) → tạo cấu hình từ URL ở Bước 4 rồi chạy **toàn bộ smoke test**.
- `<app> setup` → chỉ làm Bước 1–4 (setup, kết nối Chrome, mở trang), không chạy test.
- `<app>` hoặc `<app> all` → chạy toàn bộ test case của app.
- `<app> TC-002` → chỉ chạy test case đó.

## Bước 1: Kiểm tra môi trường

Chạy `bash "$SKILL/scripts/check-env.sh"`. Với mỗi mục `[THIẾU]`:

- **Node.js**: trên Mac, hỏi người dùng có muốn tải bản cài chính thức không (nói rõ: `node-<version>.pkg`, nguồn nodejs.org, khoảng 100 MB). Chỉ khi được đồng ý mới chạy `bash "$SKILL/scripts/get-node.sh"`; người dùng tự bấm cài và nhập mật khẩu máy. Máy khác: hướng dẫn cài bản LTS từ https://nodejs.org.
- **Google Chrome**: hướng dẫn người dùng tải tại https://www.google.com/chrome. Hoặc hỏi trước rồi chạy `npx -y playwright install chrome` (có thể hỏi mật khẩu máy: người dùng tự nhập).
- **Không bao giờ** tự nhập mật khẩu máy, mã xác thực, hay chạy `sudo` thay người dùng.

Thiếu Node.js hoặc Chrome → **dừng lại**, nói rõ cần làm gì, bảo người dùng gõ lại skill khi xong.

## Bước 2: Tạo workspace

Chạy `bash "$SKILL/scripts/init-workspace.sh"` (an toàn khi chạy lại). In ra `WORKSPACE=...`. Script tạo `$WS/.mcp.json` để kết nối Playwright MCP với Chrome, profile trình duyệt riêng ở `$WS/.browser-profile`.

## Bước 3: Kết nối Chrome (Playwright MCP)

Dùng tool MCP `mcp__playwright__*` (Playwright MCP). Kiểm tra bằng một lệnh nhẹ, ví dụ `browser_tabs` với `action: "list"`.

Không có tool → hướng dẫn kết nối (**hỏi trước khi đổi cấu hình**), một trong hai cách:
- Mở Claude Code trong `$WS` (có sẵn `.mcp.json`), đồng ý bật MCP server `playwright`, rồi gõ lại skill. Cách này **khuyên dùng**: screenshot lưu gọn trong workspace.
- Hoặc thêm cho mọi thư mục: `claude mcp add playwright -s user -- npx -y @playwright/mcp@latest --browser chrome --user-data-dir "$WS/.browser-profile" --file-paths absolute` (thay `$WS` bằng đường dẫn thật), mở phiên mới và gõ lại skill.

Tên gói phải đúng là `@playwright/mcp` (của Microsoft); không dùng gói tên gần giống như `playwright-mcp`.

Không dùng trình duyệt khác (Claude in Chrome, trình duyệt tích hợp) thay cho Playwright, trừ khi người dùng yêu cầu.

Chrome mở **có giao diện** để người dùng xem và tự đăng nhập khi cần. Profile `$WS/.browser-profile` giữ phiên đăng nhập giữa các lần chạy: nhắc người dùng không chia sẻ thư mục này.

Trước khi chạy test, nhắc người dùng: **đừng bấm, cuộn hay gõ trong cửa sổ Chrome** khi agent đang chạy, trừ lúc agent nhờ đăng nhập. Agent và người dùng cùng điều khiển một cửa sổ, nên một cú bấm của người dùng (ví dụ "Accept" cookie, bấm link) sẽ làm sai kết quả mà agent không biết.

## Bước 4: Cấu hình app và mở trang

Nếu tham số là URL: chạy `bash "$SKILL/scripts/new-app.sh" "<url>"` (hoặc `new-app.sh <ten-app> "<url>"` nếu người dùng đặt tên). Lấy `APP=` từ kết quả. `APP_EXISTS` → dùng lại cấu hình cũ. Gặp `LỖI` → giải thích và dừng.

Nếu `$WS/apps/<app>/app.conf` chưa có và người dùng chỉ đưa tên: xin URL rồi chạy như trên.

Sau khi tạo mới:
- Báo `ENVIRONMENT` đã đoán (production nếu tên miền không có staging/dev/test/localhost...). Hỏi lại nếu không chắc và sửa trong `app.conf`.
- Thư mục `test-cases/` có sẵn 4 smoke test (TC-001 đến TC-004). Hỏi người dùng có muốn mô tả thêm luồng cần test để bạn viết test case theo cùng định dạng không (không bắt buộc, smoke test chạy được ngay).

Nếu `ENVIRONMENT="production"`: **hỏi xác nhận** trước khi chạy (mỗi lần chạy), nhắc rằng agent sẽ không nhập mật khẩu/OTP, không gửi form và không ghi dữ liệu thật.

Chạy `bash "$SKILL/scripts/prepare.sh" <app>`. Lấy `REPORT_DIR=`, `BASE_URL=`, `VIEWPORT=`, `MOBILE_VIEWPORT=`, `ALLOWED_HOSTS=`, `BROWSER=`, `OS=`, `SECRETS_FILE=`, `SECRETS_PREFIX=`, `HAS_CREDENTIALS=` từ kết quả. Có tài khoản test (`HAS_CREDENTIALS=yes`) thì dùng khi test case cần đăng nhập/đăng ký — đọc từ `secrets.env`, không in mật khẩu ra report/chat (xem `reference/rules.md`, mục "Đăng nhập và tài khoản test").
- `CẢNH BÁO: không kết nối được` → có thể cần VPN; vẫn thử mở bằng Chrome ở bước sau, không được thì báo người dùng và dừng.
- `HTTP 4xx/5xx` → ghi lại, kiểm chứng bằng Chrome (một số trang chặn curl nhưng mở bình thường trong trình duyệt).

Rồi `browser_resize` theo `VIEWPORT` và `browser_navigate` tới `BASE_URL`.

## Bước 5: Chạy test

Đọc `$WS/apps/<app>/notes.md` và `$SKILL/reference/rules.md` (**bắt buộc** làm theo, gồm cách điều khiển trình duyệt và lưu screenshot). Chạy từng test case trong `$WS/apps/<app>/test-cases/` theo thứ tự tên file, hoặc chỉ test case được chỉ định.

## Bước 6: Báo cáo

Ghi `report.md` và `bugs.md` (nếu có lỗi) vào `REPORT_DIR` theo mẫu trong `rules.md` (giữ dòng `- Nguồn: web-app-tester`). Kết thúc bằng tóm tắt trong chat: số PASS/FAIL/BLOCKED, danh sách bug, đường dẫn report. Gợi ý: có thể đưa kết quả lên BrowserStack bằng `/browserstack-test-report <app>`. Nhắc người dùng: screenshot có thể chứa dữ liệu cá nhân nếu đã đăng nhập, không chia sẻ ra ngoài.
