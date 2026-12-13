#!/bin/bash
# 一条命令：编译、签名、装进 /Applications，并重启 Tessera。
set -euo pipefail

cd "$(dirname "$0")/.."
./scripts/build-app.sh

TARGET=/Applications/Tessera.app
if pgrep -x Tessera >/dev/null; then
    echo "==> 退出正在运行的 Tessera"
    osascript -e 'tell application id "io.github.maxiaoyancn.tessera" to quit' >/dev/null 2>&1 || pkill -x Tessera || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Tessera >/dev/null || break; /bin/sleep 0.3; done
fi

echo "==> 安装到 $TARGET"
rm -rf "$TARGET"
ditto build/Tessera.app "$TARGET"

echo "==> 启动"
open "$TARGET"
echo "完成。记得到系统设置的「隐私与安全 → 设备控制和数据访问」（macOS 27 以前叫「辅助功能」）把旧的 Tessera 删掉再加回来（临时签名每次构建都不一样）。"
