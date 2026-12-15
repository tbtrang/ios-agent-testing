# Kiến thức về app

Agent đọc file này trước mỗi lần test. Càng ghi rõ, agent test càng chính xác.

## App làm gì
- (Mô tả ngắn chức năng chính)

## Màn hình và điều hướng chính
- Tab bar: (ví dụ: Home, History, Profile)
- (Màn hình quan trọng và cách vào)

## Tài khoản test
- KHÔNG ghi mật khẩu ở đây. Tài khoản test để trong file `secrets.env` cùng thư mục (ngoài git, chmod 600) — người dùng tự điền.
- Biến: `<APP>_TEST_EMAIL`, `<APP>_TEST_PASSWORD`, `<APP>_TEST_OTP_NOTE` (`<APP>` = tên app viết HOA, '-' thành '_').
- Agent đọc secrets.env lúc chạy để điền đăng nhập/đăng ký, KHÔNG in mật khẩu ra report/chat.
- Đăng ký mới: để EMAIL trống → agent sinh `move78test+<app><random>@gmail.com` bằng gen-email.sh.
- Nếu secrets.env trống: người dùng tự đăng nhập trên thiết bị, hoặc bỏ qua bước cần đăng nhập (ghi BLOCKED).

## Xử lý popup
- Thông báo (Notifications): Allow / Don't Allow
- (Popup khác)

## Điều cấm làm riêng với app này
- (Ví dụ: không bấm "Delete account", không đổi quà)

## Lưu ý khác
- (Màn hình tải chậm, onboarding chỉ hiện lần đầu, ...)
