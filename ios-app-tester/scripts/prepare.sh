#!/bin/bash
# Chuẩn bị thiết bị và mở app, tạo thư mục report.
#   Simulator:   bật simulator, cài bản build (nếu có), mở app.
#   iPhone thật: khởi động WebDriverAgent, kiểm tra app đã cài, mở app.
# Dùng: prepare.sh <ten-app>
set -euo pipefail
WS="${IOS_TEST_HOME:-$HOME/ios-tests}"
DIR="$(cd "$(dirname "$0")" && pwd)"

APP="${1:-}"
CONF="$WS/apps/$APP/app.conf"
if [ -z "$APP" ] || [ ! -f "$CONF" ]; then
  echo "LỖI: không tìm thấy cấu hình app \"$APP\" ($CONF)"
  echo "Các app hiện có:"; ls "$WS/apps" 2>/dev/null | grep -v '^_template$' | sed 's/^/  - /' || true
  exit 1
fi

# shellcheck disable=SC1090
source "$CONF"
: "${BUNDLE_ID:?LỖI: BUNDLE_ID chưa khai báo trong $CONF}"
APP_NAME="${APP_NAME:-$APP}"; DEVICE="${DEVICE:-}"; APP_PATH="${APP_PATH:-}"
APP_LANGUAGE="${APP_LANGUAGE:-}"; ENVIRONMENT="${ENVIRONMENT:-staging}"
DEVICE_TYPE="${DEVICE_TYPE:-simulator}"; export REAL_DEVICE_UDID="${REAL_DEVICE_UDID:-}"

# Tài khoản test (nếu có). Chỉ báo CÓ/KHÔNG + đường dẫn, KHÔNG in giá trị email/mật khẩu.
SECRETS="$WS/apps/$APP/secrets.env"
PREFIX="$(printf '%s' "$APP" | tr 'a-z-' 'A-Z_' | tr -cd 'A-Z0-9_')"
HAS_CREDENTIALS="no"
if [ -f "$SECRETS" ] && grep -Eq "^${PREFIX}_TEST_(EMAIL|PASSWORD)=.+" "$SECRETS"; then
  HAS_CREDENTIALS="yes"
fi

REPORT_DIR="$WS/reports/$APP/$(date +%Y-%m-%d_%H%M%S)"

# ---------- iPhone thật ----------
if [ "$DEVICE_TYPE" = "real" ]; then
  OUT="$(bash "$DIR/start-wda.sh" "$REAL_DEVICE_UDID")" || { echo "$OUT"; exit 1; }
  WDA_URL="$(echo "$OUT" | sed -n 's/^WDA_URL=//p')"; UDID="$(echo "$OUT" | sed -n 's/^UDID=//p')"
  INFO="$(xcrun devicectl device info apps --device "$UDID" --include-all-apps --bundle-id "$BUNDLE_ID" 2>/dev/null | grep -F "$BUNDLE_ID" || true)"
  [ -n "$INFO" ] || { echo "LỖI: app $BUNDLE_ID chưa được cài trên iPhone. Cài app (App Store / TestFlight) rồi chạy lại."; exit 1; }
  VERSION="$(echo "$INFO" | sed -E "s/.*$BUNDLE_ID +//" | awk '{print $1" (build "$2")"}')"
  DETAILS="$(xcrun devicectl device info details --device "$UDID" 2>/dev/null)"
  IOS_VERSION="$(echo "$DETAILS" | grep -m1 -o -E 'OS Version: [0-9.]+' | awk '{print $3}')"
  MODEL="$(echo "$DETAILS" | grep -m1 -o -E 'Marketing Name: .*' | sed 's/Marketing Name: //')"
  SESSION="$(bash "$DIR/wda.sh" launch "$BUNDLE_ID" | sed -n 's/^SESSION=//p')"
  [ -n "$SESSION" ] || { echo "LỖI: không mở được app $BUNDLE_ID"; exit 1; }
  mkdir -p "$REPORT_DIR"
  echo "READY"
  echo "DEVICE_TYPE=real"
  echo "APP_NAME=$APP_NAME"
  echo "BUNDLE_ID=$BUNDLE_ID"
  echo "APP_VERSION=$VERSION"
  echo "ENVIRONMENT=$ENVIRONMENT"
  echo "DEVICE=$MODEL"
  echo "IOS_VERSION=$IOS_VERSION"
  echo "UDID=$UDID"
  echo "WDA_URL=$WDA_URL"
  echo "CONTROL=bash $DIR/wda.sh <lệnh>"
  echo "REPORT_DIR=$REPORT_DIR"
  echo "SECRETS_FILE=$SECRETS"
  echo "SECRETS_PREFIX=$PREFIX"
  echo "HAS_CREDENTIALS=$HAS_CREDENTIALS"
  exit 0
fi

# ---------- Simulator ----------
xcrun simctl help >/dev/null 2>&1 || { echo "LỖI: chưa có Xcode / iOS Simulator (chạy check-env.sh)"; exit 1; }

find_udid() { xcrun simctl list devices available | grep -F "    $1 (" | head -1 | sed -E 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/'; }
UDID=""
[ -n "$DEVICE" ] && UDID="$(find_udid "$DEVICE" || true)"
if [ -z "$UDID" ]; then
  FALLBACK="$(xcrun simctl list devices available | grep -E '^\s+iPhone' | head -1 | sed -E 's/^ +//; s/ \([0-9A-Fa-f-]{36}\).*//' || true)"
  [ -n "$FALLBACK" ] || { echo "LỖI: không có iPhone simulator nào. Mở Xcode > Settings > Components để tải nền tảng iOS."; exit 1; }
  echo "CẢNH BÁO: không có simulator \"$DEVICE\", dùng \"$FALLBACK\" thay thế."
  DEVICE="$FALLBACK"; UDID="$(find_udid "$DEVICE")"
fi

JUST_BOOTED=0
if ! xcrun simctl list devices | grep -F "$UDID" | grep -q "(Booted)"; then
  echo "Đang bật $DEVICE..."
  xcrun simctl boot "$UDID"
  JUST_BOOTED=1
fi
# Mở cửa sổ Simulator để người dùng xem (không bắt buộc: simulator vẫn chạy nếu không mở được)
open "$(xcode-select -p)/Applications/Simulator.app" 2>/dev/null || open -a Simulator 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null

if [ -n "$APP_PATH" ]; then
  case "$APP_PATH" in /*) BUILD="$APP_PATH" ;; *) BUILD="$WS/apps/$APP/$APP_PATH" ;; esac
  [ -d "$BUILD" ] || { echo "LỖI: không tìm thấy bản build $BUILD"; exit 1; }
  echo "Đang cài $BUILD..."
  xcrun simctl install "$UDID" "$BUILD"
fi

if ! xcrun simctl get_app_container "$UDID" "$BUNDLE_ID" >/dev/null 2>&1; then
  echo "LỖI: app $BUNDLE_ID chưa được cài trên $DEVICE. Khai báo APP_PATH trỏ tới bản build .app cho Simulator."
  exit 1
fi

# Vừa bật máy: chờ màn hình chính tải xong, nếu không app có thể bị mở ngầm rồi màn hình Home đè lên
[ $JUST_BOOTED = 1 ] && sleep 8

sim_launch() {
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
  if [ -n "$APP_LANGUAGE" ]; then
    xcrun simctl launch "$UDID" "$BUNDLE_ID" -AppleLanguages "($APP_LANGUAGE)" >/dev/null
  else
    xcrun simctl launch "$UDID" "$BUNDLE_ID" >/dev/null
  fi
}
sim_launch
sleep 2
if ! xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | grep -q "UIKitApplication:$BUNDLE_ID"; then
  sleep 3; sim_launch
fi

IOS_VERSION="$(xcrun simctl list devices | grep -B100 -F "$UDID" | grep -E '^-- iOS' | tail -1 | sed -E 's/-- iOS ([0-9.]+) --/\1/' || true)"
mkdir -p "$REPORT_DIR"

echo "READY"
echo "DEVICE_TYPE=simulator"
echo "APP_NAME=$APP_NAME"
echo "BUNDLE_ID=$BUNDLE_ID"
echo "ENVIRONMENT=$ENVIRONMENT"
echo "DEVICE=$DEVICE"
echo "IOS_VERSION=$IOS_VERSION"
echo "UDID=$UDID"
echo "REPORT_DIR=$REPORT_DIR"
echo "SECRETS_FILE=$SECRETS"
echo "SECRETS_PREFIX=$PREFIX"
echo "HAS_CREDENTIALS=$HAS_CREDENTIALS"
