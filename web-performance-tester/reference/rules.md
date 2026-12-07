# Quy tắc đo hiệu năng (bắt buộc)

## Phạm vi: chỉ đo như một người dùng

Được làm: tải trang chính vài lần bằng script (đo TTFB, nén, HTTP, chuyển hướng); tải trang bằng Chrome để đo Core Web Vitals, dung lượng, ảnh; kiểm tra header cache của vài tài nguyên tĩnh; mở trang ở kích thước mobile.

Không làm, kể cả khi người dùng yêu cầu:
- **Tạo tải (load test / stress test):** gửi nhiều request đồng thời, dùng k6/autocannon/ab/JMeter để đo sức chịu tải. Việc này có thể làm chậm hoặc sập trang, và trên hệ thống không phải của mình là tấn công từ chối dịch vụ. Người dùng cần đo sức chịu tải → chỉ trên hệ thống họ sở hữu, môi trường staging, có kế hoạch rõ ràng, và dùng công cụ load test chuyên dụng — skill này không làm.
- Gửi form, đăng nhập, bấm nút ghi dữ liệu, thử tấn công.
- Tải lại trang liên tục: tổng số lần tải (script + Chrome) không quá ~10 cho một lần chạy.

Script `probe.py` gửi 4 lần đo TTFB cộng vài request header — đây là mức của một người dùng bình thường, an toàn trên production.

## Ngưỡng (theo Google web.dev)

| Chỉ số | Tốt | Cần cải thiện | Kém |
|---|---|---|---|
| TTFB | ≤ 0,8 s | ≤ 1,8 s | > 1,8 s |
| FCP (First Contentful Paint) | ≤ 1,8 s | ≤ 3,0 s | > 3,0 s |
| LCP (Largest Contentful Paint) | ≤ 2,5 s | ≤ 4,0 s | > 4,0 s |
| CLS (Cumulative Layout Shift) | ≤ 0,1 | ≤ 0,25 | > 0,25 |
| TBT (Total Blocking Time, proxy cho INP) | ≤ 200 ms | ≤ 600 ms | > 600 ms |

Dung lượng và request (không có ngưỡng chính thức, dùng làm mốc tham khảo — trung vị web khoảng 2,3 MB):
- Dung lượng trang: > 4 MB → Minor, > 8 MB → Major (cân nhắc loại trang; trang có video nền sẽ nặng).
- Số request: > 100 → Minor.

## Xếp PASS/FAIL và Severity

- **PASS**: chỉ số ở mức "tốt", hoặc không có phát hiện từ Minor trở lên.
- **FAIL**: có phát hiện Minor/Major/Critical.
- **BLOCKED**: không đo được (không tải được trang, thiếu Chrome, mục không áp dụng).

| Severity | Khi nào |
|---|---|
| Major | Chỉ số CWV ở mức "kém" (LCP > 4 s, CLS > 0,25, TBT > 600 ms, TTFB > 1,8 s); dung lượng > 8 MB |
| Minor | Chỉ số ở mức "cần cải thiện"; không nén text; HTTP/1.1; không cache tài nguyên tĩnh; ảnh quá khổ hoặc định dạng cũ chiếm phần nặng; script chặn hiển thị; dung lượng > 4 MB; > 100 request |
| Trivial | Khuyến nghị nhỏ: thiếu lazy-load ảnh dưới màn hình đầu, thiếu preconnect, chuyển hướng tạm thời |

Severity điều chỉnh theo bối cảnh, ghi lý do. Ví dụ: LCP 4,5 s trên trang bán hàng (khách bỏ đi) nặng hơn trên trang tài liệu nội bộ.

**Số liệu một lần đo có nhiễu.** TTFB, LCP, TBT thay đổi giữa các lần tải. Nếu một chỉ số sát ranh giới mức, đo lại một lần nữa trong context sạch rồi lấy giá trị đại diện; ghi "đo 1 lần, có thể dao động" vào ghi chú. Đây là số liệu phòng thí nghiệm trên máy chạy test, không phải trải nghiệm người dùng thật — để có số thật, nêu https://pagespeed.web.dev/ (có cả dữ liệu người dùng thực CrUX nếu trang đủ lượt truy cập).

## Mẫu `report.md`

Giữ đúng định dạng để `browserstack-test-report` đọc được. Mã test case là `TC-PERF01` đến `TC-PERF13`.

```markdown
# Test Report: <APP>
- Thời gian: <...>
- Thiết bị: <OS>, <BROWSER>, script probe.py (Python <phiên bản>)
- Môi trường: <ENVIRONMENT>
- Bản build: <BASE_URL> (URL cuối: <FINAL_URL>)
- Nguồn: web-performance-tester
- Loại kiểm tra: đo tốc độ trang (thụ động, <N> lần tải; số đo trên máy test, không phải người dùng thật)

## Tổng kết
| Tổng | PASS | FAIL | BLOCKED |
|------|------|------|---------|

Chỉ số chính (desktop): TTFB <...> ms, FCP <...> ms, LCP <...> ms, CLS <...>, TBT <...> ms. Dung lượng <...> MB, <...> request.

## Chi tiết
| TC ID | Tên | Kết quả | Ghi chú | Screenshot |
|-------|-----|---------|---------|------------|
| TC-PERF01 | TTFB | ... | <số đo> | - |
...
| TC-PERF13 | Hiển thị và đo trên mobile | ... | ... | TC-PERF13_mobile.png |

## Việc nên làm trước
1. ...
2. ...
3. ...
```

Tên các TC: 01 TTFB · 02 Nén nội dung (gzip/brotli) · 03 Cache tài nguyên tĩnh · 04 Giao thức HTTP/2 hoặc HTTP/3 · 05 Chuyển hướng dư thừa · 06 Dung lượng trang và số request · 07 Ảnh chưa tối ưu · 08 FCP · 09 LCP · 10 CLS · 11 TBT (chặn luồng chính) · 12 Tài nguyên chặn hiển thị · 13 Hiển thị và đo trên mobile.

## Mẫu `bugs.md`

Mỗi phát hiện từ Minor trở lên là một mục. Gộp các điểm cùng gốc (ví dụ nhiều tài nguyên không nén ở cùng máy chủ) thành một.

```markdown
### PERF-<số>: [Hiệu năng] Mô tả ngắn
- Severity: Major / Minor
- Test case: TC-PERFxx
- URL:
- Số đo: <chỉ số thực tế so với ngưỡng>
- Ảnh hưởng: <người dùng cảm nhận gì, 1–2 câu>
- Cách sửa: <việc cụ thể: bật brotli ở nginx, thêm defer, đặt width/height cho ảnh, dùng WebP, preload ảnh LCP...>
- Tham khảo: <link web.dev tương ứng>
- Screenshot:
```

Ví dụ phần "Cách sửa" cho LCP cao do ảnh hero: đặt `fetchpriority="high"` và `preload` cho ảnh LCP, phục vụ ảnh đúng kích thước khung và dạng WebP/AVIF, bỏ script chặn hiển thị phía trên nó.
