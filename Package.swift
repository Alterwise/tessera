// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tessera",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Tessera", targets: ["Tessera"]),
        .executable(name: "update-signer", targets: ["UpdateSigner"]),
    ],
    targets: [
        // 纯逻辑：布局计算、坐标换算、窗口引擎、拖拽区域判断、快捷键设置。不依赖 AppKit，可单测。
        .target(name: "TesseraCore"),
        // 菜单栏 App：辅助功能适配、全局热键、拖拽监听、菜单、设置窗口。
        .executableTarget(
            name: "Tessera",
            dependencies: ["TesseraCore", "AppUpdater"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // 检查更新和安装更新。Tessera 和 Pictor 两个仓库里是同一份，改了要一起改。
        .target(name: "AppUpdater"),
        // 发版工具，不进 App：生成签名密钥、给更新包签名。
        .executableTarget(name: "UpdateSigner", dependencies: ["AppUpdater"]),
        .testTarget(name: "TesseraCoreTests", dependencies: ["TesseraCore"]),
        .testTarget(name: "AppUpdaterTests", dependencies: ["AppUpdater"]),
    ]
)
