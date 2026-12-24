import AppKit
import AppUpdater

// Tessera 入口。--snapshot <目录> 把引导界面渲染成 PNG（调试用）；--readme-images <目录> 生成 README 用的图。
MainActor.assumeIsolated {
    // 更新换好文件以后，旧版的程序会带着参数再跑一次，负责打开新版；发版时也用它验更新包。都不是正常启动。
    UpdateHelper.runIfRequested()
    UpdateVerifier.runIfRequested(Updates.options)

    let arguments = CommandLine.arguments
    if let index = arguments.firstIndex(of: "--snapshot"), index + 1 < arguments.count {
        Snapshots.render(to: URL(fileURLWithPath: arguments[index + 1]))
        unregisterBuildCopy()
        exit(0)
    }
    if let index = arguments.firstIndex(of: "--readme-images"), index + 1 < arguments.count {
        ReadmeImages.render(to: URL(fileURLWithPath: arguments[index + 1]))
        unregisterBuildCopy()
        exit(0)
    }

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    delegate.applyDockIconAtLaunch()
    app.run()
}

/// 截图模式一般直接运行构建产物（build/app.noindex/Tessera.app），系统会顺手把它登记成一个 App，
/// 出现在「打开方式」里，tessera:// 链接也可能交给它。跑完从登记里撤掉。
/// 只处理 .noindex 目录里的构建产物，装在「应用程序」里的那份不动。
private func unregisterBuildCopy() {
    let bundlePath = Bundle.main.bundleURL.path
    guard bundlePath.contains(".noindex/") else { return }
    let process = Process()
    process.executableURL = URL(fileURLWithPath:
        "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister")
    process.arguments = ["-u", bundlePath]
    try? process.run()
    process.waitUntilExit()
}
