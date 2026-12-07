# TC-002: Smoke test: lỗi console và mạng

- Mức ưu tiên: High
- Điều kiện trước: vừa chạy xong TC-001 (đang ở trang chủ)

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Đọc console của trang (mức error) | Không có lỗi JavaScript (bỏ qua các lỗi đã ghi trong notes.md) |
| 2 | Đọc danh sách request mạng | Không có request tới tên miền của trang bị lỗi 4xx/5xx hoặc thất bại (bỏ qua các lỗi đã ghi trong notes.md) |
