import AppKit
import AppUpdater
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
        // App 组合页的预览和显示器菜单画的是「现在接着的屏和桌面」，截图时换成示例屏，不用本机的。
        Displays.sample = sampleDisplays(zh: zh)
        Spaces.sample = sampleDesktops
        defer { Displays.sample = nil; Spaces.sample = nil }
        let runner = WorkspaceRunner(engine: WindowEngine(), settings: settings)
        for tab in [SettingsTab.general, .drag, .custom, .workspaces] {
            if let data = settingsShot(tab, settings: settings, runner: runner) {
                write(data, "settings-\(tab.rawValue)-\(suffix)", directory)
            }
        }
        defaults.removePersistentDomain(forName: suiteName)
    }

    // MARK: - 示例数据

    /// 示例屏幕：主屏是一块 4K 外接屏，内建屏摆在它左边、底边对齐。坐标是 AppKit 的（主屏左下角为原点）。
    static func sampleDisplays(zh: Bool) -> [Display] {
        [
            Display(frame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                    visibleFrame: CGRect(x: 0, y: 0, width: 2560, height: 1415),
                    name: sampleExternalName, uuid: "SAMPLE-EXTERNAL"),
            Display(frame: CGRect(x: -1512, y: 0, width: 1512, height: 982),
                    visibleFrame: CGRect(x: -1512, y: 0, width: 1512, height: 949),
                    name: sampleBuiltInName(zh: zh), uuid: "SAMPLE-BUILTIN"),
        ]
    }

    /// 示例桌面：外接屏 3 个，内建屏 2 个。
    static let sampleDesktops = [
        DisplayDesktops(displayUUID: "SAMPLE-EXTERNAL", desktopUUIDs: ["SAMPLE-D1", "SAMPLE-D2", "SAMPLE-D3"],
                        currentUUID: "SAMPLE-D1"),
        DisplayDesktops(displayUUID: "SAMPLE-BUILTIN", desktopUUIDs: ["SAMPLE-D4", "SAMPLE-D5"], currentUUID: "SAMPLE-D4"),
    ]

    static let sampleExternalName = "4K Display"
    static func sampleBuiltInName(zh: Bool) -> String { zh ? "内建显示器" : "Built-in Display" }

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
                WorkspaceRule(bundleID: "com.microsoft.VSCode", appName: "Visual Studio Code",
                              displayName: sampleExternalName, displayUUID: "SAMPLE-EXTERNAL", desktopUUID: "SAMPLE-D2",
                              placement: .action(.leftTwoThirds)),
                WorkspaceRule(bundleID: "com.google.Chrome", appName: "Google Chrome",
                              displayName: sampleExternalName, displayUUID: "SAMPLE-EXTERNAL", desktopUUID: "SAMPLE-D2",
                              placement: .action(.rightThird)),
                WorkspaceRule(bundleID: "com.tinyspeck.slackmacgap", appName: "Slack",
                              displayName: sampleBuiltInName(zh: zh), displayUUID: "SAMPLE-BUILTIN",
                              placement: .action(.maximize)),
            ], shortcut: KeyCombo(keyCode: 0x12, modifiers: [.control, .option, .command])),
            Workspace(id: UUID(), name: zh ? "写文档" : "Writing", rules: [
                WorkspaceRule(bundleID: "com.apple.Notes", appName: "Notes", displayName: nil, placement: .customLayout(center.id)),
            ], shortcut: nil),
        ]
    }

    /// 截图用的更新控制器：不启动，不联网，也不读写用户自己的设置。
    static func sampleUpdates() -> UpdateController {
        UpdateController(options: Updates.options, localization: Updates.localization,
                         defaults: UserDefaults(suiteName: "io.github.maxiaoyancn.tessera.sample-updates") ?? .standard)
    }

    /// 设置窗口某一页的截图（不显示出来的窗口，连工具栏一起渲染）。
    static func settingsShot(_ tab: SettingsTab, settings: AppSettings, runner: WorkspaceRunner,
                             appearance: NSAppearance.Name = .aqua) -> Data? {
        let context = SettingsContext(settings: settings, permission: AccessibilityPermission(forcedTrusted: true),
                                      workspaceRunner: runner, updates: sampleUpdates(), onRecordingChanged: { _ in })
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
