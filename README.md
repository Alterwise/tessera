<p align="center">
  <img src="docs/images/hero-zh.png" alt="Tessera：用快捷键或拖拽，把窗口摆到该在的位置" width="100%">
</p>

<p align="center">
  <a href="https://github.com/maxiaoyancn/tessera/releases/latest"><b>下载最新版</b></a> ·
  <a href="#安装">安装</a> ·
  <a href="#常见问题">常见问题</a> ·
  <a href="README.en.md">English</a>
</p>

Tessera 是一个住在菜单栏里的 macOS 窗口管理工具。按一下快捷键，或者把窗口拖到屏幕边上，它就把窗口摆成半屏、三分之一、四分之一、六分之一……在带鱼屏和多显示器上尤其顺手。

- **免费、开源**（MIT），没有内购
- **小**：安装包约 1 MB，只用 Apple 自带的框架，没有第三方依赖
- **安静**：不联网，不收集任何数据
- **支持 Apple 芯片和 Intel 芯片**，macOS 14 及以上；界面有中文和英文

## 29 种布局，一个快捷键就到位

半屏、四分之一、三分之一、三分之二、四等分竖条、六分之一、最大化、居中、还原、换屏，一共 29 个动作。默认快捷键都以 ⌃⌥ 开头，用过其他窗口工具的话，手感基本一样。每个快捷键都能改，也能清空。

<p align="center"><img src="docs/images/layouts-zh.png" alt="29 种布局和默认快捷键" width="100%"></p>

<details>
<summary>完整快捷键表</summary>

| 动作 | 默认快捷键 |
|---|---|
| 左 / 右 / 上 / 下半屏 | ⌃⌥← / ⌃⌥→ / ⌃⌥↑ / ⌃⌥↓ |
| 左上 / 右上 / 左下 / 右下四分之一 | ⌃⌥U / ⌃⌥I / ⌃⌥J / ⌃⌥K |
| 左 / 中 / 右三分之一 | ⌃⌥D / ⌃⌥F / ⌃⌥G |
| 左 / 中 / 右三分之二 | ⌃⌥E / ⌃⌥R / ⌃⌥T |
| 四等分竖条第 1～4 条 | ⌃⌥1 / ⌃⌥2 / ⌃⌥3 / ⌃⌥4 |
| 六分之一：上排左 / 中 / 右 | ⌃⌥⇧U / ⌃⌥⇧I / ⌃⌥⇧O |
| 六分之一：下排左 / 中 / 右 | ⌃⌥⇧J / ⌃⌥⇧K / ⌃⌥⇧L |
| 最大化 | ⌃⌥↩ |
| 居中（大小不变） | ⌃⌥C |
| 还原（回到贴靠前的位置和大小） | ⌃⌥⌫ |
| 移到下一块 / 上一块屏 | ⌃⌥⌘→ / ⌃⌥⌘← |

快捷键作用在最前面的窗口上。竖着放的显示器上，三分之一、三分之二、竖条、六分之一会改成按行切。

</details>

## 拖到边上就贴靠

拖着窗口的标题栏碰到屏幕边缘或角落，屏幕上会出现半透明的预览框，松手就贴过去。按住 ⇧ 拖，屏幕会分成 3×2 的格子，可以直接贴到六分之一；拖到底边则变成四条竖条。把贴好的窗口拖走，它会自动恢复原来的大小。

<p align="center"><img src="docs/images/drag-zh.png" alt="拖拽区域：角、边、顶边、底边，以及按住 ⇧ 的细分格子" width="100%"></p>

## 多显示器：再按一次，挪到隔壁屏

窗口已经贴在屏幕边上时，再按同一个快捷键，它会挪到那个方向相邻的屏，并换成镜像的位置：左半屏再按 ⌃⌥←，就到左边那块屏的右半屏。上下排列的屏幕也一样。用 ⌃⌥⌘← / → 换屏时，窗口在两块屏上的相对位置和大小保持不变。

<p align="center"><img src="docs/images/edge-switch-zh.png" alt="贴边换屏示意" width="100%"></p>

## 自定义布局

29 种不够用？在 12×6 的格子上拖出一块，或者直接填百分比，就是你自己的布局。起个名字、配个快捷键，它会出现在菜单栏里，和内置布局用起来一样。

<p align="center"><img src="docs/images/settings-custom-zh.png" alt="自定义布局设置页" width="720"></p>

## App 组合：一键摆好工作台

把常用的几个 App 摆好，点设置里 App 组合列表下面的「+」›「用当前窗口新建」，下次一个快捷键就能还原：比如「写代码」，主屏左三分之二放 VS Code，右三分之一放 Chrome，副屏放 Slack。没开的 App 会自动打开再摆好；记下的显示器没接时，窗口放到主屏。

<p align="center"><img src="docs/images/settings-workspaces-zh.png" alt="App 组合设置页" width="720"></p>

## 按你的习惯调

- **窗口间距**：贴靠时窗口之间、窗口和屏幕边缘留一点空隙
- **拖拽细节**：离边多近算碰到边、预览框的颜色和透明度、是否要按住 ⌥ / ⌃ / ⌘ 才贴靠
- **排除的 App**：游戏、远程桌面这类 App 在最前面时，Tessera 把快捷键让给它们
- **界面语言**：跟随系统、中文或英文
- **开机启动**、**设置导出 / 导入**

<p align="center">
  <img src="docs/images/settings-general-zh.png" alt="通用设置页" width="49%">
  <img src="docs/images/settings-drag-zh.png" alt="拖拽设置页" width="49%">
</p>

## 安装

系统要求：macOS 14（Sonoma）或更新，Apple 芯片或 Intel 芯片的 Mac 都可以。

1. 到 [Releases](https://github.com/maxiaoyancn/tessera/releases/latest) 下载 `Tessera-<版本>.zip`，解压后把 `Tessera.app` 拖进「应用程序」。
2. 第一次打开会被系统拦住，因为这个包没有经过 Apple 公证（作者没有付费开发者账号）。放行方法任选一种：
   - 打开「系统设置 → 隐私与安全」（macOS 27 以前叫「隐私与安全性」），在页面下方找到 Tessera 的提示，点「仍要打开」；
   - 或者在终端运行：
     ```bash
     xattr -dr com.apple.quarantine /Applications/Tessera.app
     ```
3. 授予权限：Tessera 要移动、缩放其他 App 的窗口，需要你允许它控制电脑。第一次打开时会弹出说明窗口，点「打开系统设置」，在「隐私与安全 → 设备控制和数据访问」（macOS 27 以前叫「隐私与安全性 → 辅助功能」）里打开 Tessera 的开关（列表里没有就点「+」，在「应用程序」里选 Tessera）。回到说明窗口，它会自己变成「准备好了」。

### 更新

下载新版的 zip，退出 Tessera，用新的 `Tessera.app` 替换「应用程序」里的旧版，再打开就行，不用重新授权。

> 为什么不用重新授权：Release 包用的是临时签名（ad-hoc），每个版本的签名指纹都不一样，所以 Tessera 的签名里写明「只认 Bundle ID `io.github.maxiaoyancn.tessera`」，系统按这个记授权，换了新版也认得。代价是：别的程序如果也自称这个 Bundle ID，系统也会把权限给它。只从本仓库的 Releases 下载就没有这个问题。
>
> 万一更新后快捷键和拖拽都不起作用，在终端运行 `tccutil reset Accessibility io.github.maxiaoyancn.tessera` 清掉旧的授权记录，再打开 Tessera 按提示授权一次。

## 常见问题

**为什么要「设备控制和数据访问」（辅助功能）权限？**
macOS 只允许有这个权限的 App 移动、缩放别的 App 的窗口，所有窗口管理工具都需要它。Tessera 只用它读写窗口的位置和大小，不读窗口里的内容，也不联网。

**能和其他窗口管理工具一起用吗？**
最好不要同时开：两边会抢同一套快捷键、同时响应拖拽。另外，macOS 15 起系统自带「把窗口拖到屏幕边缘平铺」，打开的话也会和 Tessera 的拖拽打架，可以在「系统设置 → 桌面与程序坞 → 窗口」里关掉其中一个。

**为什么有的窗口贴不满半屏？**
有些 App 规定了窗口的最小宽度，在小屏幕上可能比半屏还宽。这时 Tessera 会让窗口贴住目标那一侧的屏幕边，不会伸出屏幕。

**能把窗口挪到别的桌面（Space）吗？全屏窗口呢？**
都不行。macOS 没有给第三方 App 挪动 Space 的公开接口；全屏窗口 Tessera 不处理。

**快捷键不起作用？**
先看菜单栏图标的菜单里有没有「需要授权」的提示，有的话按上面的步骤授权。如果某个 App 在「排除的 App」里，它在最前面时 Tessera 会把快捷键让给它。

## 自动化

用 `open -g` 打开下面这些链接（`-g` 不会把 Tessera 切到前台），可以在脚本、Raycast、Alfred 里调 Tessera：

```bash
open -g "tessera://perform?action=leftHalf"      # 29 个动作，名字见 Sources/TesseraCore/LayoutAction.swift
open -g "tessera://perform?layout=中间一半"       # 自定义布局，按名字
open -g "tessera://perform?workspace=写代码"      # App 组合，按名字
```

## 开发

需要完整的 Xcode 16 或更新（只装命令行工具不够，设置界面用到的 SwiftUI 宏只有 Xcode 带）。第一次用 Xcode 要先接受许可协议：

```bash
sudo /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -license accept
```

常用命令：

```bash
# 跑单测（用 Xcode 的工具链，不改系统默认的开发工具路径）
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --scratch-path .build-xcode

# 构建并装进 /Applications（只编本机芯片，临时签名）
./scripts/install.sh

# 只构建不安装，产物在 build/app.noindex/Tessera.app
./scripts/build-app.sh

# 重新生成 README 里的图（设置截图用示例数据离屏渲染，不需要录屏权限）
build/app.noindex/Tessera.app/Contents/MacOS/Tessera --readme-images docs/images -AppleLanguages '(zh-Hans)'
build/app.noindex/Tessera.app/Contents/MacOS/Tessera --readme-images docs/images -AppleLanguages '(en)'

# 发版：按 VERSION 文件的版本号编通用二进制、打 zip、建 GitHub Release
./scripts/release.sh

# 启用 push 前的个人信息检查
git config core.hooksPath .githooks
```

代码分两部分：

- `Sources/TesseraCore`：纯逻辑，不依赖 AppKit，有单测。布局计算、多屏坐标换算、窗口引擎、拖拽区域判断、快捷键设置、自定义布局、App 组合、设置导入导出。
- `Sources/Tessera`：菜单栏 App。读写窗口（辅助功能接口）、全局快捷键（Carbon）、拖拽监听、菜单、设置界面。

需求文档见 [docs/spec.md](docs/spec.md)。

## 许可证

[MIT](LICENSE)
