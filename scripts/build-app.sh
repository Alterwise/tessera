#!/bin/bash
# 编译 Tessera 并拼成 build/Tessera.app，然后签名。
#
# 签名身份的选择顺序：
#   1. 环境变量 TESSERA_SIGN_IDENTITY（证书名称或 "-"）
#   2. 钥匙串里第一张 "Apple Development" 证书（在 Xcode → Settings → Accounts 里登录 Apple ID 领的免费证书）
#   3. 都没有就用 ad-hoc 签名（"-"）。ad-hoc 签名每次构建都会变，装新版后要重新授权辅助功能。
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT=$(pwd)
APP="$ROOT/build/Tessera.app"
VERSION=$(tr -d '[:space:]' < VERSION)
BUILD_NUMBER=$(git rev-list --count HEAD 2>/dev/null || echo 1)

echo "==> 编译（release）"
swift build -c release --product Tessera
BIN_DIR=$(swift build -c release --show-bin-path)

echo "==> 拼装 $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Tessera" "$APP/Contents/MacOS/Tessera"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD_NUMBER/" Resources/Info.plist > "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
for lproj in Resources/*.lproj; do
    cp -R "$lproj" "$APP/Contents/Resources/"
done
plutil -lint "$APP/Contents/Info.plist" >/dev/null

if [[ -n "${TESSERA_SIGN_IDENTITY:-}" ]]; then
    IDENTITY="$TESSERA_SIGN_IDENTITY"
else
    IDENTITY=$(security find-identity -v -p codesigning 2>/dev/null \
        | sed -n 's/^ *[0-9]*) [0-9A-F]\{40\} "\(Apple Development: [^"]*\)"$/\1/p' | head -n 1)
    IDENTITY=${IDENTITY:--}
fi

if [[ "$IDENTITY" == "-" ]]; then
    echo "==> ad-hoc 签名（没找到 Apple Development 证书）"
    echo "    注意：ad-hoc 签名每次构建都不同，装上新版后要到「系统设置 → 隐私与安全性 → 辅助功能」"
    echo "    把旧的 Tessera 删掉（点 -）再重新加上。"
else
    echo "==> 用证书签名：$IDENTITY"
fi
codesign --force --options runtime --timestamp=none --sign "$IDENTITY" "$APP"
codesign --verify --strict "$APP"

echo "==> 完成：${APP}（版本 ${VERSION}，构建号 ${BUILD_NUMBER}）"
