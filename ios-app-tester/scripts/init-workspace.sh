#!/bin/bash
# Tạo workspace chứa cấu hình app, test case và report. Chạy lại an toàn.
set -euo pipefail
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
WS="${IOS_TEST_HOME:-$HOME/ios-tests}"

mkdir -p "$WS/apps" "$WS/reports"

if [ ! -d "$WS/apps/_template" ]; then
  cp -R "$SKILL/templates/app" "$WS/apps/_template"
  echo "Đã tạo mẫu app: $WS/apps/_template"
fi

if [ ! -f "$WS/.mcp.json" ]; then
  cp "$SKILL/templates/mcp.json" "$WS/.mcp.json"
  echo "Đã tạo $WS/.mcp.json (kết nối mobile-mcp)"
fi

echo "WORKSPACE=$WS"
echo "Các app hiện có:"
ls "$WS/apps" | grep -v '^_template$' | sed 's/^/  - /' || echo "  (chưa có)"
