# Skill `ios-app-tester`: AI tự test app iOS

Skill cho **Claude Code**: AI agent tự setup, kết nối thiết bị và test bất kỳ app iOS nào, trên **iOS Simulator** hoặc **iPhone thật**.
**Đổi app = đổi tên.** Không cần sửa agent.

```
/ios-app-tester elfie            # test tất cả test case của Elfie
/ios-app-tester elfie TC-002     # chỉ chạy 1 test case
/ios-app-tester my-bank setup    # chỉ setup và kết nối app mới, chưa chạy test
```

---

## Cài skill (mỗi máy làm 1 lần)

1. Giải nén `ios-app-tester.zip`.
2. Mở Terminal, chạy (đổi đường dẫn nếu giải nén chỗ khác):
   ```bash
   bash ~/Downloads/ios-app-tester/install.sh
   ```
3. Mở **phiên Claude Code mới** và gõ `/ios-app-tester`.

---

## Simulator hay iPhone thật?

| | **Simulator** | **iPhone thật** |
|---|---|---|
| App cần có | Bản build `.app` cho Simulator (xin đội dev) | App đã cài trên iPhone (App Store, TestFlight...) |
| Thường là môi trường | dev / staging | production (app từ App Store) |
| Cần thêm | Nền tảng iOS Simulator (~8–10 GB) | Cáp USB, Apple ID trong Xcode, cùng Wi-Fi với Mac |
| Điều khiển qua | mobile-mcp / tool Simulator của Claude | WebDriverAgent (`scripts/wda.sh`) |

---

## Lần đầu: skill tự làm gì, bạn cần làm gì

### Chung
| Skill tự làm | Bạn cần làm |
|---|---|
| Kiểm tra macOS, Xcode, Node.js, iOS Simulator | |
| Thiếu Node.js → hỏi rồi tải bản chính thức, kiểm tra chữ ký, mở trình cài | Bấm Install, nhập mật khẩu máy |
| Thiếu Xcode → mở App Store | Bấm Get; mở Xcode 1 lần; chạy `sudo xcode-select -s /Applications/Xcode.app` |
| Tạo workspace `~/ios-tests` | |

### iPhone thật (thêm)
| Skill tự làm | Bạn cần làm (1 lần) |
|---|---|
| Phát hiện iPhone đang cắm | Cắm cáp, mở khóa, bấm **Trust This Computer** |
| Kiểm tra Developer Mode | **Settings → Privacy & Security → Developer Mode** → bật → Restart → Turn On |
| Kiểm tra Apple ID trong Xcode | **Xcode → Settings → Accounts → + → Apple ID** |
| Tải WebDriverAgent (hỏi trước), đặt Bundle ID riêng, build và ký bằng Apple ID của bạn | |
| Cài và khởi động WebDriverAgent trên iPhone | **Settings → General → VPN & Device Management** → chứng chỉ Apple Development → **Trust** (cần Internet để "Verified") |
| Tìm app đã cài theo tên → tự lấy Bundle ID, version | Cài app cần test lên iPhone |
| Mở app, điều khiển, chụp màn hình | Mac và iPhone dùng **chung Wi-Fi** |

**Apple ID miễn phí**: chứng chỉ hết hạn sau **7 ngày**; skill sẽ báo và build lại (`setup-real-device.sh --build`). Tài khoản Apple Developer trả phí: 1 năm.

### Simulator (thêm)
| Skill tự làm | Bạn cần làm |
|---|---|
| Tải nền tảng iOS Simulator (hỏi trước) | |
| Đọc Bundle ID, tên app từ bản build `.app`; chọn simulator; cài và mở app | Đưa đường dẫn bản build .app cho Simulator |
| Kết nối mobile-mcp | Nếu được hỏi: đồng ý bật MCP server `mobile`, mở phiên mới |

Các lần sau: chỉ cần gõ `/ios-app-tester <app>`.

---

## Workspace (`~/ios-tests`)

```
~/ios-tests/
├── apps/
│   ├── _template/
│   └── elfie/
│       ├── app.conf        # BUNDLE_ID, DEVICE_TYPE (simulator|real), ENVIRONMENT, ...
│       ├── secrets.env      # Tài khoản test (bạn tự điền). Ngoài git, chmod 600. KHÔNG commit.
│       ├── notes.md        # Kiến thức về app: màn hình, popup, điều cấm làm
│       └── test-cases/     # TC-001-....md, TC-002-....md
├── reports/elfie/2026-12-03_101552/   # report.md, bugs.md, ảnh chụp
└── .wda/                   # trạng thái WebDriverAgent (tự quản lý)
```

Đổi vị trí workspace: đặt biến môi trường `IOS_TEST_HOME`.

## Viết test case

```markdown
# TC-002: Đăng nhập thành công
- Mức ưu tiên: High
- Điều kiện trước: đã đăng xuất

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Bấm "Log in" | Thấy form email và mật khẩu |
| 2 | ... | ... |
```

## Tài khoản test (đăng nhập / đăng ký)

Mỗi app có file `apps/<app>/secrets.env` (tự tạo khi thêm app). Bạn tự điền:

```
ELFIE_TEST_EMAIL=move78test+elfie@gmail.com
ELFIE_TEST_PASSWORD=...        # điền trong file, KHÔNG gõ vào chat
```

- File ngoài git (`~/ios-tests`), `chmod 600`, **không bao giờ bị commit**.
- Khi test case cần đăng nhập, AI đọc file này để điền, **không in mật khẩu** ra report/chat.
- **Đăng ký mới:** để `EMAIL` trống, AI tự sinh `move78test+<app><random>@gmail.com` (mẹo Gmail "+": một Gmail `move78test@gmail.com` dùng cho mọi app). Đổi email gốc bằng `TEST_EMAIL_BASE` trong `~/ios-tests/secrets.env`.
- **Apple/Google SSO, OTP/2FA:** AI không tự làm được — bạn tự đăng nhập trên thiết bị, hoặc bước đó ghi BLOCKED.

## An toàn

- **Production** (mặc định với app từ App Store): AI hỏi xác nhận trước mỗi lần chạy; **không tự nhập mật khẩu, OTP, không tạo tài khoản, không bấm nút ghi dữ liệu thật** nếu bạn chưa đồng ý cho bước đó.
- **Không ghi mật khẩu** vào report/chat. Mật khẩu chỉ nằm trong `secrets.env` do bạn điền.
- **Ảnh chụp từ iPhone thật** có thể chứa dữ liệu cá nhân, không chia sẻ ra ngoài.
- **AI có thể kết luận sai**: luôn xem screenshot trước khi báo bug.

## Cấu trúc skill

```
ios-app-tester/
├── SKILL.md                 # Quy trình 6 bước cho agent
├── reference/rules.md       # Quy tắc test, lệnh điều khiển, mẫu report và bug
├── scripts/
│   ├── check-env.sh         # Kiểm tra Xcode, Simulator, Node.js
│   ├── get-node.sh          # Tải và kiểm tra bản cài Node.js chính thức
│   ├── init-workspace.sh    # Tạo ~/ios-tests
│   ├── new-app.sh           # Tạo cấu hình app (từ .app hoặc app trên iPhone)
│   ├── prepare.sh           # Mở thiết bị + app, tạo thư mục report
│   ├── setup-real-device.sh # iPhone thật: kiểm tra, build WebDriverAgent
│   ├── start-wda.sh         # iPhone thật: khởi động WebDriverAgent
│   ├── wda.sh               # iPhone thật: chạm, gõ, vuốt, chụp, đọc màn hình
│   └── lib-real.sh          # Hàm dùng chung
├── templates/               # Mẫu app và .mcp.json
└── install.sh               # Cài skill vào ~/.claude/skills
```
