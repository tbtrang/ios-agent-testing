# Skill `web-app-tester`: AI tự test web app trên Chrome

Skill cho **Claude Code**: đưa **1 URL**, AI agent tự setup Chrome (qua **Playwright MCP**), chạy smoke test, chụp màn hình, viết `report.md` và `bugs.md` cùng định dạng với `ios-app-tester`, nên `browserstack-test-report` đẩy được kết quả web lên BrowserStack.
**Đổi trang = đổi URL.** Không cần sửa agent.

```
/web-app-tester https://staging.shop.vn   # tạo cấu hình từ URL và chạy smoke test
/web-app-tester shop                       # chạy tất cả test case của app "shop"
/web-app-tester shop TC-003                # chỉ chạy 1 test case
/web-app-tester shop setup                 # chỉ setup, mở Chrome, chưa chạy test
```

> Người mới bắt đầu: làm theo **[hướng dẫn từng bước (English)](GUIDE.md)**.

---

## Cài skill (mỗi máy làm 1 lần)

```bash
bash ios-agent-testing/web-app-tester/install.sh
```

Mở **phiên Claude Code mới** và gõ `/web-app-tester <url>`. Cập nhật sau khi `git pull`: thêm `--update`.

---

## Lần đầu: skill tự làm gì, bạn cần làm gì

| Skill tự làm | Bạn cần làm |
|---|---|
| Kiểm tra Node.js, Google Chrome | |
| Thiếu Node.js (Mac) → hỏi rồi tải bản chính thức, kiểm tra chữ ký, mở trình cài | Bấm Install, nhập mật khẩu máy |
| Thiếu Chrome → chỉ chỗ tải | Cài Google Chrome |
| Tạo workspace `~/web-tests` và `.mcp.json` cho Playwright MCP | Đồng ý bật MCP server `playwright` (mở Claude Code trong `~/web-tests`), mở phiên mới |
| Tạo cấu hình từ URL, đoán môi trường (staging/dev/production) | Xác nhận môi trường; production: xác nhận trước mỗi lần chạy |
| Mở Chrome, chạy smoke test, chụp màn hình, viết report | Không bấm, cuộn hay gõ trong cửa sổ Chrome khi agent đang chạy; chỉ tự đăng nhập khi agent nhờ |

Các lần sau: chỉ cần gõ `/web-app-tester <app>`.

---

## Bộ smoke test có sẵn

Mỗi trang mới được tạo sẵn 4 test case (sửa hoặc thêm trong `test-cases/`):

| TC | Kiểm tra |
|----|----------|
| TC-001 | Mở trang chủ: tải được, không trắng trang, tiêu đề không trống, bố cục không vỡ |
| TC-002 | Không có lỗi JavaScript trong console, không có request lỗi 4xx/5xx tới tên miền của trang |
| TC-003 | Điều hướng: mở tối đa 3 link chính trong menu, Back hoạt động |
| TC-004 | Hiển thị trên điện thoại (390x844): không cuộn ngang, menu mở được |

---

## Workspace (`~/web-tests`)

```
~/web-tests/
├── .mcp.json                # Playwright MCP + Chrome (tự tạo)
├── .browser-profile/        # Profile Chrome riêng, giữ phiên đăng nhập. KHÔNG chia sẻ.
├── apps/
│   ├── _template/
│   └── shop/
│       ├── app.conf         # BASE_URL, ENVIRONMENT, VIEWPORT, MOBILE_VIEWPORT, ALLOWED_HOSTS
│       ├── secrets.env       # Tài khoản test (bạn tự điền). Ngoài git, chmod 600. KHÔNG commit.
│       ├── notes.md         # Kiến thức về trang: menu, popup, lỗi đã biết, điều cấm làm
│       └── test-cases/      # TC-001-....md, ...
└── reports/shop/2026-12-07_101552/   # report.md, bugs.md, ảnh chụp
```

Đổi vị trí workspace: đặt biến môi trường `WEB_TEST_HOME`.

## Viết test case

Cùng định dạng với `ios-app-tester`:

```markdown
# TC-005: Tìm kiếm sản phẩm
- Mức ưu tiên: High
- Điều kiện trước: đang ở trang chủ

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Gõ "áo" vào ô tìm kiếm, bấm Enter | Thấy danh sách kết quả có chữ "áo" |
| 2 | ... | ... |
```

## Đưa kết quả lên BrowserStack

```
/browserstack-test-report shop PR-12
```

## Tài khoản test (đăng nhập / đăng ký)

Mỗi app có file `apps/<app>/secrets.env` (tự tạo khi thêm trang). Bạn tự điền:

```
XENIA_VN_TEST_EMAIL=move78test+xenia@gmail.com
XENIA_VN_TEST_PASSWORD=...        # điền trong file, KHÔNG gõ vào chat
```

- File nằm ngoài git (`~/web-tests`), `chmod 600`, **không bao giờ bị commit**.
- Khi test case cần đăng nhập, AI đọc file này để điền, **không in mật khẩu** ra report/chat.
- **Đăng ký tài khoản mới:** để `EMAIL` trống, AI tự sinh `move78test+<app><random>@gmail.com` (mẹo Gmail "+": mọi alias về cùng một hộp thư, chỉ cần **1 Gmail** `move78test@gmail.com`, không tạo Gmail mới cho từng site). Đổi email gốc bằng `TEST_EMAIL_BASE` trong `~/web-tests/secrets.env`.
- **SSO (Google/Apple), OTP/2FA:** AI không tự làm được — bạn tự đăng nhập trong cửa sổ Chrome, hoặc bước đó ghi BLOCKED.
- **Production:** dù có secrets.env, AI vẫn hỏi xác nhận trước khi ghi dữ liệu (đăng ký, đặt hàng…). Ưu tiên test signup trên staging.

## An toàn

- **Production** (mặc định khi tên miền không có staging/dev/test/localhost): AI hỏi xác nhận trước mỗi lần chạy; **không tự nhập mật khẩu, OTP, không tạo tài khoản, không gửi form, không đặt hàng** nếu bạn chưa đồng ý cho bước đó.
- **Không ghi mật khẩu** vào report/chat, không đưa `user:pass@` vào URL. Mật khẩu chỉ nằm trong `secrets.env` do bạn điền.
- **Ảnh chụp** có thể chứa dữ liệu cá nhân nếu đã đăng nhập, không chia sẻ ra ngoài.
- **AI có thể kết luận sai**: luôn xem screenshot trước khi báo bug.

## Cấu trúc skill

```
web-app-tester/
├── SKILL.md                 # Quy trình 6 bước cho agent
├── reference/rules.md       # Quy tắc test, tool Playwright, mẫu report và bug
├── scripts/
│   ├── check-env.sh         # Kiểm tra Node.js, Chrome
│   ├── get-node.sh          # (Mac) Tải và kiểm tra bản cài Node.js chính thức
│   ├── init-workspace.sh    # Tạo ~/web-tests và .mcp.json
│   ├── new-app.sh           # Tạo cấu hình từ URL
│   └── prepare.sh           # Kiểm tra trang phản hồi, tạo thư mục report
├── templates/               # Mẫu app (notes + 4 smoke test) và .mcp.json
└── install.sh               # Cài skill vào ~/.claude/skills
```
