#!/bin/bash
# 发版：按 VERSION 文件的版本号，编通用二进制（Apple 芯片 + Intel）、临时签名、打 zip，
# 先跑单测和个人信息检查，打包前后各检查一次安装包，再 push，最后用 gh 建 GitHub Release（标签 v<版本号>）并上传 zip。
#
# 每个版本还要签一份更新说明 build/update.json，和 zip 一起上传，装着旧版的人才能自动更新。
# 签名用钥匙串里的私钥（见 scripts/update-key.sh），中途系统会弹窗问，点「允许」。
#
# 发版说明写在 docs/release-notes/v<版本号>.md，没有就用通用的安装说明。
#
# TESSERA_REUSE_BUILD=1：不重新构建，直接打包 build/app.noindex/Tessera.app（要求它是当前提交构建的通用二进制）。
# 用于「先装上自测、自测通过再发同一个包」，这样自测时授过权的那份 App 和发出去的是同一份。
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION=$(tr -d '[:space:]' < VERSION)
TAG="v$VERSION"
ZIP="build/Tessera-$VERSION.zip"
MANIFEST="build/update.json"
NOTES="docs/release-notes/$TAG.md"

if [[ -n "$(git status --porcelain)" ]]; then
    echo "有没提交的改动，先提交再发版。"
    exit 1
fi
if gh release view "$TAG" >/dev/null 2>&1; then
    echo "Release $TAG 已经存在。要发新版先改 VERSION。"
    exit 1
fi

echo "==> 个人信息检查"
./scripts/check-privacy.sh

echo "==> 单测"
DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer} \
    swift test --scratch-path .build-xcode

BUILD_NUMBER=$(git rev-list --count HEAD)
if [[ "${TESSERA_REUSE_BUILD:-0}" == "1" ]]; then
    BUILT=$(defaults read "$PWD/build/app.noindex/Tessera.app/Contents/Info.plist" CFBundleVersion 2>/dev/null || echo none)
    [[ "$BUILT" == "$BUILD_NUMBER" ]] || { echo "build/app.noindex/Tessera.app 不是当前提交构建的（构建号 ${BUILT}，应为 ${BUILD_NUMBER}）"; exit 1; }
    echo "==> 复用 build/app.noindex/Tessera.app（构建号 ${BUILT}）"
else
    echo "==> 构建通用二进制"
    TESSERA_UNIVERSAL=1 ./scripts/build-app.sh
fi
# 标签、下载地址都按 VERSION 拼，包里的版本不一样的话，用户那边会下载不到。
BUILT_VERSION=$(defaults read "$PWD/build/app.noindex/Tessera.app/Contents/Info.plist" CFBundleShortVersionString)
[[ "$BUILT_VERSION" == "$VERSION" ]] || { echo "App 里的版本是 ${BUILT_VERSION}，和 VERSION 文件的 ${VERSION} 不一样"; exit 1; }
codesign --verify --strict build/app.noindex/Tessera.app
ARCHS=$(lipo -archs build/app.noindex/Tessera.app/Contents/MacOS/Tessera)
[[ "$ARCHS" == *arm64* && "$ARCHS" == *x86_64* ]] || { echo "不是通用二进制：$ARCHS"; exit 1; }

./scripts/check-package.sh build/app.noindex/Tessera.app

echo "==> 打包 $ZIP"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent build/app.noindex/Tessera.app "$ZIP"
shasum -a 256 "$ZIP"
./scripts/check-package.sh "$ZIP"

echo "==> 签名更新说明（系统会弹窗问能不能用签名密钥，点「允许」）"
rm -f "$MANIFEST"
NOTES_FOR_UPDATE="-"
[[ -f "$NOTES" ]] && NOTES_FOR_UPDATE="$NOTES"
./scripts/update-key.sh sign build/app.noindex/Tessera.app "$ZIP" "$NOTES_FOR_UPDATE" "$MANIFEST"
# 让刚编好的 App 用自己带的公钥验一遍。这一步不过，发出去的更新谁也装不上。
build/app.noindex/Tessera.app/Contents/MacOS/Tessera --verify-update "$MANIFEST" "$ZIP"

echo "==> push"
git push origin HEAD

if [[ ! -f "$NOTES" ]]; then
    NOTES=$(mktemp)
    trap 'rm -f "$NOTES"' EXIT
    cat > "$NOTES" <<NOTES_EOF
Tessera $VERSION

下载 Tessera-$VERSION.zip，解压后把 Tessera.app 拖进「应用程序」。第一次打开如果被系统拦住，到「系统设置 → 隐私与安全」点「仍要打开」，或者运行 \`xattr -dr com.apple.quarantine /Applications/Tessera.app\`。然后按提示到「隐私与安全 → 设备控制和数据访问」（macOS 27 以前叫「隐私与安全性 → 辅助功能」）打开 Tessera 的开关。

从旧版更新：退出 Tessera，用新版替换「应用程序」里的旧版再打开，不用重新授权。如果更新后不起作用，运行 \`tccutil reset Accessibility io.github.maxiaoyancn.tessera\` 后再打开 Tessera 授权一次。

Download Tessera-$VERSION.zip, unzip it and move Tessera.app to Applications. If macOS blocks it the first time, click “Open Anyway” in System Settings › Privacy & Security, or run \`xattr -dr com.apple.quarantine /Applications/Tessera.app\`. Then turn Tessera on under Privacy & Security › Device Control and Data Access (called Accessibility before macOS 27).

Updating: quit Tessera, replace it in Applications with the new version and open it; no new permission is needed. If it stops working after an update, run \`tccutil reset Accessibility io.github.maxiaoyancn.tessera\` and grant permission once.
NOTES_EOF
fi

echo "==> 建 GitHub Release $TAG"
gh release create "$TAG" "$ZIP" "$MANIFEST" --title "Tessera $VERSION" --notes-file "$NOTES" --target "$(git rev-parse HEAD)"
echo "==> 完成"
