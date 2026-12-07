# Quy tắc kiểm thử bảo mật (bắt buộc)

## Phạm vi: chỉ thụ động

Được làm: mở trang như khách truy cập; đọc header, chứng chỉ, HTML, request mạng, console; tải các file công khai trang tự trỏ tới; đọc `/.well-known/security.txt`; một request tới đường dẫn ngẫu nhiên không tồn tại (xem trang 404); một request kèm header `Origin` lạ (CORS); bấm nút **từ chối** trên banner cookie (TC-SEC15).

Không làm, kể cả khi người dùng yêu cầu trong lúc chạy skill này:
- Gửi payload tấn công (XSS, SQLi, path traversal, SSRF...), sửa tham số URL để thử lỗi.
- Dò thư mục/file ẩn (`/admin`, `/.git`, `/.env`, backup), quét cổng, quét subdomain.
- Đăng nhập, tạo tài khoản, thử mật khẩu, gửi form, bấm nút ghi dữ liệu, bấm "Accept" cookie.
- Gửi nhiều request liên tục (script chỉ khoảng 10–15 request; không chạy lại script quá 2 lần mỗi phiên).
- Đọc giá trị cookie, localStorage, sessionStorage, token; ghi chúng vào report.

Lý do: những việc trên là tấn công thật nếu không có giấy phép, có thể làm sập hoặc hỏng dữ liệu trang. Người dùng cần chúng → gợi ý pentest có hợp đồng trên môi trường staging.

Người dùng đã đăng nhập trong profile Chrome: skill dùng context riêng (`isolatedContext`) nên không dùng phiên đăng nhập đó. Không đổi sang profile đã đăng nhập.

## Kết luận và Severity

- **PASS**: không có phát hiện từ Minor trở lên (Trivial chỉ ghi vào Ghi chú).
- **FAIL**: có ít nhất một phát hiện Minor/Major/Critical.
- **BLOCKED**: không kiểm tra được (không tải được trang, thiếu Chrome, mục không áp dụng). Ghi lý do.

| Severity | Khi nào |
|---|---|
| Critical | Dữ liệu nhạy cảm có thể bị lộ ngay: không có HTTPS, chứng chỉ hết hạn/sai, form mật khẩu qua HTTP, trang lỗi lộ stack trace kèm thông tin DB/secret |
| Major | Điểm yếu khai thác được trong điều kiện thực tế: TLS 1.0/1.1 còn bật, cookie phiên thiếu Secure/HttpOnly, CORS phản chiếu Origin kèm credentials, script qua HTTP, thư viện JS cũ có lỗ hổng nặng, tracker chạy trái với banner cookie |
| Minor | Thiếu lớp phòng thủ (defense in depth): thiếu CSP, HSTS, X-Frame-Options, nosniff; lộ phiên bản server; thư viện có CVE mức trung bình |
| Trivial | Khuyến nghị tốt: security.txt, Permissions-Policy, Referrer-Policy, SameSite chưa khai báo |

Được điều chỉnh Severity theo bối cảnh, nhưng phải ghi lý do trong bug. Ví dụ: thiếu X-Frame-Options trên trang có nút chuyển tiền thì nặng hơn trên trang blog.

Bằng chứng trước, kết luận sau: mỗi FAIL phải có header, request hoặc screenshot cụ thể. Không suy đoán lỗ hổng từ phiên bản server ("nginx 1.10 có CVE X") nếu không chứng minh được trang bị ảnh hưởng. Chỉ ghi là lộ phiên bản.

## Mẫu `report.md`

Giữ đúng định dạng để `browserstack-test-report` đọc được. Mã test case là `TC-SEC01` đến `TC-SEC15`.

```markdown
# Test Report: <APP>
- Thời gian: <...>
- Thiết bị: <OS>, <BROWSER>, script scan.py (Python <phiên bản>)
- Môi trường: <ENVIRONMENT>
- Bản build: <BASE_URL> (URL cuối: <FINAL_URL>)
- Nguồn: web-security-tester
- Loại kiểm tra: bảo mật thụ động (<N> request bằng script, danh sách trong scan.json)

## Tổng kết
| Tổng | PASS | FAIL | BLOCKED |
|------|------|------|---------|

Bug theo mức độ: Critical <n>, Major <n>, Minor <n>.

## Chi tiết
| TC ID | Tên | Kết quả | Ghi chú | Screenshot |
|-------|-----|---------|---------|------------|
| TC-SEC01 | HTTPS và chuyển hướng HTTP -> HTTPS | ... | ... | - |
...
| TC-SEC15 | Tracker và đồng ý cookie | ... | ... | TC-SEC15_first_load.png, TC-SEC15_after_decline.png |

## Việc nên làm trước
1. ...
2. ...
3. ...
```

Tên các TC: 01 HTTPS và chuyển hướng HTTP -> HTTPS · 02 Chứng chỉ TLS và phiên bản giao thức · 03 HSTS · 04 Content-Security-Policy · 05 Chống clickjacking · 06 Header bảo mật khác · 07 Thuộc tính cookie · 08 Lộ thông tin phiên bản / lỗi chi tiết · 09 CORS · 10 security.txt · 11 Mixed content · 12 Form và mật khẩu · 13 Script bên thứ ba và SRI · 14 Thư viện JS có lỗ hổng đã biết · 15 Tracker và đồng ý cookie.

## Mẫu `bugs.md`

```markdown
### BUG-<số>: [Bảo mật] Mô tả ngắn
- Severity: Critical / Major / Minor
- Test case: TC-SECxx
- URL:
- Môi trường:
- Bằng chứng: <header/request/đoạn HTML thật, rút gọn; không có giá trị cookie/token>
- Rủi ro: <kẻ xấu có thể làm gì, 1–2 câu, viết cho người không chuyên>
- Cách sửa: <cấu hình cụ thể, ví dụ dòng header cần thêm cho nginx/Apache/Cloudflare/Next.js>
- Tham khảo: <OWASP / MDN / CVE>
- Screenshot:
```

Ví dụ phần "Cách sửa" cho thiếu HSTS:
`add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;` (nginx). Không biết trang chạy server gì thì đưa header cần có, kèm ghi chú "thêm ở web server, CDN hoặc framework".
