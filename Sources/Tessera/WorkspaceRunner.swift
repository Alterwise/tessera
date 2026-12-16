import AppKit
import TesseraCore

/// 应用 App 组合、保存当前排布。
@MainActor
final class WorkspaceRunner {
    private let engine: WindowEngine
    private let settings: AppSettings

    /// 没开的 App 最多等这么久让它的窗口出现。
    private let launchTimeout: TimeInterval = 15

    init(engine: WindowEngine, settings: AppSettings) {
        self.engine = engine
        self.settings = settings
    }

    func apply(_ id: UUID) {
        guard let workspace = settings.workspaces.first(where: { $0.id == id }) else { return }
        Task { @MainActor in
            for rule in workspace.rules {
                // 没有固定位置的规则（布局被删了）不去打开 App。
                guard WorkspacePlanner.target(for: rule, displays: Displays.current(),
                                              customLayouts: settings.customLayouts) != nil,
                      let window = await frontWindow(of: rule.bundleID) else { continue }
                // 等窗口期间显示器可能插拔过，按最新的排布重新认屏（UUID、名字，都认不出就放主屏）。
                let displays = Displays.current()
                guard let target = WorkspacePlanner.target(for: rule, displays: displays,
                                                           customLayouts: settings.customLayouts) else { continue }
                switch target.placement {
                case let .action(action):
                    engine.perform(action, on: window, displays: displays, targetDisplay: target.display)
                case let .region(region):
                    engine.perform(region: region, on: window, displays: displays, targetDisplay: target.display)
                }
            }
        }
    }

    /// 保存当前排布：每个开着的普通 App 最前面那扇窗口。Tessera 自己和排除的 App 不记。按窗口从前到后的顺序。
    func captureCurrentArrangement() -> [WorkspaceRule] {
        let own = ProcessInfo.processInfo.processIdentifier
        let order = frontToBackPIDs()
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != own && !$0.isHidden }
            .filter { !settings.isExcluded($0.bundleIdentifier) && $0.bundleIdentifier != nil }
            .sorted { (order[$0.processIdentifier] ?? .max) < (order[$1.processIdentifier] ?? .max) }
        let snapshots = apps.compactMap { app -> WindowSnapshot? in
            guard let bundleID = app.bundleIdentifier, let window = AppWindows.front(of: app.processIdentifier) else { return nil }
            return WindowSnapshot(bundleID: bundleID, appName: app.localizedName ?? bundleID, frame: window.frame)
        }
        return engine.capture(snapshots, displays: Displays.current(), customLayouts: settings.customLayouts)
    }

    /// 记下现在的位置：组合里每个开着的 App，按它最前面那扇窗口现在所在的屏和位置更新；没开的（或窗口最小化了）保持原样。
    /// 返回更新后的规则，和没记上的 App 名字。
    func currentPositions(for rules: [WorkspaceRule]) -> (rules: [WorkspaceRule], missing: [String]) {
        var windows: [String: CGRect] = [:]
        var missing: [String] = []
        for rule in rules {
            if let app = NSRunningApplication.runningApplications(withBundleIdentifier: rule.bundleID).first,
               let window = AppWindows.front(of: app.processIdentifier) {
                windows[rule.bundleID] = window.frame
            } else {
                missing.append(rule.appName)
            }
        }
        let updated = engine.recapture(rules, windows: windows, displays: Displays.current(),
                                       customLayouts: settings.customLayouts)
        return (updated, missing)
    }

    /// 找到 App 最前面的窗口；App 没开就打开它，等窗口出现，最多等 launchTimeout 秒。
    private func frontWindow(of bundleID: String) async -> AXWindow? {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            if app.isHidden { app.unhide() }
            if let window = AppWindows.front(of: app.processIdentifier) { return window }
        } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            _ = try? await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
        } else {
            return nil
        }
        let deadline = Date().addingTimeInterval(launchTimeout)
        while Date() < deadline {
            try? await Task.sleep(nanoseconds: 300_000_000)
            if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first,
               let window = AppWindows.front(of: app.processIdentifier) {
                return window
            }
        }
        return nil
    }

    /// 屏幕上的窗口从前到后，每个进程第一次出现的位置。
    private func frontToBackPIDs() -> [pid_t: Int] {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return [:] }
        var order: [pid_t: Int] = [:]
        for (index, info) in list.enumerated() {
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t, order[pid] == nil else { continue }
            order[pid] = index
        }
        return order
    }
}
