# Kiến thức về trang web

Agent đọc file này trước mỗi lần test. Càng ghi rõ, agent test càng chính xác.

## Trang web làm gì
- (Mô tả ngắn chức năng chính)

## Trang và điều hướng chính
- Menu chính: (ví dụ: Trang chủ, Sản phẩm, Liên hệ)
- (Trang quan trọng và cách vào)

## Tài khoản test
- KHÔNG ghi mật khẩu ở đây. Tài khoản test để trong file `secrets.env` cùng thư mục (ngoài git, chmod 600) — người dùng tự điền.
- Biến: `<APP>_TEST_EMAIL`, `<APP>_TEST_PASSWORD`, `<APP>_TEST_OTP_NOTE` (`<APP>` = tên app viết HOA, '-' thành '_').
- Agent đọc secrets.env lúc chạy để điền đăng nhập/đăng ký, KHÔNG in mật khẩu ra report/chat.
- Nếu secrets.env trống: người dùng tự đăng nhập trong cửa sổ Chrome, hoặc bỏ qua bước cần đăng nhập (ghi BLOCKED).

## Xử lý popup
- Banner cookie: (ví dụ: bấm "Chỉ cần thiết" / "Reject all")
- Popup quảng cáo, đăng ký nhận tin: đóng bằng nút X
- (Popup khác)

## Lỗi đã biết, bỏ qua khi kiểm tra console/mạng
- (Ví dụ: lỗi 404 của favicon, script quảng cáo bị chặn)

## Điều cấm làm riêng với trang này
- (Ví dụ: không bấm "Đặt hàng", không gửi form liên hệ)

## Lưu ý khác
- (Trang tải chậm, cần VPN, có captcha, ...)
