#!/bin/bash
# Khởi động WebDriverAgent trên iPhone thật (chạy nền) và in WDA_URL.
# Nếu WDA đang chạy thì dùng lại. Dùng: start-wda.sh [UDID]
set -uo pipefail
source "$(dirname "$0")/lib-real.sh"

UDID="$(real_udid "${1:-}")"
[ -n "$UDID" ] || { echo "LỖI: không thấy iPhone. Chạy setup-real-device.sh"; exit 1; }

if URL="$(wda_alive "$UDID")"; then
  echo "WDA_READY"; echo "WDA_URL=$URL"; echo "UDID=$UDID"; exit 0
fi

XCTESTRUN="$(xctestrun_file)"
[ -n "$XCTESTRUN" ] || { echo "LỖI: WDA chưa build. Chạy setup-real-device.sh"; exit 1; }

LOG="$(wda_log_file "$UDID")"

launch() {
  pkill -f "test-without-building.*id=$UDID" 2>/dev/null || true
  : > "$LOG"
  nohup xcodebuild test-without-building -xctestrun "$XCTESTRUN" -destination "id=$UDID" >> "$LOG" 2>&1 &
  echo $! > "$WDA_STATE/$UDID.pid"
}

# Chờ tới khi WDA báo địa chỉ, hoặc báo lỗi. Trả về: ready / untrusted / expired / failed / timeout
wait_ready() {
  local i
  for i in $(seq 1 45); do
    if grep -q 'ServerURLHere->' "$LOG"; then echo ready; return; fi
    if grep -q 'Developer App Certificate is not trusted' "$LOG"; then echo untrusted; return; fi
    if grep -q -i -E 'profile has expired|certificate has expired|no longer valid' "$LOG"; then echo expired; return; fi
    if grep -q 'TEST EXECUTE FAILED' "$LOG"; then echo failed; return; fi
    sleep 2
  done
  echo timeout
}

echo "Đang khởi động WebDriverAgent trên iPhone..."
launch
R="$(wait_ready)"

if [ "$R" = "untrusted" ]; then
  # iOS đôi khi chưa áp dụng Trust ngay; mở app một lần rồi thử lại
  xcrun devicectl device process launch --device "$UDID" "$(grep -m1 -o -E '[a-z0-9.]+\.WebDriverAgentRunner\.xctrunner' "$LOG")" >/dev/null 2>&1 || true
  sleep 2; launch; R="$(wait_ready)"
fi

case "$R" in
  ready)
    URL="$(grep -m1 -o -E 'ServerURLHere->[^<]+<-' "$LOG" | sed -E 's/ServerURLHere->//; s/<-$//')"
    echo "$URL" > "$(wda_url_file "$UDID")"
    if curl -s -m 8 "$URL/status" | grep -q '"ready" : true'; then
      echo "WDA_READY"; echo "WDA_URL=$URL"; echo "UDID=$UDID"
    else
      echo "LỖI: WDA chạy trên iPhone ($URL) nhưng Mac không kết nối được."
      echo "CẦN LÀM: cho Mac và iPhone dùng CHUNG một mạng Wi-Fi, tắt VPN, rồi chạy lại."
      exit 1
    fi ;;
  untrusted)
    echo "CẦN LÀM: trên iPhone vào Settings > General > VPN & Device Management > chọn chứng chỉ Apple Development > Trust > Trust. iPhone cần có Internet để hiện 'Verified'. Rồi chạy lại."
    exit 1 ;;
  expired)
    echo "CẦN LÀM: chứng chỉ ký WDA đã hết hạn (Apple ID miễn phí: 7 ngày). Chạy: setup-real-device.sh --build"
    exit 1 ;;
  *)
    echo "LỖI: không khởi động được WDA ($R). 20 dòng cuối log ($LOG):"
    tail -20 "$LOG"
    exit 1 ;;
esac
