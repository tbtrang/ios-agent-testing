# iOS Agent Testing

Skill cho **Claude Code** giúp AI agent tự setup, kết nối và kiểm thử **bất kỳ app iOS nào**, trên **iOS Simulator** hoặc **iPhone thật** (qua WebDriverAgent). Đổi app chỉ cần đổi tên. Có thêm skill test **web app trên Chrome** (xem bên dưới).

```
/ios-app-tester elfie            # chạy tất cả test case
/ios-app-tester elfie TC-002     # chỉ chạy 1 test case
/ios-app-tester my-bank setup    # chỉ setup và kết nối app mới
```

## Cài đặt

```bash
git clone https://github.com/tbtrang/ios-agent-testing.git ios-agent-testing
bash ios-agent-testing/ios-app-tester/install.sh
```

Mở phiên Claude Code mới và gõ `/ios-app-tester`.

Cập nhật sau khi `git pull`:

```bash
bash ios-agent-testing/ios-app-tester/install.sh --update
```

## Test web app trên Chrome: `web-app-tester`

Đưa 1 URL, agent tự setup Chrome qua **Playwright MCP**, chạy bộ smoke test có sẵn (mở trang, lỗi console/mạng, điều hướng, hiển thị mobile), viết `report.md` và `bugs.md` cùng định dạng với `ios-app-tester`.

```bash
bash ios-agent-testing/web-app-tester/install.sh
```

```
/web-app-tester https://staging.shop.vn   # tạo cấu hình từ URL và chạy smoke test
/web-app-tester shop TC-002               # chạy lại 1 test case
```

Người mới: làm theo [hướng dẫn từng bước (English)](web-app-tester/GUIDE.md). Tài liệu đầy đủ: [web-app-tester/README.md](web-app-tester/README.md)

## Skill đi kèm: đẩy kết quả lên BrowserStack

`browserstack-test-report` đọc `report.md` do `ios-app-tester` hoặc `web-app-tester` tạo ra và đưa lên **BrowserStack Test Management**: tự tạo folder và test case nếu chưa có, tạo Test Run, gửi kết quả PASS/FAIL/BLOCKED kèm ghi chú và bug. Screenshot chỉ được gửi khi bạn đồng ý (`--attach`).

```bash
bash ios-agent-testing/browserstack-test-report/install.sh
```

```
/browserstack-test-report vneid PR-12      # đẩy report mới nhất của app vneid vào project PR-12
```

Lần đầu, skill tạo file `~/.browserstack/credentials` để bạn tự điền Username và Access Key (lấy tại https://www.browserstack.com/accounts/profile/details). Key không bao giờ được đưa vào chat hay repo.

## Tài liệu

Hướng dẫn đầy đủ cho iOS (yêu cầu, các bước setup Simulator và iPhone thật, viết test case, quy tắc an toàn): [ios-app-tester/README.md](ios-app-tester/README.md)

## Tạo file zip để chia sẻ

```bash
ditto -c -k --norsrc --noextattr --keepParent ios-app-tester ios-app-tester.zip
```
