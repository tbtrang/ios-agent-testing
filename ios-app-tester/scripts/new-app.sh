#!/bin/bash
# Tạo cấu hình cho app mới.
#   Simulator:   new-app.sh <ten-app> [duong-dan-ban-build.app] [bundle-id]
#   iPhone thật: new-app.sh <ten-app> --real <bundle-id | tên app trên iPhone>
# Với .app: Bundle ID và tên app đọc tự động từ Info.plist.
# Với --real: tìm app đã cài trên iPhone theo tên hoặc Bundle ID.
set -euo pipefail
WS="${IOS_TEST_HOME:-$HOME/ios-tests}"
PB=/usr/libexec/PlistBuddy
DIR="$(cd "$(dirname "$0")" && pwd)"

NAME="${1:-}"
if ! [[ "$NAME" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "LỖI: tên app chỉ gồm chữ thường, số, dấu gạch ngang (ví dụ: elfie, my-bank)"; exit 1
fi
[ -d "$WS/apps/_template" ] || { echo "LỖI: chưa có workspace, chạy init-workspace.sh trước"; exit 1; }
[ -e "$WS/apps/$NAME" ] && { echo "LỖI: $WS/apps/$NAME đã tồn tại"; exit 1; }

DEVICE_TYPE="simulator"; APP_NAME="$NAME"; APP_PATH=""; BUNDLE_ID=""; DEVICE=""; VERSION=""

if [ "${2:-}" = "--real" ]; then
  DEVICE_TYPE="real"
  Q="${3:-}"; [ -n "$Q" ] || { echo "LỖI: cần Bundle ID hoặc tên app sau --real"; exit 1; }
  LIST="$(bash "$DIR/wda.sh" apps 2>/dev/null | sed 1d || true)"
  [ -n "$LIST" ] || { echo "LỖI: không đọc được danh sách app. iPhone đã cắm và Trust chưa? (chạy setup-real-device.sh)"; exit 1; }
  MATCH="$(printf '%s\n' "$LIST" | awk -v q="$Q" 'BEGIN{IGNORECASE=1} { for(i=1;i<=NF;i++) if ($i==q) {print; next} } tolower($0) ~ tolower(q)')"
  N="$(printf '%s\n' "$MATCH" | grep -c . || true)"
  if [ "$N" = 0 ]; then echo "LỖI: không thấy app \"$Q\" trên iPhone. Cài app từ App Store trước."; exit 1; fi
  if [ "$N" -gt 1 ]; then echo "LỖI: có nhiều app khớp \"$Q\", hãy dùng Bundle ID:"; printf '%s\n' "$MATCH"; exit 1; fi
  BUNDLE_ID="$(printf '%s' "$MATCH" | grep -o -E '[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+' | head -1)"
  APP_NAME="$(printf '%s' "$MATCH" | sed -E "s/ +$BUNDLE_ID.*//")"
  VERSION="$(printf '%s' "$MATCH" | sed -E "s/.*$BUNDLE_ID +//" | awk '{print $1}')"
  DEVICE="$(xcrun devicectl list devices 2>/dev/null | grep physical | grep -E 'iPhone|iPad' | head -1 | grep -o -E '(iPhone|iPad)[^()]*\(' | tail -1 | sed -E 's/ *\($//')"
else
  APP_PATH="${2:-}"; BUNDLE_ID="${3:-}"
  if [ -n "$APP_PATH" ]; then
    case "$APP_PATH" in "~/"*) APP_PATH="$HOME/${APP_PATH#\~/}" ;; esac
    [ -d "$APP_PATH" ] && [ -f "$APP_PATH/Info.plist" ] || { echo "LỖI: $APP_PATH không phải bản build .app hợp lệ"; exit 1; }
    APP_PATH="$(cd "$APP_PATH" && pwd)"
    PLIST="$APP_PATH/Info.plist"
    [ -z "$BUNDLE_ID" ] && BUNDLE_ID="$($PB -c 'Print :CFBundleIdentifier' "$PLIST")"
    APP_NAME="$($PB -c 'Print :CFBundleDisplayName' "$PLIST" 2>/dev/null || $PB -c 'Print :CFBundleName' "$PLIST" 2>/dev/null || echo "$NAME")"
    PLATFORM="$($PB -c 'Print :CFBundleSupportedPlatforms:0' "$PLIST" 2>/dev/null || echo unknown)"
    if [ "$PLATFORM" != "iPhoneSimulator" ]; then
      echo "CẢNH BÁO: bản build này dành cho \"$PLATFORM\", không phải iPhoneSimulator. Có thể không cài được lên Simulator; hãy xin đội dev bản build Simulator, hoặc dùng --real với iPhone thật."
    fi
  fi
  [ -n "$BUNDLE_ID" ] || { echo "LỖI: cần đường dẫn bản build .app hoặc Bundle ID"; exit 1; }
  DEVICE="$(xcrun simctl list devices available 2>/dev/null | grep -E '^\s+iPhone' | head -1 | sed -E 's/^ +//; s/ \([0-9A-Fa-f-]{36}\).*//' || true)"
  DEVICE="${DEVICE:-iPhone 16}"
fi

cp -R "$WS/apps/_template" "$WS/apps/$NAME"
cat > "$WS/apps/$NAME/app.conf" <<EOF
# Cấu hình app "$APP_NAME". Chỉ cần sửa file này để đổi app.
APP_NAME="$APP_NAME"
BUNDLE_ID="$BUNDLE_ID"
# simulator | real (iPhone thật qua WebDriverAgent)
DEVICE_TYPE="$DEVICE_TYPE"
# Simulator: bản build .app (để trống nếu đã cài sẵn). iPhone thật: không dùng.
APP_PATH="$APP_PATH"
# Simulator: tên simulator. iPhone thật: chỉ để ghi report.
DEVICE="$DEVICE"
# iPhone thật: UDID cụ thể nếu cắm nhiều máy (để trống = máy đầu tiên)
REAL_DEVICE_UDID=""
# staging | dev | production
ENVIRONMENT="$( [ "$DEVICE_TYPE" = real ] && echo production || echo staging )"
# Ngôn ngữ mở app (chỉ Simulator): en, vi... Để trống = theo máy
APP_LANGUAGE=""
EOF

# Tài khoản test: file secrets.env riêng cho app này (trong workspace, ngoài git, chmod 600).
# Người dùng tự điền; agent đọc lúc chạy, KHÔNG in mật khẩu ra report/chat.
PREFIX="$(printf '%s' "$NAME" | tr 'a-z-' 'A-Z_' | tr -cd 'A-Z0-9_')"
SECRETS="$WS/apps/$NAME/secrets.env"
rm -f "$WS/apps/$NAME/secrets.env.example"   # bỏ file mẫu thừa nếu lỡ copy từ template
if [ ! -f "$SECRETS" ]; then
  cat > "$SECRETS" <<SEC
# Tài khoản TEST cho "$NAME". Tự điền giá trị, KHÔNG gõ mật khẩu vào chat, KHÔNG commit.
# Agent đọc file này lúc chạy để điền đăng nhập/đăng ký; không in mật khẩu ra report/chat.
# Chỉ dùng tài khoản test + dữ liệu giả. Apple/Google SSO và OTP/2FA agent không tự làm được.
#
# ĐĂNG NHẬP lại tài khoản đã có: điền EMAIL + PASSWORD cố định bên dưới.
# ĐĂNG KÝ mới mỗi lần: để EMAIL trống — agent sinh move78test+<app><random>@gmail.com
#   bằng gen-email.sh (dùng TEST_EMAIL_BASE ở \$WS/secrets.env), mật khẩu lấy PASSWORD
#   bên dưới hoặc TEST_PASSWORD_DEFAULT ở \$WS/secrets.env.
${PREFIX}_TEST_EMAIL=
${PREFIX}_TEST_PASSWORD=
${PREFIX}_TEST_OTP_NOTE=
SEC
  chmod 600 "$SECRETS"
fi

echo "APP_DIR=$WS/apps/$NAME"
echo "APP_NAME=$APP_NAME"
echo "BUNDLE_ID=$BUNDLE_ID"
echo "DEVICE_TYPE=$DEVICE_TYPE"
echo "DEVICE=$DEVICE"
echo "SECRETS_FILE=$SECRETS"
echo "SECRETS_PREFIX=$PREFIX"
[ -n "$VERSION" ] && echo "VERSION=$VERSION"
if [ "$DEVICE_TYPE" = real ]; then
  echo "LƯU Ý: app cài từ App Store thường là PRODUCTION. ENVIRONMENT đã đặt = production; agent sẽ hỏi xác nhận trước mỗi lần chạy."
fi
