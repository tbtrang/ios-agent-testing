#!/bin/bash
# Tạo cấu hình cho một trang web cần test.
#   new-app.sh <url>              (tên app tự đặt theo tên miền, ví dụ shop.example.com -> shop-example-com)
#   new-app.sh <ten-app> <url>
# Nếu app đã có với cùng URL: in APP_EXISTS và thoát 0 (an toàn khi chạy lại).
set -euo pipefail
WS="${WEB_TEST_HOME:-$HOME/web-tests}"

if [ $# -ge 2 ]; then NAME="$1"; URL="$2"; else NAME=""; URL="${1:-}"; fi
case "$URL" in http://*|https://*) ;; "") echo "LỖI: cần URL, ví dụ: new-app.sh https://example.com"; exit 1 ;;
  *) URL="https://$URL" ;; esac

HOSTPORT="$(printf '%s' "$URL" | sed -E 's#^https?://##; s#[/?#].*$##; s#^[^@]*@##')"
HOST="$(printf '%s' "$HOSTPORT" | sed -E 's#:[0-9]+$##' | tr 'A-Z' 'a-z')"
[ -n "$HOST" ] || { echo "LỖI: URL không hợp lệ: $URL"; exit 1; }
if printf '%s' "$URL" | grep -q -E '^https?://[^/]*@'; then
  echo "LỖI: không đưa tên đăng nhập/mật khẩu vào URL. Dùng URL không có phần user:pass@."; exit 1
fi

if [ -z "$NAME" ]; then
  NAME="$(printf '%s' "$HOST" | sed -E 's/^www\.//; s/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')"
fi
if ! [[ "$NAME" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "LỖI: tên app chỉ gồm chữ thường, số, dấu gạch ngang (ví dụ: shop, my-bank-web)"; exit 1
fi
[ -d "$WS/apps/_template" ] || { echo "LỖI: chưa có workspace, chạy init-workspace.sh trước"; exit 1; }

if [ -e "$WS/apps/$NAME" ]; then
  OLD="$(sed -n 's/^BASE_URL="\(.*\)"$/\1/p' "$WS/apps/$NAME/app.conf" 2>/dev/null || true)"
  if [ "$OLD" = "$URL" ]; then echo "APP_EXISTS"; echo "APP=$NAME"; echo "APP_DIR=$WS/apps/$NAME"; exit 0; fi
  echo "LỖI: $WS/apps/$NAME đã tồn tại với URL khác ($OLD). Đặt tên khác: new-app.sh <ten-app> $URL"; exit 1
fi

# Đoán môi trường từ tên miền. Không chắc thì coi là production (an toàn hơn).
ENVIRONMENT="production"
if [[ "$HOST" =~ ^(localhost|127\.|0\.0\.0\.0|10\.|192\.168\.)|\.local$|\.test$ ]]; then ENVIRONMENT="dev"
elif [[ "$HOST" =~ (^|[.-])(staging|stg|stage|uat|qa|test|sandbox|preprod|dev)([.-]|[0-9]|$) ]]; then ENVIRONMENT="staging"; fi

cp -R "$WS/apps/_template" "$WS/apps/$NAME"
cat > "$WS/apps/$NAME/app.conf" <<CONF
# Cấu hình trang web "$NAME". Chỉ cần sửa file này để đổi trang.
APP_NAME="$NAME"
# Trang bắt đầu test (không chứa tên đăng nhập/mật khẩu)
BASE_URL="$URL"
# staging | dev | production
ENVIRONMENT="$ENVIRONMENT"
# Kích thước cửa sổ trình duyệt khi test desktop (rộng x cao, pixel CSS)
VIEWPORT="1440x900"
# Kích thước dùng cho test hiển thị trên điện thoại
MOBILE_VIEWPORT="390x844"
# Các tên miền được phép mở khi test (cách nhau bởi dấu cách). Để trống = chỉ tên miền của BASE_URL.
ALLOWED_HOSTS=""
CONF

# Tài khoản test: file secrets.env riêng cho app này (nằm trong workspace, ngoài git, chmod 600).
# Người dùng tự điền; agent đọc lúc chạy, KHÔNG in mật khẩu ra report/chat.
PREFIX="$(printf '%s' "$NAME" | tr 'a-z-' 'A-Z_' | tr -cd 'A-Z0-9_')"
SECRETS="$WS/apps/$NAME/secrets.env"
rm -f "$WS/apps/$NAME/secrets.env.example"   # bỏ file mẫu thừa nếu lỡ copy từ template
if [ ! -f "$SECRETS" ]; then
  cat > "$SECRETS" <<SEC
# Tài khoản TEST cho "$NAME". Tự điền giá trị, KHÔNG gõ mật khẩu vào chat, KHÔNG commit.
# Agent đọc file này lúc chạy để điền đăng nhập/đăng ký; không in mật khẩu ra report/chat.
# Chỉ dùng tài khoản test + dữ liệu giả. Google/Apple SSO và OTP/2FA agent không tự làm được.
#
# ĐĂNG NHẬP lại tài khoản đã có: điền EMAIL + PASSWORD cố định bên dưới.
# ĐĂNG KÝ mới mỗi lần: để EMAIL trống — agent sinh move78test+<app><random>@gmail.com
#   bằng gen-email.sh (dùng TEST_EMAIL_BASE ở $WS/secrets.env), mật khẩu lấy PASSWORD
#   bên dưới hoặc TEST_PASSWORD_DEFAULT ở $WS/secrets.env.
${PREFIX}_TEST_EMAIL=
${PREFIX}_TEST_PASSWORD=
${PREFIX}_TEST_OTP_NOTE=
SEC
  chmod 600 "$SECRETS"
fi

echo "APP=$NAME"
echo "APP_DIR=$WS/apps/$NAME"
echo "SECRETS_FILE=$SECRETS"
echo "SECRETS_PREFIX=$PREFIX"
echo "BASE_URL=$URL"
echo "ENVIRONMENT=$ENVIRONMENT"
if [ "$ENVIRONMENT" = production ]; then
  echo "LƯU Ý: tên miền không giống staging/dev nên ENVIRONMENT đã đặt = production; agent sẽ hỏi xác nhận trước mỗi lần chạy."
fi
