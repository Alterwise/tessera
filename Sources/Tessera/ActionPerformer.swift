import AppKit
import TesseraCore

/// 把「执行某动作」落到当前最前面的窗口上。快捷键、菜单栏和 Dock 右键菜单都走这里。
@MainActor
final class ActionPerformer {
    private let engine: WindowEngine
    private let settings: AppSettings
    private let permission: AccessibilityPermission
    /// 该摆哪个 App 的窗口（进程号）；nil 表示没有。
    private let targetApp: (ArrangeTrigger) -> pid_t?
    var onNeedsPermission: (() -> Void)?

    init(engine: WindowEngine, settings: AppSettings, permission: AccessibilityPermission,
         targetApp: @escaping (ArrangeTrigger) -> pid_t?) {
        self.engine = engine
        self.settings = settings
        self.permission = permission
        self.targetApp = targetApp
    }

    var onWorkspace: ((UUID) -> Void)?

    func perform(_ owner: ShortcutOwner, from trigger: ArrangeTrigger = .frontmost) {
        switch owner {
        case let .action(action): perform(action, from: trigger)
        case let .customLayout(id): performCustomLayout(id, from: trigger)
        case let .workspace(id):
            guard permission.isTrusted else { onNeedsPermission?(); return }
            onWorkspace?(id)
        }
    }

    private func perform(_ action: LayoutAction, from trigger: ArrangeTrigger) {
        guard let window = targetWindow(for: trigger) else { return }
        engine.perform(action, on: window, displays: Displays.current())
    }

    private func performCustomLayout(_ id: UUID, from trigger: ArrangeTrigger) {
        guard let layout = settings.customLayouts.first(where: { $0.id == id }),
              let window = targetWindow(for: trigger) else { return }
        engine.perform(region: layout.region, on: window, displays: Displays.current())
    }

    /// 要摆的那个窗口；没权限时弹授权引导。
    private func targetWindow(for trigger: ArrangeTrigger) -> AXWindow? {
        guard permission.isTrusted else {
            onNeedsPermission?()
            return nil
        }
        guard let app = targetApp(trigger), let window = FocusedWindow.of(app), !window.isFullScreen,
              !settings.isExcluded(window.bundleIdentifier) else { return nil }
        return window
    }
}
