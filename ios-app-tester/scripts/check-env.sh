#!/bin/bash
# Kiểm tra máy đã đủ công cụ chưa. In [OK] hoặc [THIẾU] cho từng mục.
ok=1
check() { if eval "$2" >/dev/null 2>&1; then echo "  [OK]    $1"; else echo "  [THIẾU] $1 -> $3"; ok=0; fi; }

echo "Kiểm tra môi trường:"
check "macOS"          "[ \"\$(uname)\" = Darwin ]"           "Skill chỉ chạy trên máy Mac"
check "Xcode"          "xcode-select -p | grep -q Xcode.app"  "Cài Xcode từ App Store, mở 1 lần, rồi chạy: sudo xcode-select -s /Applications/Xcode.app"
if xcrun simctl list runtimes 2>/dev/null | grep -q iOS; then echo "  [OK]    iOS Simulator"
else echo "  [TÙY CHỌN] iOS Simulator -> chỉ cần khi test trên Simulator: xcodebuild -downloadPlatform iOS (8–10 GB)"; fi
check "Node.js"        "node --version"                       "Cài bản LTS (skill có thể tải giúp: scripts/get-node.sh)"
check "npx"            "npx --version"                        "Đi kèm Node.js"

if xcrun simctl list runtimes 2>/dev/null | grep -q iOS; then
  echo; echo "iPhone simulator có sẵn:"
  xcrun simctl list devices available | grep -E '^\s+iPhone' | sed -E 's/^ +/  - /'
fi

echo
if [ $ok = 1 ]; then echo "ENV_OK"; else echo "ENV_MISSING"; exit 1; fi
