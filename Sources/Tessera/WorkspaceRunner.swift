import AppKit
import Observation
import TesseraCore

/// 应用 App 组合、保存当前排布。
@MainActor
@Observable
final class WorkspaceRunner {
    @ObservationIgnored private let engine: WindowEngine
    @ObservationIgnored private let settings: AppSettings

    /// 每个组合上一次应用时没做成的事（没搬到桌面、中途停下……），设置里显示。没问题是空数组。
    private(set) var lastIssues: [UUID: [String]] = [:]
    /// 正在应用：搬窗口要模拟按住鼠标，同时只做一个组合。
    @ObservationIgnored private(set) var isApplying = false

    /// 没开的 App 最多等这么久让它的窗口出现。
    private let launchTimeout: TimeInterval = 15

    init(engine: WindowEngine, settings: AppSettings) {
        self.engine = engine
        self.settings = settings
    }

    /// 应用组合：每个 App 依次摆到它的屏和位置。选了桌面的，窗口不在那个桌面就按住它切过去（SpaceMover），再摆一次。
    /// 有窗口抓不住就跳过它的桌面、接着做；搬了没搬成就停下，后面的不再做。有问题在屏幕上方提示，也记在设置里。
    func apply(_ id: UUID) {
        guard let workspace = settings.workspaces.first(where: { $0.id == id }), !isApplying else { return }
        isApplying = true
        Task { @MainActor in
            defer { isApplying = false }
            var issues: [String] = []
            rules: for rule in workspace.rules {
                // 没有固定位置的规则（布局被删了）不去打开 App。
                guard WorkspacePlanner.target(for: rule, displays: Displays.current(),
                                              customLayouts: settings.customLayouts) != nil,
                      let window = await frontWindow(of: rule.bundleID) else { continue }
                let wantsDesktop = !(rule.desktopUUID ?? "").isEmpty
                // 要换桌面的，先把它叫到前台：系统会切到它所在的桌面，窗口看得见才抓得住。
                if wantsDesktop { await bringToFront(window) }
                // 等窗口期间显示器可能插拔过，按最新的排布重新认屏（UUID、名字，都认不出就放主屏）。
                let displays = Displays.current()
                guard let target = WorkspacePlanner.target(for: rule, displays: displays,
                                                           customLayouts: settings.customLayouts) else { continue }
                place(window, target, displays: displays)
                guard wantsDesktop else { continue }

                switch DesktopPlanner.target(for: rule, on: target.display, layout: Spaces.layout()) {
                case .unspecified:
                    break
                case .missing:
                    issues.append(L10n.format("workspaces.result.desktopMissing", rule.appName))
                case let .desktop(position):
                    let outcome = await moveToDesktop(window, desktopUUID: rule.desktopUUID ?? "", position: position)
                    switch outcome {
                    case .moved:
                        // 按住拖的时候窗口挪了一点，到了新桌面再摆一次。
                        place(window, target, displays: Displays.current())
                    case .noGrabPoint:
                        // 抓不住就不搬这一扇，窗口留在原桌面（屏和位置已经摆好），接着做后面的。
                        issues.append(L10n.format("workspaces.result.noGrab", rule.appName, position.number))
                    case .didNotSwitch, .didNotFollow:
                        // 搬了没搬成：停下，后面的不再搬、也不再摆，免得在不对的桌面上继续模拟操作。
                        issues.append(L10n.format("workspaces.result.failed", rule.appName, position.number))
                        break rules
                    }
                }
            }
            lastIssues[id] = issues
            if !issues.isEmpty {
                Toast.show(L10n.format("workspaces.result.title", workspace.name), lines: issues)
            }
        }
    }

    private func place(_ window: AXWindow, _ target: WorkspaceTarget, displays: [Display]) {
        switch target.placement {
        case let .action(action):
            engine.perform(action, on: window, displays: displays, targetDisplay: target.display)
        case let .region(region):
            engine.perform(region: region, on: window, displays: displays, targetDisplay: target.display)
        }
    }

    /// 把 App 叫到前台、窗口提到最前，等它出现在屏上（系统切到它所在的桌面），最多 1 秒。
    private func bringToFront(_ window: AXWindow) async {
        NSRunningApplication(processIdentifier: window.pid)?.activate()
        AXUIElementPerformAction(window.element, kAXRaiseAction as CFString)
        let id = Spaces.windowID(of: window)
        for _ in 0..<40 {
            if let id, isOnScreen(id) { break }
            try? await Task.sleep(nanoseconds: 25_000_000)
        }
        try? await Task.sleep(nanoseconds: 150_000_000)
    }

    private func isOnScreen(_ id: CGWindowID) -> Bool {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.contains { ($0[kCGWindowNumber as String] as? CGWindowID) == id }
    }

    /// 窗口已经摆到目标屏上（在那块屏当前的桌面），算出要往哪边切几格，按住它切过去。
    private func moveToDesktop(_ window: AXWindow, desktopUUID: String, position: DesktopPosition) async -> SpaceMover.Outcome {
        // 带上全屏 App 占的空间：⌃← / ⌃→ 也会经过它们，按几次要算进去。
        let layout = Spaces.layout(includeFullScreen: true)
        let onDisplay = layout.first { $0.displayUUID == position.displayUUID }?.desktopUUIDs ?? []
        let windowDesktop = Spaces.windowID(of: window).flatMap(Spaces.desktop(ofWindow:))
        let current = windowDesktop.flatMap { onDisplay.contains($0) ? $0 : nil }
            ?? Spaces.current(onDisplay: position.displayUUID)
        guard let current, let offset = DesktopPlanner.offset(from: current, to: desktopUUID, layout: layout) else {
            return .didNotSwitch
        }
        return await SpaceMover.move(window, offset: offset, displayUUID: position.displayUUID, target: desktopUUID)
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
            return WindowSnapshot(bundleID: bundleID, appName: app.localizedName ?? bundleID, frame: window.frame,
                                  desktopUUID: Spaces.windowID(of: window).flatMap(Spaces.desktop(ofWindow:)))
        }
        return engine.capture(snapshots, displays: Displays.current(), customLayouts: settings.customLayouts,
                              desktops: Spaces.layout())
    }

    /// 记下现在的位置：组合里每个开着的 App，按它最前面那扇窗口现在所在的屏和位置更新；没开的（或窗口最小化了）保持原样。
    /// 返回更新后的规则，和没记上的 App 名字。
    func currentPositions(for rules: [WorkspaceRule]) -> (rules: [WorkspaceRule], missing: [String]) {
        var windows: [String: CGRect] = [:]
        var desktops: [String: String] = [:]
        var missing: [String] = []
        for rule in rules {
            if let app = NSRunningApplication.runningApplications(withBundleIdentifier: rule.bundleID).first,
               let window = AppWindows.front(of: app.processIdentifier) {
                windows[rule.bundleID] = window.frame
                desktops[rule.bundleID] = Spaces.windowID(of: window).flatMap(Spaces.desktop(ofWindow:))
            } else {
                missing.append(rule.appName)
            }
        }
        let updated = engine.recapture(rules, windows: windows, desktops: desktops, displays: Displays.current(),
                                       customLayouts: settings.customLayouts, layout: Spaces.layout())
        return (updated, missing)
    }

    /// 找到 App 最前面的窗口；App 没开就打开它，等窗口出现，最多等 launchTimeout 秒。
    private func frontWindow(of bundleID: String) async -> AXWindow? {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            if app.isHidden { app.unhide() }
            if let window = AppWindows.front(of: app.processIdentifier) { return window }
            // 窗口都在别的桌面上时辅助功能接口看不到它们：叫到前台，系统会切过去。
            app.activate()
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
