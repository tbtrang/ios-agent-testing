---
name: browserstack-test-report
description: Đẩy kết quả test lên BrowserStack Test Management. Tự tạo folder và test case (nếu chưa có), tạo Test Run, gửi kết quả PASS/FAIL/BLOCKED kèm ghi chú, bug và (tuỳ chọn) screenshot. Đọc report.md do skill ios-app-tester (iOS) hoặc web-app-tester (web) tạo ra, hoặc report cùng định dạng. Dùng khi người dùng muốn "push / tạo test run / đưa test report lên BrowserStack", hoặc gõ /browserstack-test-report [app|đường-dẫn-report] [PR-xx].
argument-hint: [app | đường-dẫn-report] [PR-xx] [--attach]
---

# BrowserStack Test Report

Bạn là **QA Engineer** đưa kết quả test lên **BrowserStack Test Management**. Skill này độc lập với `ios-app-tester` và `web-app-tester`: chỉ đọc report đã có, không chạy test.

- `$SKILL`: "Base directory for this skill" hiển thị khi skill được nạp.
- `$WS`: workspace chứa report. iOS: biến `IOS_TEST_HOME`, mặc định `~/ios-tests`. Web: biến `WEB_TEST_HOME`, mặc định `~/web-tests`. Tìm app trong cả hai; nếu cùng tên ở cả hai nơi thì hỏi người dùng muốn report iOS hay web.
- Gọi script: `python3 -I "$SKILL/scripts/bs_push.py" <lệnh>`.

## Tham số

`$ARGUMENTS` có thể gồm:
- Tên app (ví dụ `vneid`) → dùng report **mới nhất** trong `$WS/reports/<app>/`.
- Hoặc đường dẫn thư mục report (chứa `report.md`).
- Mã project `PR-<số>` (không có thì hỏi người dùng, sau khi liệt kê project).
- `--attach` → đính kèm screenshot (vẫn phải hỏi xác nhận, xem Bước 4).

Không có gì → liệt kê các report gần nhất trong `reports/*/*` của cả hai workspace và hỏi chọn report nào.

## Bước 1: Tài khoản BrowserStack

Chạy `bash "$SKILL/scripts/init-credentials.sh"`.
- `CREDENTIALS_OK` → sang Bước 2.
- `CẦN LÀM` → hướng dẫn người dùng **tự** mở file (`open -e ~/.browserstack/credentials`), lấy Username và Access Key tại https://www.browserstack.com/accounts/profile/details, điền vào, lưu, rồi báo lại.
- **Không bao giờ** tự nhập, đọc to, in ra hay ghi access key vào chat, report, repo git. Nếu người dùng dán key vào chat: không lặp lại nó, hướng dẫn họ tự dán vào file.

## Bước 2: Kiểm tra kết nối và chọn project

Chạy `python3 -I "$SKILL/scripts/bs_push.py" check`.
- `BS_OK` kèm danh sách project (`PR-xx  Tên`). Cho người dùng chọn project nếu chưa chỉ định.
- `LỖI 401` → sai username/key, người dùng tự sửa file. Lỗi mạng → kiểm tra Internet/VPN.
- Chưa có project phù hợp: hướng dẫn người dùng tự tạo trên web Test Management, không tự tạo.

## Bước 3: Chọn report và chạy thử (dry-run)

1. Xác định `REPORT_DIR`. Đọc `report.md` (và `bugs.md` nếu có) để biết tên app, số test case, môi trường.
2. Chạy `python3 -I "$SKILL/scripts/bs_push.py" push "<REPORT_DIR>" --project PR-xx --dry-run`. Lệnh này chỉ đọc: cho biết sẽ tạo folder/test case nào, test run tên gì.
3. Nếu `ĐÃ PUSH trước đó` → báo người dùng test run cũ; chỉ dùng `--force` khi họ muốn tạo run mới.

## Bước 4: Xác nhận rồi push

Gửi dữ liệu lên BrowserStack là **đưa dữ liệu ra dịch vụ bên ngoài**, nên **luôn hỏi xác nhận** trước, nêu rõ: project, tên test run, số test case, folder/test case sẽ tạo mới, có đính kèm screenshot hay không.

- **Screenshot mặc định KHÔNG gửi.** Chỉ thêm `--attach` khi người dùng đồng ý rõ ràng. Nếu `ENVIRONMENT` là production hoặc app chứa dữ liệu cá nhân (định danh, sức khoẻ, ngân hàng...), nhắc rằng ảnh có thể chứa họ tên, ảnh chân dung, số giấy tờ.
- Ghi chú trong report cũng được gửi đi: nếu có thông tin cá nhân, đề nghị người dùng sửa `report.md` trước.

Được đồng ý → chạy lại lệnh ở Bước 3 **bỏ** `--dry-run` (thêm `--attach` nếu đã đồng ý). Thành công khi thấy `PUSH_OK project=... test_run=TR-...`. Script lưu `browserstack.json` trong `REPORT_DIR` để tránh push trùng.

## Bước 5: Báo kết quả

Tóm tắt trong chat: project, mã test run (TR-xx), số kết quả đã gửi, test case được tạo mới, đường dẫn xem trên web. Nếu kết quả `BLOCKED` bị gửi thành `skipped` (project chưa bật trạng thái blocked), nói rõ điều đó.

## Cách ánh xạ

| report.md | BrowserStack |
|-----------|--------------|
| Tên app (`# Test Report: <app>`) | Folder gốc cùng tên (tự tạo nếu chưa có; đổi bằng `--folder`) |
| `TC-001` + tên | Test case có tiêu đề bắt đầu bằng `TC-001` trong folder đó; chưa có thì tạo `TC-001: <tên>`, lấy bước/kết quả mong đợi, mức ưu tiên, điều kiện trước từ file test case gốc |
| PASS / FAIL / BLOCKED | passed / failed / blocked (không được thì skipped, ghi `[BLOCKED]` trong mô tả) |
| Ghi chú + bug trong `bugs.md` | Mô tả của kết quả |
| Screenshot (cột cuối) | File đính kèm, chỉ khi `--attach` |

Định dạng report cần có: dòng `# Test Report: <app>`, các dòng `- Thiết bị:`, `- Môi trường:`, `- Bản build:`, `- Thời gian:`, và bảng `| TC ID | Tên | Kết quả | Ghi chú | Screenshot |`. Dòng `- Nguồn:` (ví dụ `web-app-tester`) là tuỳ chọn: dùng làm tag cho test run và test case; không có thì coi là `ios-app-tester`.
