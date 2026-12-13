import AppKit

// Tessera 入口。--snapshot <目录> 把引导界面渲染成 PNG（调试用）；--readme-images <目录> 生成 README 用的图。
MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    if let index = arguments.firstIndex(of: "--snapshot"), index + 1 < arguments.count {
        Snapshots.render(to: URL(fileURLWithPath: arguments[index + 1]))
        exit(0)
    }
    if let index = arguments.firstIndex(of: "--readme-images"), index + 1 < arguments.count {
        ReadmeImages.render(to: URL(fileURLWithPath: arguments[index + 1]))
        exit(0)
    }

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
