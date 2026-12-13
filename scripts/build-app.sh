#!/bin/bash
# 编译 Tessera 并拼成 build/Tessera.app，然后用临时签名（ad-hoc）签名。
#
# 临时签名每次构建都不一样，macOS 会把新构建当成另一个 App：装上新版后要到
# 系统设置的「隐私与安全 → 设备控制和数据访问」（macOS 27 以前叫「辅助功能」）把旧的 Tessera 删掉，再重新加上。
#
# 环境变量 TESSERA_UNIVERSAL=1 时编通用二进制（Apple 芯片 + Intel），发版用；不设就只编本机芯片。
# 需要完整的 Xcode（设置界面用到的 SwiftUI 宏只有 Xcode 带）。
set -euo pipefail

if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p)" == *CommandLineTools* && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

cd "$(dirname "$0")/.."
ROOT=$(pwd)
APP="$ROOT/build/Tessera.app"
VERSION=$(tr -d '[:space:]' < VERSION)
BUILD_NUMBER=$(git rev-list --count HEAD 2>/dev/null || echo 1)

ARCH_FLAGS=()
if [[ "${TESSERA_UNIVERSAL:-0}" == "1" ]]; then
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
fi

echo "==> 编译（release${TESSERA_UNIVERSAL:+，通用二进制}）"
swift build -c release --product Tessera "${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}"
BIN_DIR=$(swift build -c release "${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}" --show-bin-path)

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

echo "==> 临时签名（ad-hoc）"
codesign --force --options runtime --timestamp=none --sign - "$APP"
codesign --verify --strict "$APP"

echo "==> 完成：${APP}（版本 ${VERSION}，构建号 ${BUILD_NUMBER}）"
