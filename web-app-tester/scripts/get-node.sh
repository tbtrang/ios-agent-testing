#!/bin/bash
# (Chỉ dùng trên macOS. Linux/Windows: cài Node.js LTS từ https://nodejs.org)
# Tải bản cài Node.js LTS chính thức (nodejs.org), kiểm tra checksum + chữ ký,
# rồi mở trình cài để người dùng tự cài. Không dùng sudo.
set -euo pipefail

INDEX="$(curl -fsS --proto '=https' https://nodejs.org/dist/index.json)"
VERSION="$(printf '%s' "$INDEX" | osascript -l JavaScript -e '
function run(){var d=$.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile;
var j=JSON.parse($.NSString.alloc.initWithDataEncoding(d,4).js);
return j.find(function(x){return x.lts}).version}')"
[[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "LỖI: không đọc được phiên bản LTS"; exit 1; }

PKG="node-$VERSION.pkg"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/node-dl.XXXXXX")"
echo "Đang tải $PKG từ nodejs.org..."
curl -fSL --proto '=https' -o "$DIR/$PKG" "https://nodejs.org/dist/$VERSION/$PKG"
curl -fsSL --proto '=https' -o "$DIR/SHASUMS256.txt" "https://nodejs.org/dist/$VERSION/SHASUMS256.txt"

(cd "$DIR" && grep " $PKG\$" SHASUMS256.txt | shasum -a 256 -c -) || { echo "LỖI: checksum không khớp, không cài."; exit 1; }
SIG="$(pkgutil --check-signature "$DIR/$PKG")"
echo "$SIG" | grep -q "Node.js Foundation" || { echo "LỖI: chữ ký không phải của Node.js Foundation, không cài."; exit 1; }
echo "$SIG" | grep -q "trusted by the Apple notary" || { echo "LỖI: bản cài chưa được Apple notarize, không cài."; exit 1; }

echo "Checksum và chữ ký hợp lệ (Node.js Foundation, Apple notarized)."
open "$DIR/$PKG"
echo "NODE_INSTALLER_OPENED=$VERSION"
echo "Hãy bấm Continue > Install và nhập mật khẩu máy trong cửa sổ trình cài."
