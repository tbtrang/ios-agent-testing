#!/bin/bash
# Cài skill web-performance-tester vào Claude Code của máy này.
# Dùng: bash install.sh            (cài cho mọi thư mục: ~/.claude/skills)
#       bash install.sh --update   (cập nhật bản đã cài; bản cũ được giữ lại làm backup)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.claude/skills/web-performance-tester"

if [ "$SRC" = "$DEST" ]; then echo "Skill đã nằm đúng chỗ: $DEST"; exit 0; fi

if [ -e "$DEST" ]; then
  if [ "${1:-}" != "--update" ]; then
    echo "Skill đã được cài tại $DEST. Chạy: bash install.sh --update để cập nhật."
    exit 1
  fi
  # Backup để NGOÀI thư mục skills, nếu không Claude sẽ nạp 2 skill trùng tên
  BACKUP="$HOME/.claude/skills-backup/web-performance-tester-$(date +%Y%m%d%H%M%S)"
  mkdir -p "$(dirname "$BACKUP")"
  mv "$DEST" "$BACKUP"
  echo "Bản cũ đã chuyển sang $BACKUP"
fi

mkdir -p "$(dirname "$DEST")"
cp -R "$SRC" "$DEST"
chmod +x "$DEST"/scripts/*.sh
echo "Đã cài skill vào $DEST"
echo "Mở phiên Claude Code mới và gõ: /web-performance-tester <url>"
