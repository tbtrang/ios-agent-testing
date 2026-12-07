# web-security-tester

Skill cho **Claude Code** kiểm tra bảo mật **thụ động** một trang web: chỉ đưa 1 URL, agent quét cấu hình bảo mật như một khách truy cập bình thường rồi viết report kèm cách sửa.

```
/web-security-tester https://example.com   # kiểm tra trang theo URL
/web-security-tester example-com           # dùng cấu hình trang đã tạo bằng web-app-tester
```

## Cài đặt

```bash
git clone https://github.com/tbtrang/ios-agent-testing.git ~/ios-agent-testing   # đã clone thì: git pull
bash ~/ios-agent-testing/web-security-tester/install.sh                          # cài lại: thêm --update
```

Cần: `python3` và `curl` (bắt buộc); Node.js và Google Chrome cho phần kiểm tra bằng trình duyệt. Thiếu Chrome thì skill vẫn chạy phần script, các mục cần trình duyệt ghi BLOCKED. Mở phiên Claude Code mới rồi gõ lệnh.

## Kiểm tra những gì

| Mã | Nội dung | Cách kiểm tra |
|---|---|---|
| TC-SEC01 | HTTPS và chuyển hướng HTTP -> HTTPS | script |
| TC-SEC02 | Chứng chỉ (hạn, hợp lệ), TLS 1.0/1.1 còn bật không | script |
| TC-SEC03 | HSTS | script |
| TC-SEC04 | Content-Security-Policy | script |
| TC-SEC05 | Chống clickjacking (X-Frame-Options / frame-ancestors) | script |
| TC-SEC06 | nosniff, Referrer-Policy, Permissions-Policy | script |
| TC-SEC07 | Cờ cookie Secure, HttpOnly, SameSite | script + Chrome |
| TC-SEC08 | Lộ phiên bản server, trang lỗi lộ stack trace | script |
| TC-SEC09 | CORS phản chiếu Origin lạ | script |
| TC-SEC10 | security.txt | script |
| TC-SEC11 | Mixed content (tài nguyên http:// trên trang https) | Chrome |
| TC-SEC12 | Form mật khẩu qua HTTP / method GET | Chrome |
| TC-SEC13 | Script bên thứ ba, thiếu SRI | Chrome |
| TC-SEC14 | Thư viện JS có lỗ hổng đã biết (jQuery, AngularJS, Bootstrap...) | Chrome |
| TC-SEC15 | Tracker chạy trước khi người dùng đồng ý cookie | Chrome |

## An toàn

- Chỉ khoảng 10–15 request bằng script, cộng vài lần mở trang bằng Chrome. Không gửi payload tấn công, không dò thư mục, không quét cổng, không đăng nhập, không gửi form. Thao tác duy nhất là bấm **từ chối** trên banner cookie (TC-SEC15).
- Agent hỏi xác nhận trước khi gửi request, và hỏi bạn có sở hữu hoặc được phép kiểm tra trang không.
- Không đọc hay ghi giá trị cookie/token; report chỉ có tên cookie và thuộc tính.
- Khi agent đang chạy, **đừng bấm trong cửa sổ Chrome**: một cú bấm "Accept" cookie sẽ làm sai kết quả TC-SEC15.
- Cần test chủ động (XSS, SQL injection...) → thuê pentest có hợp đồng, chạy trên staging.

## Kết quả

Report nằm ở `~/web-tests/reports/<app>/<thời-gian>_security/`:
- `report.md`: bảng 15 mục PASS/FAIL/BLOCKED và 3 việc nên làm trước.
- `bugs.md`: mỗi lỗi có bằng chứng, rủi ro (viết cho người không chuyên) và cách sửa cụ thể.
- `scan.json`: dữ liệu thô (header, chuỗi redirect, danh sách request đã gửi).

Đưa lên BrowserStack: `/browserstack-test-report <app>`. Report mô tả điểm yếu của trang: chỉ chia sẻ với người có trách nhiệm sửa.

## Cấu trúc

```
web-security-tester/
├── SKILL.md                  # Quy trình cho agent
├── reference/
│   ├── browser-checks.md     # Cách kiểm tra TC-SEC11–15 bằng Chrome
│   └── rules.md              # Phạm vi an toàn, cách xếp Severity, mẫu report
├── scripts/
│   ├── check-env.sh          # Kiểm tra python3, curl, Node.js, Chrome
│   ├── prepare.sh            # Xác định trang, môi trường, tạo thư mục report
│   └── scan.py               # Quét TC-SEC01–10 (chỉ dùng thư viện chuẩn Python)
├── templates/mcp.json        # Cấu hình Playwright MCP cho workspace
└── install.sh                # Cài skill vào ~/.claude/skills
```
