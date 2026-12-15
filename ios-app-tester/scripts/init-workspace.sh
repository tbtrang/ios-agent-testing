#!/bin/bash
# Tạo workspace chứa cấu hình app, test case và report. Chạy lại an toàn.
set -euo pipefail
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
WS="${IOS_TEST_HOME:-$HOME/ios-tests}"

mkdir -p "$WS/apps" "$WS/reports"

if [ ! -d "$WS/apps/_template" ]; then
  cp -R "$SKILL/templates/app" "$WS/apps/_template"
  echo "Đã tạo mẫu app: $WS/apps/_template"
fi

if [ ! -f "$WS/secrets.env.example" ]; then
  cat > "$WS/secrets.env.example" <<'SEC'
# MẪU tài khoản test. Đổi tên thành secrets.env (bỏ .example) để dùng cấu hình CHUNG.
#
# Cấu hình chung (tùy chọn) — dùng cho mẫu sinh email đăng ký move78test+<app><random>@gmail.com:
#   TEST_EMAIL_BASE=move78test@gmail.com
#   TEST_PASSWORD_DEFAULT=
#
# Mỗi app còn có file riêng apps/<app>/secrets.env (new-app.sh tự tạo) để đăng nhập lại
# bằng tài khoản cố định — biến: <APP>_TEST_EMAIL, <APP>_TEST_PASSWORD, <APP>_TEST_OTP_NOTE
# (<APP> = tên app viết HOA, '-' -> '_').
#
# Tự điền giá trị, KHÔNG gõ mật khẩu vào chat, KHÔNG commit. Agent đọc lúc chạy, không in mật khẩu
# ra report/chat. Apple/Google SSO và OTP/2FA agent không tự làm được. Production: vẫn hỏi xác nhận.
SEC
  echo "Đã tạo $WS/secrets.env.example (hướng dẫn tài khoản test)"
fi

if [ ! -f "$WS/.mcp.json" ]; then
  cp "$SKILL/templates/mcp.json" "$WS/.mcp.json"
  echo "Đã tạo $WS/.mcp.json (kết nối mobile-mcp)"
fi

echo "WORKSPACE=$WS"
echo "Các app hiện có:"
ls "$WS/apps" | grep -v '^_template$' | sed 's/^/  - /' || echo "  (chưa có)"
