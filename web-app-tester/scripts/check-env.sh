#!/bin/bash
# Kiểm tra máy đã đủ công cụ để test web bằng Playwright + Chrome. In [OK] hoặc [THIẾU] cho từng mục.
ok=1
check() { if eval "$2" >/dev/null 2>&1; then echo "  [OK]    $1"; else echo "  [THIẾU] $1 -> $3"; ok=0; fi; }

chrome_version() {
  for c in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
           "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
           google-chrome google-chrome-stable; do
    if [ -x "$c" ] || command -v "$c" >/dev/null 2>&1; then "$c" --version 2>/dev/null && return 0; fi
  done
  return 1
}

echo "Kiểm tra môi trường:"
check "Node.js"        "node --version"   "Cài bản LTS (trên Mac skill có thể tải giúp: scripts/get-node.sh)"
check "npx"            "npx --version"    "Đi kèm Node.js"
check "curl"           "curl --version"   "Cài curl"
if V="$(chrome_version)"; then echo "  [OK]    Google Chrome ($V)"
else echo "  [THIẾU] Google Chrome -> tải tại https://www.google.com/chrome, hoặc (hỏi trước) chạy: npx -y playwright install chrome"; ok=0; fi

echo
if [ $ok = 1 ]; then echo "ENV_OK"; else echo "ENV_MISSING"; exit 1; fi
