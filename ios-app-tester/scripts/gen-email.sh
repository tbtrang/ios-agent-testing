#!/bin/bash
# Sinh một email test theo mẫu Gmail "+" alias để ĐĂNG KÝ tài khoản mới:
#   <local>+<app><random>@<domain>     ví dụ: move78test+elfie48213@gmail.com
# Tất cả về cùng một hộp thư (phần sau dấu + bị Gmail bỏ qua), nên không cần tạo Gmail mới.
#
# Dùng: gen-email.sh <app>
# Email gốc mặc định: move78test@gmail.com. Đổi bằng cách đặt TEST_EMAIL_BASE trong $WS/secrets.env.
set -euo pipefail
WS="${IOS_TEST_HOME:-$HOME/ios-tests}"

APP="$(printf '%s' "${1:-test}" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9')"
[ -n "$APP" ] || APP="test"

BASE="move78test@gmail.com"
if [ -f "$WS/secrets.env" ]; then
  v="$(sed -n 's/^TEST_EMAIL_BASE=//p' "$WS/secrets.env" | head -1)"
  [ -n "$v" ] && BASE="$v"
fi

case "$BASE" in *@*) ;; *) echo "LỖI: TEST_EMAIL_BASE không hợp lệ: $BASE"; exit 1 ;; esac
LOCAL="${BASE%@*}"; DOMAIN="${BASE#*@}"
LOCAL="${LOCAL%%+*}"          # bỏ phần +... nếu base đã có
RAND=$(( (RANDOM * 32768 + RANDOM) % 900000 + 100000 ))

echo "${LOCAL}+${APP}${RAND}@${DOMAIN}"
