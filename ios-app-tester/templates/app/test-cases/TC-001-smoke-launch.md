# TC-001: Smoke test: mở app

- Mức ưu tiên: High
- Điều kiện trước: app vừa được mở bởi prepare.sh

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Chờ app tải xong (tối đa 10 giây) | App không crash, không màn hình trắng |
| 2 | Chụp màn hình | Thấy màn hình đầu tiên của app (onboarding, đăng nhập hoặc trang chủ) |
| 3 | Đưa app xuống nền (về Home) rồi mở lại | App mở lại đúng màn hình trước đó, không crash |
