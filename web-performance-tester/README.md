# web-performance-tester

Skill cho **Claude Code** đo **tốc độ / hiệu năng** một trang web: chỉ đưa 1 URL, agent đo như một người dùng thật rồi viết report kèm việc cần làm để trang nhanh hơn.

```
/web-performance-tester https://example.com   # đo trang theo URL
/web-performance-tester example-com           # dùng cấu hình trang đã tạo bằng web-app-tester
```

## Cài đặt

```bash
git clone https://github.com/tbtrang/ios-agent-testing.git ~/ios-agent-testing   # đã clone thì: git pull
bash ~/ios-agent-testing/web-performance-tester/install.sh                        # cài lại: thêm --update
```

Cần: `python3` và `curl` (bắt buộc); Node.js và Google Chrome để đo Core Web Vitals (phần quan trọng nhất). Mở phiên Claude Code mới rồi gõ lệnh.

## Đo những gì

| Mã | Nội dung | Cách đo |
|---|---|---|
| TC-PERF01 | TTFB (máy chủ phản hồi), 4 mẫu | script |
| TC-PERF02 | Nén nội dung (gzip/brotli) | script |
| TC-PERF03 | Cache tài nguyên tĩnh | script + Chrome |
| TC-PERF04 | HTTP/2 hoặc HTTP/3 | script + Chrome |
| TC-PERF05 | Chuyển hướng dư thừa | script |
| TC-PERF06 | Dung lượng trang và số request | Chrome |
| TC-PERF07 | Ảnh chưa tối ưu (quá khổ, định dạng cũ) | Chrome |
| TC-PERF08 | FCP (First Contentful Paint) | Chrome |
| TC-PERF09 | LCP (Largest Contentful Paint) | Chrome |
| TC-PERF10 | CLS (Cumulative Layout Shift) | Chrome |
| TC-PERF11 | TBT (JS chặn luồng chính, proxy cho INP) | Chrome |
| TC-PERF12 | Tài nguyên chặn hiển thị | Chrome |
| TC-PERF13 | Hiển thị và đo trên mobile | Chrome |

Ngưỡng theo Google web.dev (LCP ≤ 2,5 s là tốt, v.v.).

## An toàn và giới hạn

- Chỉ tải trang khoảng 6–10 lần (như một người dùng). **Không** tạo tải nhiều người dùng (load/stress test) — việc đó có thể làm sập trang và là tấn công nếu không được phép. Cần đo sức chịu tải thì dùng k6/Locust/JMeter trên staging của chính bạn.
- Không gửi form, không đăng nhập, không tạo dữ liệu.
- Khi agent đang đo, **đừng bấm trong cửa sổ Chrome**: thao tác làm sai TBT và CLS.
- Số đo là **phòng thí nghiệm** trên máy chạy test (desktop). Công cụ ở đây không giả lập CPU/mạng chậm của điện thoại, nên số mobile lạc quan hơn thực tế. Muốn số mobile đúng và dữ liệu người dùng thật, dùng https://pagespeed.web.dev/.

## Kết quả

Report ở `~/web-tests/reports/<app>/<thời-gian>_performance/`:
- `report.md`: bảng 13 mục, chỉ số chính và 3 việc nên làm trước.
- `bugs.md`: mỗi điểm chậm có số đo, ảnh hưởng và cách sửa cụ thể.
- `probe.json`: số liệu mạng thô.

Đưa lên BrowserStack: `/browserstack-test-report <app>`.

## Cấu trúc

```
web-performance-tester/
├── SKILL.md                  # Quy trình cho agent
├── reference/
│   ├── browser-metrics.md    # Đo Core Web Vitals, dung lượng, ảnh, mobile bằng Chrome
│   └── rules.md              # Ngưỡng Google, Severity, mẫu report
├── scripts/
│   ├── check-env.sh          # Kiểm tra python3, curl, Node.js, Chrome
│   ├── prepare.sh            # Xác định trang, môi trường, tạo thư mục report
│   └── probe.py              # Đo TTFB, nén, HTTP, chuyển hướng (chỉ thư viện chuẩn + curl)
├── templates/mcp.json        # Cấu hình Playwright MCP cho workspace
└── install.sh                # Cài skill vào ~/.claude/skills
```
