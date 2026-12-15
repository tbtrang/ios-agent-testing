# Quy tắc kiểm thử (bắt buộc)

## Điều khiển thiết bị

**iPhone thật** (`DEVICE_TYPE=real`): dùng `bash "$SKILL/scripts/wda.sh" <lệnh>`. Tọa độ tính bằng **point** (`wda.sh size`), không phải pixel ảnh chụp (ảnh thường gấp 2–3 lần).

| Việc | Lệnh |
|------|------|
| Xem phần tử trên màn hình (loại, tọa độ, label) | `wda.sh elements` |
| Chụp màn hình | `wda.sh screenshot "$REPORT_DIR/TC-001_step2.png"` rồi đọc ảnh |
| Chạm theo chữ (ưu tiên) | `wda.sh tap-label "Log in"` |
| Chạm theo tọa độ (tâm phần tử: x + w/2, y + h/2) | `wda.sh tap 195 600` |
| Gõ chữ (chạm vào ô trước) | `wda.sh type "abc"` |
| Vuốt / cuộn xuống | `wda.sh swipe 195 650 195 250` |
| Popup hệ thống | `wda.sh alert`, `wda.sh alert-accept`, `wda.sh alert-dismiss` |
| Trạng thái app (4 = foreground) | `wda.sh state <BUNDLE_ID>` |
| Về Home / mở lại / tắt / mở lại từ đầu | `wda.sh home`, `wda.sh activate <id>`, `wda.sh terminate <id>`, `wda.sh launch <id>` |

**Simulator**: dùng tool MCP `mobile` (mobile-mcp) hoặc tool iOS Simulator tích hợp; mở lại app bằng `xcrun simctl launch <UDID> <BUNDLE_ID>`.

## Cách thực hiện mỗi bước

1. Xem màn hình hiện tại: ưu tiên danh sách phần tử / accessibility, dùng ảnh chụp khi cần.
2. Thực hiện **đúng một** thao tác.
3. Kiểm tra lại màn hình và so với kết quả mong đợi của bước.

## Kết luận

- **Bằng chứng trước, kết luận sau.** Chỉ ghi PASS khi thấy trên màn hình đúng nội dung mong đợi. Không thấy thì ghi FAIL hoặc BLOCKED, không đoán.
- **PASS**: đúng kết quả mong đợi. **FAIL**: app chạy nhưng sai kết quả. **BLOCKED**: không thực hiện được bước (thiếu dữ liệu, phải chờ người dùng, lỗi môi trường).
- Chụp màn hình ở **bước kiểm tra kết quả** và **khi lỗi**, lưu vào `REPORT_DIR` với tên dạng `TC-001_step3.png`.

## Khi gặp sự cố

- Bước thất bại: thử lại tối đa **1 lần** (app có thể tải chậm), sau đó ghi FAIL và chuyển sang test case kế tiếp. Không tự sửa test case.
- Không tìm thấy phần tử: vuốt tìm tối đa 3 lần rồi mới kết luận.
- Popup hệ thống (thông báo, vị trí, Health...): làm theo `notes.md`; nếu không có hướng dẫn thì chọn **Don't Allow / Not Now** và ghi chú lại.
- App crash hoặc treo: chụp màn hình, ghi bug Severity **Critical**, mở lại app (Simulator: `xcrun simctl launch <UDID> <BUNDLE_ID>`; iPhone thật: `wda.sh launch <BUNDLE_ID>`), tiếp tục test case kế tiếp.
- iPhone thật mất kết nối WDA (`WDA chưa chạy`): chạy lại `start-wda.sh` rồi `wda.sh launch <BUNDLE_ID>`, ghi chú trong report.

## Đăng nhập và tài khoản test (secrets.env)

Mỗi app có file `secrets.env` trong thư mục của nó (`$WS/apps/<app>/secrets.env`, ngoài git, chmod 600). `prepare.sh` in ra `SECRETS_FILE`, `SECRETS_PREFIX` và `HAS_CREDENTIALS=yes/no` (chỉ báo có hay không, không in giá trị).

- Khi test case cần đăng nhập/đăng ký và `HAS_CREDENTIALS=yes`: đọc giá trị từ secrets.env để điền, **không** in mật khẩu ra chat/report/screenshot.
- Đăng ký mới: sinh email bằng `bash "$SKILL/scripts/gen-email.sh" <app>` → `move78test+<app><random>@gmail.com` (mọi địa chỉ về cùng hộp thư, không cần tạo Gmail mới). Mật khẩu: `<APP>_TEST_PASSWORD`, nếu trống thì `TEST_PASSWORD_DEFAULT` ở `$WS/secrets.env`.
- `HAS_CREDENTIALS=no`: không bịa tài khoản. Nhờ người dùng tự đăng nhập trên thiết bị, hoặc ghi BLOCKED.
- **Apple/Google SSO và OTP/2FA:** agent không tự làm được — dừng, nhờ người dùng, hoặc BLOCKED.

## Tuyệt đối không làm

- Không chạy test khi `ENVIRONMENT="production"` nếu người dùng chưa xác nhận trong chat cho **lần chạy này**.
- **Không tự nhập mã OTP hay tạo tài khoản trên production** nếu người dùng chưa đồng ý cho bước đó trong chat. Mật khẩu từ `secrets.env` chỉ dùng để điền vào ô đăng nhập; không đọc lại, không ghi vào report, chat, file.
- Trên staging/dev: chỉ dùng tài khoản test trong `secrets.env` (hoặc `notes.md` chỉ tới). Không lặp lại mật khẩu trong report hay chat.
- Không mua hàng, không thanh toán, không đổi điểm/quà thật, không gửi tin nhắn cho người thật.
- Không nhập dữ liệu cá nhân hay sức khỏe thật; chỉ dùng dữ liệu giả.
- **Trên tài khoản production / iPhone cá nhân:** không bấm nút nào ghi dữ liệu vào tài khoản (lưu, gửi, xác nhận, ghi nhận chỉ số...) trừ khi người dùng đồng ý cho bước đó trong chat. Gặp popup như vậy: chụp màn hình, ghi chú, dừng hỏi người dùng hoặc ghi BLOCKED.
- Không xóa tài khoản, không đổi cài đặt bảo mật trừ khi test case yêu cầu rõ ràng.

## Mẫu `report.md`

```markdown
# Test Report: <APP_NAME>
- Thời gian: <...>
- Thiết bị: <DEVICE>, iOS <phiên bản>
- Môi trường: <ENVIRONMENT>
- Bản build: <APP_PATH hoặc "đã cài sẵn">, version <nếu đọc được>

## Tổng kết
| Tổng | PASS | FAIL | BLOCKED |
|------|------|------|---------|

## Chi tiết
| TC ID | Tên | Kết quả | Ghi chú | Screenshot |
|-------|-----|---------|---------|------------|
```

## Mẫu `bugs.md`

```markdown
### BUG-<số>: [Màn hình] Hành vi sai, ngắn gọn
- Severity: Critical / Major / Minor / Trivial
- Test case: TC-xxx
- Thiết bị / iOS / Môi trường:
- Các bước tái hiện:
  1. ...
- Kết quả mong đợi:
- Kết quả thực tế:
- Screenshot:
```
