#!/bin/bash
# Cài skill browserstack-test-report vào Claude Code của máy này.
# Dùng: bash install.sh            (cài cho mọi thư mục: ~/.claude/skills)
#       bash install.sh --update   (cập nhật bản đã cài; bản cũ được giữ lại làm backup)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.claude/skills/browserstack-test-report"

if [ "$SRC" = "$DEST" ]; then echo "Skill đã nằm đúng chỗ: $DEST"; exit 0; fi

if [ -e "$DEST" ]; then
  if [ "${1:-}" != "--update" ]; then
    echo "Skill đã được cài tại $DEST. Chạy: bash install.sh --update để cập nhật."
    exit 1
  fi
  # Backup để NGOÀI thư mục skills, nếu không Claude sẽ nạp 2 skill trùng tên
  BACKUP="$HOME/.claude/skills-backup/browserstack-test-report-$(date +%Y%m%d%H%M%S)"
  mkdir -p "$(dirname "$BACKUP")"
  mv "$DEST" "$BACKUP"
  echo "Bản cũ đã chuyển sang $BACKUP"
fi

mkdir -p "$(dirname "$DEST")"
cp -R "$SRC" "$DEST"
chmod +x "$DEST"/scripts/*
echo "Đã cài skill vào $DEST"
echo "Mở phiên Claude Code mới và gõ: /browserstack-test-report <ten-app> [PR-xx]"
