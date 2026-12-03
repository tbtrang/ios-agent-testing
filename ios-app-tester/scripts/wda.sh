#!/bin/bash
# Điều khiển iPhone thật qua WebDriverAgent. Tọa độ tính bằng point (xem: wda.sh size).
#
#   wda.sh apps [lọc]                 Liệt kê app đã cài (tên, Bundle ID, version)
#   wda.sh launch <bundle-id>         Mở app (tạo phiên mới)
#   wda.sh activate <bundle-id>       Đưa app lên foreground
#   wda.sh terminate <bundle-id>      Tắt app
#   wda.sh state <bundle-id>          1=không chạy 2=nền(suspended) 3=nền 4=foreground
#   wda.sh screenshot <file.png>      Chụp màn hình
#   wda.sh elements [file]            Liệt kê phần tử trên màn hình: loại, tọa độ {{x,y},{w,h}}, label
#   wda.sh tap <x> <y>                Chạm tại tọa độ
#   wda.sh tap-label "<chữ>"          Chạm phần tử có label/name đúng bằng chữ này
#   wda.sh type "<chữ>"               Gõ chữ vào ô đang focus
#   wda.sh swipe <x1> <y1> <x2> <y2>  Vuốt
#   wda.sh home                       Về màn hình Home
#   wda.sh size                       Kích thước màn hình (point)
#   wda.sh alert | alert-accept | alert-dismiss   Đọc / chấp nhận / từ chối popup hệ thống
set -uo pipefail
source "$(dirname "$0")/lib-real.sh"

CMD="${1:-}"; shift || true
UDID="$(real_udid)"
[ -n "$UDID" ] || { echo "LỖI: không thấy iPhone"; exit 1; }

if [ "$CMD" = "apps" ]; then
  xcrun devicectl device info apps --device "$UDID" --include-all-apps 2>/dev/null \
    | sed -n '/^Name/,$p' | grep -v -E '^-+' | grep -i -E "${1:-.}" ; exit 0
fi

W="$(wda_alive "$UDID")" || { echo "LỖI: WDA chưa chạy. Chạy start-wda.sh"; exit 1; }
SFILE="$WDA_STATE/$UDID.session"
SID="$(cat "$SFILE" 2>/dev/null || true)"

j() { plutil -extract "$1" raw -o - - 2>/dev/null; }
esc() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }
post() { curl -s -m 60 -X POST "$W$1" -H 'Content-Type: application/json' -d "${2:-{\}}"; }
need_sid() { [ -n "$SID" ] || { echo "LỖI: chưa có phiên. Chạy: wda.sh launch <bundle-id>"; exit 1; }; }
check() { # in lỗi nếu WDA trả về error
  local r="$1"
  local e; e="$(printf '%s' "$r" | j value.error)"
  if [ -n "$e" ]; then echo "LỖI: $e: $(printf '%s' "$r" | j value.message | head -c 300)"; exit 1; fi
}
pointer() { # $1 = danh sách action
  local r; r="$(post "/session/$SID/actions" "{\"actions\":[{\"type\":\"pointer\",\"id\":\"finger1\",\"parameters\":{\"pointerType\":\"touch\"},\"actions\":[$1]}]}")"
  check "$r"
}

case "$CMD" in
  launch)
    B="${1:?bundle-id}"
    R="$(post /session "{\"capabilities\":{\"alwaysMatch\":{\"bundleId\":\"$(esc "$B")\",\"shouldWaitForQuiescence\":true}}}")"
    check "$R"
    SID="$(printf '%s' "$R" | j value.sessionId)"; echo "$SID" > "$SFILE"
    echo "SESSION=$SID" ;;
  activate|terminate)
    need_sid; R="$(post "/session/$SID/wda/apps/$CMD" "{\"bundleId\":\"$(esc "${1:?bundle-id}")\"}")"; check "$R"; echo OK ;;
  state)
    need_sid; R="$(post "/session/$SID/wda/apps/state" "{\"bundleId\":\"$(esc "${1:?bundle-id}")\"}")"; check "$R"
    printf '%s' "$R" | j value ;;
  screenshot)
    OUT="${1:?file.png}"; curl -s -m 30 "$W/screenshot" | j value | base64 -d > "$OUT" && echo "$OUT" ;;
  elements)
    need_sid; R="$(curl -s -m 60 "$W/session/$SID/source?format=description")"; check "$R"
    LIST="$(printf '%s' "$R" | j value | grep -E "label: '|name: '|value: '" | grep -v -E "^ *(Other|Window|Application)," | sed -E 's/, 0x[0-9a-f]+//; s/^ +//')"
    if [ -n "${1:-}" ]; then printf '%s\n' "$LIST" > "$1"; echo "$1"; else printf '%s\n' "$LIST"; fi ;;
  tap)
    need_sid; X="${1:?x}"; Y="${2:?y}"
    pointer "{\"type\":\"pointerMove\",\"duration\":0,\"x\":$X,\"y\":$Y},{\"type\":\"pointerDown\",\"button\":0},{\"type\":\"pause\",\"duration\":100},{\"type\":\"pointerUp\",\"button\":0}"; echo OK ;;
  tap-label)
    need_sid; T="$(esc "${1:?text}" | sed "s/'/\\\\\\\\'/g")"
    R="$(post "/session/$SID/element" "{\"using\":\"predicate string\",\"value\":\"(label == '$T' OR name == '$T') AND visible == 1\"}")"; check "$R"
    EID="$(printf '%s' "$R" | j value.ELEMENT)"; [ -n "$EID" ] || EID="$(printf '%s' "$R" | j 'value.element-6066-11e4-a52e-4f735466cecf')"
    R="$(post "/session/$SID/element/$EID/click")"; check "$R"; echo OK ;;
  type)
    need_sid; R="$(post "/session/$SID/wda/keys" "{\"value\":[\"$(esc "${1:?text}")\"]}")"; check "$R"; echo OK ;;
  swipe)
    need_sid
    pointer "{\"type\":\"pointerMove\",\"duration\":0,\"x\":${1:?x1},\"y\":${2:?y1}},{\"type\":\"pointerDown\",\"button\":0},{\"type\":\"pause\",\"duration\":100},{\"type\":\"pointerMove\",\"duration\":400,\"x\":${3:?x2},\"y\":${4:?y2}},{\"type\":\"pointerUp\",\"button\":0}"; echo OK ;;
  home)
    R="$(post /wda/homescreen)"; check "$R"; echo OK ;;
  size)
    need_sid; R="$(curl -s -m 10 "$W/session/$SID/window/size")"; check "$R"
    echo "width=$(printf '%s' "$R" | j value.width) height=$(printf '%s' "$R" | j value.height)" ;;
  alert)
    need_sid; R="$(curl -s -m 10 "$W/session/$SID/alert/text")"
    T="$(printf '%s' "$R" | j value)"; E="$(printf '%s' "$R" | j value.error)"
    if [ -n "$E" ]; then echo "NO_ALERT"; else echo "ALERT: $T"; fi ;;
  alert-accept|alert-dismiss)
    need_sid; R="$(post "/session/$SID/alert/${CMD#alert-}")"; check "$R"; echo OK ;;
  *)
    sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
