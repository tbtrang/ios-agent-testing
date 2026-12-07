# Hướng dẫn từng bước: smoke test một trang web trên Chrome

Dành cho người mới, chưa từng dùng skill. Làm lần lượt từ trên xuống, mất khoảng 15 phút cho lần đầu. Các lần sau chỉ cần làm **Bước 5**.

Ví dụ trong hướng dẫn dùng trang `https://staging.shop.vn`; thay bằng URL của bạn.

---

## Bước 0: Cần có sẵn

- Máy **Mac** (Linux cũng chạy được).
- **Claude Code** đã cài và đăng nhập. Kiểm tra: mở **Terminal**, gõ `claude --version`, thấy số phiên bản là được.
- **URL** trang cần test, và biết trang đó là staging/dev hay production.

## Bước 1: Cài Node.js và Google Chrome

Trong Terminal, gõ:

```bash
node --version
```

- Thấy dạng `v22.x.x` → đã có, sang bước tiếp.
- Báo `command not found` → tải bản **LTS** tại https://nodejs.org, mở file `.pkg`, bấm Continue → Install, nhập mật khẩu máy. Đóng Terminal, mở lại, gõ lại lệnh trên để kiểm tra.

**Google Chrome**: nếu máy chưa có, tải tại https://www.google.com/chrome.

## Bước 2: Tải bộ skill về máy

```bash
cd ~
git clone https://github.com/tbtrang/ios-agent-testing.git ios-agent-testing
```

Nếu đã tải từ trước, cập nhật bản mới:

```bash
cd ~/ios-agent-testing && git pull
```

## Bước 3: Cài skill vào Claude Code

```bash
bash ~/ios-agent-testing/web-app-tester/install.sh
```

Thấy `Đã cài skill vào ...` là xong. (Nếu báo "đã được cài", chạy lại với `--update` ở cuối.)

Muốn đẩy kết quả lên BrowserStack thì cài thêm:

```bash
bash ~/ios-agent-testing/browserstack-test-report/install.sh
```

## Bước 4: Tạo workspace và kết nối Chrome (chỉ làm lần đầu)

```bash
bash ~/.claude/skills/web-app-tester/scripts/init-workspace.sh
cd ~/web-tests
claude
```

- Claude Code mở trong thư mục `~/web-tests`. Nếu được hỏi có dùng MCP server **`playwright`** không: chọn **đồng ý** (Yes / Use this server).
- Kiểm tra: gõ `/mcp` trong Claude Code, thấy `playwright` ở trạng thái **connected** là được.

> Từ giờ, mỗi lần test web hãy mở Claude Code **trong thư mục `~/web-tests`** (`cd ~/web-tests && claude`).

## Bước 5: Chạy smoke test

Trong Claude Code, gõ:

```
/web-app-tester https://staging.shop.vn
```

Skill sẽ lần lượt:

1. Kiểm tra Node.js và Chrome.
2. Tạo cấu hình cho trang (tên app tự đặt theo tên miền, ví dụ `staging-shop-vn`) và báo môi trường đoán được.
3. **Nếu là production**: hỏi bạn xác nhận. Trả lời "đồng ý" để chạy.
4. Mở một cửa sổ Chrome và tự thao tác. **Đừng đóng cửa sổ này** trong lúc test.
5. Chạy 4 smoke test:

   | TC | Kiểm tra |
   |----|----------|
   | TC-001 | Mở trang chủ: tải được, không trắng trang, bố cục không vỡ |
   | TC-002 | Không có lỗi JavaScript, không có request lỗi 4xx/5xx |
   | TC-003 | Mở tối đa 3 link chính trong menu, nút Back hoạt động |
   | TC-004 | Hiển thị trên điện thoại: không cuộn ngang, menu mở được |

6. Kết thúc bằng tóm tắt PASS/FAIL/BLOCKED và đường dẫn report.

Claude Code có thể hỏi quyền chạy lệnh (`bash ...`) hoặc dùng tool trình duyệt: chọn **Yes** (hoặc "Yes, and don't ask again" cho các lần sau).

**Trang cần đăng nhập?** Khi skill dừng ở trang đăng nhập, bạn **tự đăng nhập** trong cửa sổ Chrome đó, rồi gõ "xong" trong Claude Code. Đừng gửi mật khẩu vào chat. Chrome nhớ phiên đăng nhập cho các lần sau.

## Bước 6: Xem kết quả

```bash
open ~/web-tests/reports/
```

Mở thư mục tên trang → thư mục theo thời gian chạy. Bên trong có:

- `report.md`: bảng kết quả từng test case.
- `bugs.md`: mô tả lỗi (chỉ có khi có lỗi).
- Các ảnh `TC-001_step3.png`...: **xem ảnh trước khi báo bug**, vì AI có thể kết luận sai.

## Bước 7 (tuỳ chọn): Đưa kết quả lên BrowserStack

```
/browserstack-test-report staging-shop-vn
```

Skill hướng dẫn tạo file tài khoản BrowserStack, chọn project và chạy thử trước khi gửi thật.

---

## Các lần sau

```bash
cd ~/web-tests && claude
```

```
/web-app-tester staging-shop-vn            # chạy lại toàn bộ test của trang đã tạo
/web-app-tester staging-shop-vn TC-002     # chạy 1 test case
/web-app-tester https://trang-khac.vn      # test trang mới
```

## Thêm test case của riêng bạn

Cách dễ nhất: nói với Claude, ví dụ "viết thêm test case tìm kiếm sản phẩm cho staging-shop-vn". Hoặc tự tạo file trong `~/web-tests/apps/<tên-app>/test-cases/`, ví dụ `TC-005-tim-kiem.md`:

```markdown
# TC-005: Tìm kiếm sản phẩm
- Mức ưu tiên: High
- Điều kiện trước: đang ở trang chủ

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Gõ "áo" vào ô tìm kiếm, bấm Enter | Thấy danh sách kết quả có chữ "áo" |
```

Ghi kiến thức về trang (banner cookie, lỗi đã biết, điều cấm làm) vào `~/web-tests/apps/<tên-app>/notes.md` để lần sau test chính xác hơn.

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|------------|------------|
| Gõ `/web-app-tester` không thấy skill | Chưa làm Bước 3, hoặc chưa mở phiên Claude Code mới sau khi cài |
| Claude nói không có tool Playwright | Chưa mở Claude Code trong `~/web-tests`, hoặc chưa đồng ý server `playwright`. Làm lại Bước 4, gõ `/mcp` để kiểm tra |
| `[THIẾU] Node.js` hoặc `[THIẾU] Google Chrome` | Làm lại Bước 1, đóng và mở lại Terminal |
| `CẢNH BÁO: không kết nối được ...` | Trang cần VPN hoặc mạng nội bộ: bật VPN rồi chạy lại |
| Chrome không mở / báo profile đang dùng | Đóng các cửa sổ Chrome do lần test trước mở, chạy lại |
| Kết quả BLOCKED | Thường do cần đăng nhập, captcha, hoặc cần bạn xác nhận. Đọc ghi chú trong `report.md` |

## Nhớ giữ an toàn

- Không đưa mật khẩu vào chat, vào URL, hay vào file nào.
- Thư mục `~/web-tests/.browser-profile` chứa phiên đăng nhập: **không chia sẻ**.
- Ảnh chụp có thể chứa dữ liệu cá nhân nếu đã đăng nhập: không gửi ra ngoài.
