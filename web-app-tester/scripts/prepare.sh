#!/bin/bash
# Kiểm tra trang web có phản hồi, tạo thư mục report, in thông tin cho agent.
# Dùng: prepare.sh <ten-app>
set -euo pipefail
WS="${WEB_TEST_HOME:-$HOME/web-tests}"

APP="${1:-}"
CONF="$WS/apps/$APP/app.conf"
if [ -z "$APP" ] || [ ! -f "$CONF" ]; then
  echo "LỖI: không tìm thấy cấu hình app \"$APP\" ($CONF)"
  echo "Các app hiện có:"; ls "$WS/apps" 2>/dev/null | grep -v '^_template$' | sed 's/^/  - /' || true
  exit 1
fi

# shellcheck disable=SC1090
source "$CONF"
: "${BASE_URL:?LỖI: BASE_URL chưa khai báo trong $CONF}"
APP_NAME="${APP_NAME:-$APP}"; ENVIRONMENT="${ENVIRONMENT:-production}"
VIEWPORT="${VIEWPORT:-1440x900}"; MOBILE_VIEWPORT="${MOBILE_VIEWPORT:-390x844}"
HOST="$(printf '%s' "$BASE_URL" | sed -E 's#^https?://##; s#[/?#:].*$##')"
ALLOWED_HOSTS="${ALLOWED_HOSTS:-$HOST}"

# Phiên bản Chrome (để ghi report)
CHROME=""
for c in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" google-chrome google-chrome-stable; do
  if [ -x "$c" ] || command -v "$c" >/dev/null 2>&1; then CHROME="$("$c" --version 2>/dev/null || true)"; break; fi
done
case "$(uname)" in Darwin) OS="macOS $(sw_vers -productVersion 2>/dev/null)" ;; *) OS="$(uname -s)" ;; esac

# Trang có phản hồi không (theo redirect). Lỗi ở đây chưa chắc là bug: có thể cần VPN.
RES="$(curl -sS -o /dev/null -L --max-time 20 -w '%{http_code} %{url_effective}' "$BASE_URL" 2>&1 | tr '\n' ' ' || true)"
HTTP_STATUS="$(printf '%s' "$RES" | awk '{print $1}')"
FINAL_URL="$(printf '%s' "$RES" | awk '{print $2}')"
if ! [[ "$HTTP_STATUS" =~ ^[0-9]{3}$ ]] || [ "$HTTP_STATUS" = 000 ]; then
  echo "CẢNH BÁO: không kết nối được $BASE_URL (${RES% }). Kiểm tra Internet/VPN; nếu trình duyệt mở được thì vẫn test tiếp."
  HTTP_STATUS="000"; FINAL_URL=""
elif [ "$HTTP_STATUS" -ge 400 ]; then
  echo "CẢNH BÁO: $BASE_URL trả về HTTP $HTTP_STATUS (có thể trang chặn công cụ không phải trình duyệt, hoặc lỗi thật)."
fi

REPORT_DIR="$WS/reports/$APP/$(date +%Y-%m-%d_%H%M%S)"
mkdir -p "$REPORT_DIR"

# Tài khoản test (nếu có). Chỉ báo CÓ/KHÔNG + đường dẫn, KHÔNG in giá trị email/mật khẩu.
SECRETS="$WS/apps/$APP/secrets.env"
PREFIX="$(printf '%s' "$APP" | tr 'a-z-' 'A-Z_' | tr -cd 'A-Z0-9_')"
HAS_CREDENTIALS="no"
if [ -f "$SECRETS" ] && grep -Eq "^${PREFIX}_TEST_(EMAIL|PASSWORD)=.+" "$SECRETS"; then
  HAS_CREDENTIALS="yes"
fi

echo "READY"
echo "APP_NAME=$APP_NAME"
echo "BASE_URL=$BASE_URL"
echo "FINAL_URL=$FINAL_URL"
echo "HTTP_STATUS=$HTTP_STATUS"
echo "ENVIRONMENT=$ENVIRONMENT"
echo "ALLOWED_HOSTS=$ALLOWED_HOSTS"
echo "VIEWPORT=$VIEWPORT"
echo "MOBILE_VIEWPORT=$MOBILE_VIEWPORT"
echo "BROWSER=${CHROME:-Google Chrome (không đọc được phiên bản)}"
echo "OS=$OS"
echo "REPORT_DIR=$REPORT_DIR"
echo "SECRETS_FILE=$SECRETS"
echo "SECRETS_PREFIX=$PREFIX"
echo "HAS_CREDENTIALS=$HAS_CREDENTIALS"
