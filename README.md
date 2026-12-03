# iOS Agent Testing

Skill cho **Claude Code** giúp AI agent tự setup, kết nối và kiểm thử **bất kỳ app iOS nào**, trên **iOS Simulator** hoặc **iPhone thật** (qua WebDriverAgent). Đổi app chỉ cần đổi tên.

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

## Tài liệu

Hướng dẫn đầy đủ (yêu cầu, các bước setup Simulator và iPhone thật, viết test case, quy tắc an toàn): [ios-app-tester/README.md](ios-app-tester/README.md)

## Tạo file zip để chia sẻ

```bash
ditto -c -k --norsrc --noextattr --keepParent ios-app-tester ios-app-tester.zip
```
