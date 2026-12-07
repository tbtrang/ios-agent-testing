# Quy tắc kiểm thử web (bắt buộc)

## Điều khiển trình duyệt (Playwright MCP, Chrome)

| Việc | Tool |
|------|------|
| Mở URL | `browser_navigate` (`url`) |
| Xem phần tử trên trang (role, tên, `ref`) — **ưu tiên** | `browser_snapshot` |
| Bấm | `browser_click` (`element` = mô tả dễ đọc, `target` = `ref` lấy từ snapshot) |
| Gõ chữ vào ô | `browser_type` (`target`, `text`; `submit: true` để bấm Enter) |
| Chọn trong dropdown | `browser_select_option` |
| Phím (Escape, Tab, PageDown...) | `browser_press_key` |
| Chờ chữ xuất hiện/biến mất hoặc chờ vài giây | `browser_wait_for` |
| Quay lại | `browser_navigate_back` |
| Đổi kích thước cửa sổ (desktop / điện thoại) | `browser_resize` (`width`, `height` lấy từ `VIEWPORT`, `MOBILE_VIEWPORT`) |
| Đọc lỗi console | `browser_console_messages` (`level: "error"`) |
| Xem request mạng | `browser_network_requests` |
| Đọc thông tin trang (chỉ đọc) | `browser_evaluate`, ví dụ `() => ({title: document.title, scrollWidth: document.documentElement.scrollWidth, innerWidth: window.innerWidth})` |
| Popup `alert/confirm` của trang | `browser_handle_dialog` |
| Chụp màn hình | `browser_take_screenshot` (`filename: "TC-001_step3.png"`), rồi chuyển file vào `REPORT_DIR` (xem dưới) |

**Lưu screenshot**: tool trả về đường dẫn file vừa lưu. Chạy `mv "<đường dẫn đó>" "$REPORT_DIR/TC-001_step3.png"`. Không tìm thấy file → tìm trong thư mục làm việc hiện tại và `$WS/.playwright-output`.

`browser_evaluate` chỉ dùng để **đọc** trạng thái trang. Không dùng nó (hay `browser_run_code_unsafe`) để sửa trang, bấm thay người dùng, hay đọc cookie, localStorage, token.

## Cách thực hiện mỗi bước

1. Xem trang hiện tại: ưu tiên `browser_snapshot`, dùng ảnh chụp khi cần xem bố cục.
2. Thực hiện **đúng một** thao tác.
3. Kiểm tra lại trang và so với kết quả mong đợi của bước.

## Kết luận

- **Bằng chứng trước, kết luận sau.** Chỉ ghi PASS khi thấy trên trang đúng nội dung mong đợi. Không thấy thì ghi FAIL hoặc BLOCKED, không đoán.
- **PASS**: đúng kết quả mong đợi. **FAIL**: trang chạy nhưng sai kết quả. **BLOCKED**: không thực hiện được bước (cần đăng nhập, captcha, thiếu dữ liệu, lỗi mạng/VPN).
- Chụp màn hình ở **bước kiểm tra kết quả** và **khi lỗi**, lưu vào `REPORT_DIR` với tên dạng `TC-001_step3.png`.
- Lỗi console/mạng: chỉ tính lỗi từ tên miền của trang (`ALLOWED_HOSTS`); lỗi của quảng cáo, analytics bên thứ ba ghi chú lại, không tính FAIL. Lỗi đã ghi trong `notes.md` thì bỏ qua.
- **Trang thay đổi mà agent không thao tác** (popup/banner tự đóng, trang tự cuộn, tab tự chuyển trang, ô nhập tự có chữ): có thể người dùng đã bấm trong cửa sổ Chrome. Khi đó không kết luận lỗi dựa trên hành vi này. Làm lại bước đó một lần trong tab sạch (`browser_tabs` `action: "new"` với `isolatedContext` tên mới), không bấm gì, chụp ngay khi trang vừa tải. Hai lần cho kết quả giống nhau mới ghi bug. Khác nhau thì ghi chú "kết quả không ổn định, cần kiểm tra thủ công", hỏi người dùng có thao tác trong cửa sổ không.

## Khi gặp sự cố

- Bước thất bại: thử lại tối đa **1 lần** (trang có thể tải chậm), sau đó ghi FAIL và chuyển sang test case kế tiếp. Không tự sửa test case.
- Không tìm thấy phần tử: cuộn (`browser_press_key` PageDown) tìm tối đa 3 lần rồi mới kết luận.
- Banner cookie, popup quảng cáo: làm theo `notes.md`; nếu không có hướng dẫn thì chọn **từ chối / chỉ cần thiết** hoặc đóng bằng X, ghi chú lại.
- Trang trắng, lỗi 5xx, trình duyệt treo: chụp màn hình, ghi bug Severity **Critical**, mở lại `BASE_URL`, tiếp tục test case kế tiếp.
- Gặp trang đăng nhập, captcha, xác thực 2 bước: **dừng**, nhờ người dùng tự làm trong cửa sổ Chrome đang mở, chờ họ báo xong rồi tiếp tục. Không làm được → BLOCKED.
- Link dẫn ra tên miền ngoài `ALLOWED_HOSTS`: không mở tiếp, ghi chú.

## Tuyệt đối không làm

- Không chạy test khi `ENVIRONMENT="production"` nếu người dùng chưa xác nhận trong chat cho **lần chạy này**.
- **Không tự nhập mật khẩu, mã OTP, hay tạo tài khoản trên production.** Người dùng tự đăng nhập trong cửa sổ Chrome; không đọc lại hay ghi mật khẩu vào report, chat, file.
- Trên staging/dev: chỉ dùng tài khoản test mà người dùng cung cấp hoặc `notes.md` chỉ tới. Không lặp lại mật khẩu trong report hay chat.
- Không mua hàng, không thanh toán, không nhập thẻ, không đổi điểm/quà thật, không gửi tin nhắn, email hay form liên hệ cho người thật.
- Không nhập dữ liệu cá nhân thật; chỉ dùng dữ liệu giả.
- **Trên production:** không bấm nút nào ghi dữ liệu (lưu, gửi, đăng ký, đặt hàng, xác nhận...) trừ khi người dùng đồng ý cho bước đó trong chat. Gặp bước như vậy: chụp màn hình, ghi chú, dừng hỏi người dùng hoặc ghi BLOCKED.
- Không xóa tài khoản, không đổi cài đặt bảo mật trừ khi test case yêu cầu rõ ràng.
- Không quét bảo mật, không thử tải nặng, không bấm hàng loạt link (smoke test chỉ mở vài trang).

## Mẫu `report.md`

Giữ đúng định dạng để skill `browserstack-test-report` đọc được.

```markdown
# Test Report: <APP_NAME>
- Thời gian: <...>
- Thiết bị: <OS>, <BROWSER>, <VIEWPORT>
- Môi trường: <ENVIRONMENT>
- Bản build: <BASE_URL>, version <nếu trang hiện>
- Nguồn: web-app-tester

## Tổng kết
| Tổng | PASS | FAIL | BLOCKED |
|------|------|------|---------|

## Chi tiết
| TC ID | Tên | Kết quả | Ghi chú | Screenshot |
|-------|-----|---------|---------|------------|
```

## Mẫu `bugs.md`

```markdown
### BUG-<số>: [Trang] Hành vi sai, ngắn gọn
- Severity: Critical / Major / Minor / Trivial
- Test case: TC-xxx
- URL:
- Trình duyệt / Kích thước / Môi trường:
- Các bước tái hiện:
  1. ...
- Kết quả mong đợi:
- Kết quả thực tế:
- Lỗi console / request lỗi (nếu có):
- Screenshot:
```
