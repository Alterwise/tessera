import AppKit
import SwiftUI
import TesseraCore

/// 调试用：把界面渲染成 PNG（tessera --snapshot <目录>），不需要录屏权限也能检查布局和文案。
/// 渲染授权引导的两种状态，和设置窗口每一页的浅色、深色两种外观（示例数据，不碰用户自己的设置）。
@MainActor
enum Snapshots {
    static func render(to directory: URL) {
        _ = NSApplication.shared // 界面里用到 NSApp（App 图标），先把它建出来
        NSApp.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let language = Bundle.main.preferredLocalizations.first ?? "en"

        for trusted in [false, true] {
            let view = OnboardingView(isTrusted: trusted, onOpenSettings: {}, onDone: {})
            write(onboardingShot(view), "onboarding-\(trusted ? "ready" : "waiting")-\(language)", directory)
        }

        let suiteName = "io.github.maxiaoyancn.tessera.snapshots"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.removePersistentDomain(forName: suiteName)
        let settings = AppSettings(defaults: defaults)
        ReadmeImages.fillSampleData(settings, zh: language.hasPrefix("zh"))
        let runner = WorkspaceRunner(engine: WindowEngine(), settings: settings)
        for tab in SettingsTab.allCases {
            for (appearance, name) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
                let data = ReadmeImages.settingsShot(tab, settings: settings, runner: runner, appearance: appearance)
                write(data, "settings-\(tab.rawValue)-\(name)-\(language)", directory)
            }
        }
        defaults.removePersistentDomain(forName: suiteName)
    }

    /// 和 OnboardingWindowController 一样的窗口样式：标题栏透明，内容铺满。
    private static func onboardingShot(_ view: OnboardingView) -> Data? {
        let host = NSHostingView(rootView: view)
        let window = ScreenshotWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                                      backing: .buffered, defer: false)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = host
        window.setContentSize(host.fittingSize)
        return WindowCapture.png(of: window)
    }

    private static func write(_ data: Data?, _ name: String, _ directory: URL) {
        guard let data else {
            print("snapshot failed: \(name)")
            return
        }
        let url = directory.appendingPathComponent("\(name).png")
        try? data.write(to: url)
        print("wrote \(url.path)")
    }
}
