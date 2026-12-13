import AppKit
import SwiftUI
import TesseraCore

/// 生成 README 用的图（tessera --readme-images <目录> [-AppleLanguages '(zh-Hans)']）：
/// 设置界面截图（示例数据、离屏渲染，不需要录屏权限，也不碰用户自己的设置）和几张功能示意图
/// （浅色、深色各一套，见 ReadmeIllustrations）。
@MainActor
enum ReadmeImages {
    static func render(to directory: URL) {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let zh = Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true
        let suffix = zh ? "zh" : "en"

        write(ReadmeIllustrations.icon(), "icon", directory)
        for theme in [ReadmeIllustrations.light, ReadmeIllustrations.dark] {
            write(ReadmeIllustrations.hero(theme), "hero-\(theme.name)", directory)
            write(ReadmeIllustrations.layouts(theme), "layouts-\(theme.name)-\(suffix)", directory)
            write(ReadmeIllustrations.drag(theme), "drag-\(theme.name)", directory)
            write(ReadmeIllustrations.edgeSwitch(theme), "edge-switch-\(theme.name)", directory)
        }

        let suiteName = "io.github.maxiaoyancn.tessera.readme-images"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.removePersistentDomain(forName: suiteName)
        let settings = AppSettings(defaults: defaults)
        fillSampleData(settings, zh: zh)
        let runner = WorkspaceRunner(engine: WindowEngine(), settings: settings)
        for tab in [SettingsTab.general, .drag, .custom, .workspaces] {
            if let data = settingsShot(tab, settings: settings, runner: runner) {
                write(data, "settings-\(tab.rawValue)-\(suffix)", directory)
            }
        }
        defaults.removePersistentDomain(forName: suiteName)
    }

    // MARK: - 示例数据

    static func fillSampleData(_ settings: AppSettings, zh: Bool) {
        settings.gap = 8
        let center = CustomLayout(id: UUID(), name: zh ? "中间一半" : "Center Half",
                                  region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1),
                                  shortcut: KeyCombo(keyCode: 0x08, modifiers: [.control, .option, .shift]))
        let left40 = CustomLayout(id: UUID(), name: zh ? "左 40%" : "Left 40%",
                                  region: LayoutRegion(x: 0, y: 0, width: 5.0 / 12, height: 1), shortcut: nil)
        settings.customLayouts = [center, left40]
        settings.workspaces = [
            Workspace(id: UUID(), name: zh ? "写代码" : "Coding", rules: [
                WorkspaceRule(bundleID: "com.microsoft.VSCode", appName: "Visual Studio Code", displayName: nil,
                              placement: .action(.leftTwoThirds)),
                WorkspaceRule(bundleID: "com.google.Chrome", appName: "Google Chrome", displayName: nil,
                              placement: .action(.rightThird)),
                WorkspaceRule(bundleID: "com.tinyspeck.slackmacgap", appName: "Slack", displayName: "4K Display",
                              placement: .action(.maximize)),
            ], shortcut: KeyCombo(keyCode: 0x12, modifiers: [.control, .option, .command])),
            Workspace(id: UUID(), name: zh ? "写文档" : "Writing", rules: [
                WorkspaceRule(bundleID: "com.apple.Notes", appName: "Notes", displayName: nil, placement: .customLayout(center.id)),
            ], shortcut: nil),
        ]
    }

    /// 设置窗口某一页的截图（不显示出来的窗口，连工具栏一起渲染）。
    static func settingsShot(_ tab: SettingsTab, settings: AppSettings, runner: WorkspaceRunner,
                             appearance: NSAppearance.Name = .aqua) -> Data? {
        let context = SettingsContext(settings: settings, permission: AccessibilityPermission(forcedTrusted: true),
                                      workspaceRunner: runner, onRecordingChanged: { _ in })
        let window = ScreenshotWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        SettingsWindowController.configure(window, context: context, selected: tab)
        return WindowCapture.png(of: window)
    }

    private static func write(_ data: Data, _ name: String, _ directory: URL) {
        let url = directory.appendingPathComponent("\(name).png")
        try? data.write(to: url)
        print("wrote \(name).png")
    }
}
