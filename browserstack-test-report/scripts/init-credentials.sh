#!/bin/bash
# Tạo file mẫu ~/.browserstack/credentials (quyền 600) để người dùng TỰ điền username/access key.
# Không bao giờ ghi đè file đã có. Không in nội dung key.
set -euo pipefail
F="$HOME/.browserstack/credentials"
mkdir -p "$HOME/.browserstack"
chmod 700 "$HOME/.browserstack"
if [ -f "$F" ]; then
  chmod 600 "$F"
  if grep -q '^BROWSERSTACK_ACCESS_KEY=..*' "$F" && ! grep -q 'DIEN_' "$F"; then
    echo "CREDENTIALS_OK $F"
  else
    echo "CẦN LÀM: mở $F và điền username + access key"
  fi
  exit 0
fi
cat > "$F" <<'EOF'
# Lấy tại: https://www.browserstack.com/accounts/profile/details  (mục "Access Key")
# Thay 2 giá trị bên dưới, lưu file. Không chia sẻ file này.
BROWSERSTACK_USERNAME=DIEN_USERNAME
BROWSERSTACK_ACCESS_KEY=DIEN_ACCESS_KEY
EOF
chmod 600 "$F"
echo "CẦN LÀM: đã tạo $F, mở file và điền username + access key"
