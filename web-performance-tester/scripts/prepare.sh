#!/bin/bash
# Chuẩn bị một lần kiểm tra bảo mật: xác định trang, môi trường, tạo thư mục report.
# Dùng: prepare.sh <url | ten-app>
#   ten-app: dùng BASE_URL và ENVIRONMENT trong ~/web-tests/apps/<ten-app>/app.conf (do web-app-tester tạo)
set -euo pipefail
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
WS="${WEB_TEST_HOME:-$HOME/web-tests}"
ARG="${1:-}"
[ -n "$ARG" ] || { echo "LỖI: cần URL hoặc tên app"; exit 1; }

mkdir -p "$WS/reports"
if [ ! -f "$WS/.mcp.json" ]; then
  sed "s#__WS__#$WS#g" "$SKILL/templates/mcp.json" > "$WS/.mcp.json"
  echo "Đã tạo $WS/.mcp.json (kết nối Playwright MCP, trình duyệt Chrome)"
fi

if [[ "$ARG" =~ ^[a-z0-9][a-z0-9-]*$ ]] && [ -f "$WS/apps/$ARG/app.conf" ]; then
  # shellcheck disable=SC1090
  source "$WS/apps/$ARG/app.conf"
  APP="$ARG"; URL="$BASE_URL"; ENVIRONMENT="${ENVIRONMENT:-production}"
else
  URL="$ARG"
  case "$URL" in http://*|https://*) ;; *) URL="https://$URL" ;; esac
  if printf '%s' "$URL" | grep -q -E '^https?://[^/]*@'; then
    echo "LỖI: không đưa tên đăng nhập/mật khẩu vào URL."; exit 1
  fi
  HOST="$(printf '%s' "$URL" | sed -E 's#^https?://##; s#[/?#].*$##; s#:[0-9]+$##' | tr 'A-Z' 'a-z')"
  [ -n "$HOST" ] && [[ "$HOST" == *.* || "$HOST" == localhost ]] || { echo "LỖI: URL không hợp lệ: $ARG"; exit 1; }
  APP="$(printf '%s' "$HOST" | sed -E 's/^www\.//; s/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')"
  # Nếu web-app-tester đã cấu hình trang này thì dùng lại môi trường đã khai báo
  ENVIRONMENT=""
  if [ -f "$WS/apps/$APP/app.conf" ]; then
    ENVIRONMENT="$(sed -n 's/^ENVIRONMENT="\(.*\)"$/\1/p' "$WS/apps/$APP/app.conf")"
  fi
  if [ -z "$ENVIRONMENT" ]; then
    ENVIRONMENT="production"
    if [[ "$HOST" =~ ^(localhost|127\.|0\.0\.0\.0|10\.|192\.168\.)|\.local$|\.test$ ]]; then ENVIRONMENT="dev"
    elif [[ "$HOST" =~ (^|[.-])(staging|stg|stage|uat|qa|test|sandbox|preprod|dev)([.-]|[0-9]|$) ]]; then ENVIRONMENT="staging"; fi
  fi
fi

CHROME=""
for c in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" google-chrome google-chrome-stable; do
  if [ -x "$c" ] || command -v "$c" >/dev/null 2>&1; then CHROME="$("$c" --version 2>/dev/null || true)"; break; fi
done
case "$(uname)" in Darwin) OS="macOS $(sw_vers -productVersion 2>/dev/null)" ;; *) OS="$(uname -s)" ;; esac

# Hậu tố _security: report hiệu năng nằm cạnh report chức năng của cùng app mà không lẫn
REPORT_DIR="$WS/reports/$APP/$(date +%Y-%m-%d_%H%M%S)_performance"
mkdir -p "$REPORT_DIR"

echo "READY"
echo "APP=$APP"
echo "BASE_URL=$URL"
echo "ENVIRONMENT=$ENVIRONMENT"
echo "BROWSER=${CHROME:-Google Chrome (không đọc được phiên bản)}"
echo "OS=$OS"
echo "REPORT_DIR=$REPORT_DIR"
