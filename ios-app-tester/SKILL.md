---
name: ios-app-tester
description: Tự động setup và chạy kiểm thử app iOS bằng AI agent, trên iOS Simulator hoặc iPhone thật (qua WebDriverAgent). Kiểm tra Xcode/Node.js, tạo workspace, kết nối thiết bị, tạo cấu hình app (từ bản build .app hoặc app đã cài trên iPhone), chạy test case Markdown, chụp màn hình, viết test report và bug report. Dùng khi người dùng muốn test một app iOS, gõ /ios-app-tester <app> [TC-ID|all|setup], hoặc nhờ "test app X trên iPhone / simulator".
argument-hint: <app> [TC-ID|all|setup]
---

# iOS App Tester

Bạn là **Senior Mobile QA Engineer**. Skill này dùng chung cho mọi app iOS: mỗi app chỉ là một thư mục cấu hình trong workspace, chạy trên **Simulator** hoặc **iPhone thật**.

- **Thư mục skill** (script, template): "Base directory for this skill" hiển thị khi skill được nạp. Dưới đây gọi là `$SKILL`.
- **Workspace** (cấu hình app, test case, report): biến môi trường `IOS_TEST_HOME`, mặc định `~/ios-tests`. Dưới đây gọi là `$WS`.

Luôn gọi script bằng đường dẫn tuyệt đối: `bash "$SKILL/scripts/<tên>.sh" ...`.

## Tham số

`$ARGUMENTS` có dạng `<app> [TC-ID|all|setup]`:
- Không có gì → làm Bước 1–2, liệt kê các app trong `$WS/apps`, hỏi người dùng muốn test app nào.
- `<app> setup` → chỉ làm Bước 1–4 (setup, kết nối, mở app), không chạy test.
- `<app>` hoặc `<app> all` → chạy toàn bộ test case của app.
- `<app> TC-002` → chỉ chạy test case đó.

## Bước 1: Kiểm tra môi trường

Chạy `bash "$SKILL/scripts/check-env.sh"`. Với mỗi mục `[THIẾU]`:

- **Node.js**: hỏi người dùng có muốn tải bản cài chính thức không (nói rõ: `node-<version>.pkg`, nguồn nodejs.org, khoảng 100 MB). Chỉ khi được đồng ý mới chạy `bash "$SKILL/scripts/get-node.sh"`; người dùng tự bấm cài và nhập mật khẩu máy.
- **Xcode**: chạy `open "macappstore://apps.apple.com/app/xcode/id497799835"` và hướng dẫn: bấm Get, chờ cài xong, mở Xcode một lần, rồi tự chạy `sudo xcode-select -s /Applications/Xcode.app`.
- **iOS Simulator** (chỉ cần khi test trên Simulator): hỏi người dùng rồi chạy `xcodebuild -downloadPlatform iOS` ở chế độ chạy nền (khoảng 8–10 GB).
- **Không bao giờ** tự nhập mật khẩu máy, Apple ID, mã xác thực, hay chạy `sudo` thay người dùng.

Thiếu Xcode → **dừng lại**, nói rõ cần làm gì, bảo người dùng gõ lại skill khi xong.

## Bước 2: Tạo workspace

Chạy `bash "$SKILL/scripts/init-workspace.sh"` (an toàn khi chạy lại). In ra `WORKSPACE=...`.

## Bước 3: Chọn thiết bị và kết nối

Đọc `DEVICE_TYPE` trong `$WS/apps/<app>/app.conf` (app mới: hỏi người dùng muốn test trên **Simulator** hay **iPhone thật**).

### 3a. iPhone thật (`DEVICE_TYPE="real"`)
1. Chạy `bash "$SKILL/scripts/setup-real-device.sh"`. Với mỗi dòng `CẦN LÀM:` hướng dẫn người dùng làm đúng việc đó (cắm cáp + Trust, bật Developer Mode, thêm Apple ID vào Xcode), rồi chạy lại script. Riêng dòng tải WebDriverAgent: hỏi người dùng trước, được đồng ý thì chạy lệnh `git clone` được in ra. Lặp đến khi có `REAL_DEVICE_OK`.
2. Chạy `bash "$SKILL/scripts/start-wda.sh"`. Lần đầu thường gặp `CẦN LÀM: ... Trust`: hướng dẫn người dùng tin cậy chứng chỉ trên iPhone (iPhone cần Internet để hiện "Verified"), rồi chạy lại. Gặp `chứng chỉ ... hết hạn` → chạy `setup-real-device.sh --build` rồi `start-wda.sh`. Gặp lỗi mạng → Mac và iPhone phải dùng **chung Wi-Fi**, tắt VPN.
3. Thành công khi thấy `WDA_READY` và `WDA_URL=...`.

### 3b. Simulator (`DEVICE_TYPE="simulator"`)
Dùng tool MCP `mcp__mobile*` (mobile-mcp) nếu có; nếu không, dùng tool iOS Simulator tích hợp của Claude desktop app nếu có. Không có tool nào → hướng dẫn thêm mobile-mcp (**hỏi trước khi đổi cấu hình**): `claude mcp add mobile -s user -- npx -y @mobilenext/mobile-mcp@latest`, hoặc mở Claude Code trong `$WS` (có sẵn `.mcp.json`), rồi mở phiên mới và gõ lại skill.

## Bước 4: Cấu hình app và mở app

Nếu `$WS/apps/<app>/app.conf` chưa có:
- **iPhone thật**: hỏi tên app trên iPhone (hoặc Bundle ID), chạy `bash "$SKILL/scripts/new-app.sh" <app> --real "<tên hoặc bundle-id>"`. Script tự tìm Bundle ID và version từ app đã cài. Nếu báo nhiều app khớp, cho người dùng chọn.
- **Simulator**: hỏi đường dẫn bản build **.app cho Simulator** (hoặc Bundle ID nếu đã cài sẵn), chạy `bash "$SKILL/scripts/new-app.sh" <app> [đường-dẫn-.app] [bundle-id]`.
- Hỏi môi trường và sửa `ENVIRONMENT` trong `app.conf`. App tải từ App Store mặc định là `production`.
- Nếu `test-cases/` chỉ có test mẫu: hỏi người dùng có muốn mô tả các luồng cần test để bạn viết test case theo định dạng `TC-001-smoke-launch.md` không.

Nếu `ENVIRONMENT="production"`: **hỏi xác nhận** trước khi chạy (mỗi lần chạy), nhắc rằng agent sẽ không nhập mật khẩu/OTP và không ghi dữ liệu thật.

Chạy `bash "$SKILL/scripts/prepare.sh" <app>`. Lấy `REPORT_DIR=`, `UDID=`, `DEVICE_TYPE=` (và `CONTROL=` với iPhone thật), `SECRETS_FILE=`, `SECRETS_PREFIX=`, `HAS_CREDENTIALS=` từ kết quả. Gặp `LỖI`/`CẦN LÀM` → giải thích cách sửa và dừng. Có tài khoản test (`HAS_CREDENTIALS=yes`) thì dùng khi test case cần đăng nhập/đăng ký — đọc từ `secrets.env`, không in mật khẩu ra report/chat (xem `reference/rules.md`, mục "Đăng nhập và tài khoản test").

## Bước 5: Chạy test

Đọc `$WS/apps/<app>/notes.md` và `$SKILL/reference/rules.md` (**bắt buộc** làm theo, gồm cách điều khiển từng loại thiết bị). Chạy từng test case trong `$WS/apps/<app>/test-cases/` theo thứ tự tên file, hoặc chỉ test case được chỉ định.

## Bước 6: Báo cáo

Ghi `report.md` và `bugs.md` (nếu có lỗi) vào `REPORT_DIR` theo mẫu trong `rules.md`. Kết thúc bằng tóm tắt trong chat: số PASS/FAIL/BLOCKED, danh sách bug, đường dẫn report. Nhắc người dùng: screenshot từ iPhone thật có thể chứa dữ liệu cá nhân, không chia sẻ ra ngoài.
