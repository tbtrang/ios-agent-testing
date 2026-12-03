#!/bin/bash
# Kiểm tra và chuẩn bị iPhone thật: kết nối, Developer Mode, Apple ID, WebDriverAgent.
# Dùng: setup-real-device.sh [--build]   (--build: build lại WDA, ví dụ khi chứng chỉ hết hạn)
# Mỗi vấn đề in một dòng "CẦN LÀM: ..." để agent hướng dẫn người dùng. Kết thúc bằng REAL_DEVICE_OK.
set -uo pipefail
source "$(dirname "$0")/lib-real.sh"
FORCE_BUILD=0; [ "${1:-}" = "--build" ] && FORCE_BUILD=1
problems=0

xcodebuild -version >/dev/null 2>&1 || { echo "CẦN LÀM: cài Xcode (chạy check-env.sh)"; exit 1; }

UDID="$(real_udid)"
if [ -z "$UDID" ]; then
  echo "CẦN LÀM: cắm iPhone vào Mac bằng cáp, mở khóa iPhone, bấm Trust This Computer"
  exit 1
fi
NAME="$(xcrun devicectl list devices 2>/dev/null | grep -F "$UDID" | sed -E 's/ {2,}.*//')"
echo "[OK]   iPhone: $NAME ($UDID)"

DM="$(dev_mode "$UDID")"
if [ "$DM" = "Enabled" ]; then
  echo "[OK]   Developer Mode: bật"
else
  echo "CẦN LÀM: bật Developer Mode trên iPhone: Settings > Privacy & Security > Developer Mode > bật > Restart > Turn On"
  problems=1
fi

TEAM="$(team_id)"
if [ -n "$TEAM" ]; then
  echo "[OK]   Apple ID trong Xcode: team $TEAM"
else
  echo "CẦN LÀM: thêm Apple ID vào Xcode: Xcode > Settings (⌘,) > Accounts > + > Apple ID"
  problems=1
fi

if [ ! -d "$WDA_DIR/WebDriverAgent.xcodeproj" ]; then
  echo "CẦN LÀM: tải WebDriverAgent: git clone --depth 1 https://github.com/appium/WebDriverAgent.git \"$WDA_DIR\""
  problems=1
fi

[ $problems = 0 ] || { echo "REAL_DEVICE_NOT_READY"; exit 1; }

# Bundle ID riêng cho WDA (Apple không cho dùng com.facebook...)
PBX="$WDA_DIR/WebDriverAgent.xcodeproj/project.pbxproj"
if grep -q 'com\.facebook\.WebDriverAgentRunner' "$PBX"; then
  PREFIX="${WDA_BUNDLE_PREFIX:-com.$(echo "${USER:-qa}" | tr -cd 'a-zA-Z0-9' | tr 'A-Z' 'a-z')}"
  sed -i '' "s/com\.facebook\.WebDriverAgentRunner/$PREFIX.WebDriverAgentRunner/g" "$PBX"
  echo "[OK]   Đặt Bundle ID WDA: $PREFIX.WebDriverAgentRunner"
fi

if [ $FORCE_BUILD = 1 ] || [ -z "$(xctestrun_file)" ]; then
  echo "Đang build WebDriverAgent (1–3 phút)..."
  LOG="$WDA_STATE/build.log"
  (cd "$WDA_DIR" && xcodebuild build-for-testing -project WebDriverAgent.xcodeproj -scheme WebDriverAgentRunner \
     -destination "id=$UDID" -derivedDataPath "$WDA_DIR/build" -allowProvisioningUpdates \
     DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic) > "$LOG" 2>&1
  if grep -q 'TEST BUILD SUCCEEDED' "$LOG"; then
    echo "[OK]   Build WDA thành công ($(grep -m1 -o 'Signing Identity: *"[^"]*"' "$LOG" | sed 's/Signing Identity: *//'))"
  else
    echo "LỖI: build WDA thất bại. Chi tiết: $LOG"
    grep -E 'error:' "$LOG" | head -5
    exit 1
  fi
else
  echo "[OK]   WDA đã build: $(basename "$(xctestrun_file)")"
fi

echo "REAL_DEVICE_OK"
echo "UDID=$UDID"
