#!/bin/bash
# Hàm dùng chung cho iPhone thật. Được "source" bởi các script khác.

WS="${IOS_TEST_HOME:-$HOME/ios-tests}"
WDA_DIR="${WDA_DIR:-$HOME/WebDriverAgent}"
WDA_STATE="$WS/.wda"
mkdir -p "$WDA_STATE"

# UDID của iPhone thật đang kết nối (ưu tiên $1, rồi $REAL_DEVICE_UDID)
real_udid() {
  local want="${1:-${REAL_DEVICE_UDID:-}}"
  local list
  list="$(xcrun devicectl list devices 2>/dev/null | grep -E 'physical' | grep -E 'iPhone|iPad' | grep -v -E 'unavailable|disconnected' || true)"
  if [ -n "$want" ]; then
    echo "$list" | grep -q -F "$want" && echo "$want"
    return 0
  fi
  echo "$list" | grep -o -E '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}|[0-9a-f]{40}' | head -1
}

# Trạng thái Developer Mode: Enabled / Disabled / Unknown
dev_mode() {
  local s
  s="$(xcrun devicectl device info details --device "$1" 2>/dev/null | grep -o -E 'Developer Mode Status: [A-Za-z]+' | awk '{print $4}')"
  echo "${s:-Unknown}"
}

# Team ID của Apple ID đã thêm vào Xcode (ưu tiên $WDA_TEAM_ID)
team_id() {
  if [ -n "${WDA_TEAM_ID:-}" ]; then echo "$WDA_TEAM_ID"; return; fi
  defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier 2>/dev/null | grep -o -E 'teamID = [A-Z0-9]+' | head -1 | awk '{print $3}'
}

xctestrun_file() { ls -t "$WDA_DIR"/build/Build/Products/*.xctestrun 2>/dev/null | head -1; }

wda_url_file() { echo "$WDA_STATE/$1.url"; }
wda_log_file() { echo "$WDA_STATE/$1.log"; }

# WDA đang chạy và trả lời? In URL nếu có.
wda_alive() {
  local f url
  f="$(wda_url_file "$1")"
  [ -f "$f" ] || return 1
  url="$(cat "$f")"
  curl -s -m 4 "$url/status" | grep -q '"ready" : true' && echo "$url"
}
