#!/bin/bash
# Kiểm tra máy đã đủ công cụ để kiểm tra bảo mật web. In [OK] hoặc [THIẾU] cho từng mục.
ok=1; browser=1
check() { if eval "$2" >/dev/null 2>&1; then echo "  [OK]    $1"; else echo "  [THIẾU] $1 -> $3"; [ "$4" = opt ] && browser=0 || ok=0; fi; }

echo "Kiểm tra môi trường:"
check "python3" "python3 --version" "Trên Mac: chạy 'xcode-select --install' (người dùng tự bấm cài)"
check "curl"    "curl --version"    "Cài curl"
# Phần kiểm tra bằng trình duyệt (mixed content, tracker, thư viện JS) cần Node.js + Chrome
check "Node.js" "node --version" "Cài bản LTS từ https://nodejs.org (cần cho phần kiểm tra bằng Chrome)" opt
if [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] || [ -x "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] \
   || command -v google-chrome >/dev/null 2>&1 || command -v google-chrome-stable >/dev/null 2>&1; then
  echo "  [OK]    Google Chrome"
else echo "  [THIẾU] Google Chrome -> tải tại https://www.google.com/chrome (cần cho phần kiểm tra bằng Chrome)"; browser=0; fi

echo
if [ $ok = 0 ]; then echo "ENV_MISSING"; exit 1; fi
if [ $browser = 0 ]; then echo "ENV_OK_NO_BROWSER"; else echo "ENV_OK"; fi
