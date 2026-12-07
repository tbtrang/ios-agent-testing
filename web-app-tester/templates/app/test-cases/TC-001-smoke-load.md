# TC-001: Smoke test: mở trang chủ

- Mức ưu tiên: High
- Điều kiện trước: Chrome đã mở, kích thước desktop (VIEWPORT)

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Mở BASE_URL, chờ trang tải xong (tối đa 15 giây) | Trang hiện nội dung, không trắng trang, không trang lỗi (404, 500, "This site can't be reached") |
| 2 | Đọc tiêu đề tab và nội dung chính | Tiêu đề tab không trống; thấy logo hoặc tên trang và nội dung chính |
| 3 | Chụp màn hình | Bố cục hiển thị bình thường, không vỡ giao diện, không chữ chồng lên nhau |
