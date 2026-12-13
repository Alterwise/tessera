import AppKit
import TesseraCore

/// 把「执行某动作」落到当前最前面的窗口上。快捷键和菜单栏都走这里。
@MainActor
final class ActionPerformer {
    private let engine: WindowEngine
    private let settings: AppSettings
    private let permission: AccessibilityPermission
    var onNeedsPermission: (() -> Void)?

    init(engine: WindowEngine, settings: AppSettings, permission: AccessibilityPermission) {
        self.engine = engine
        self.settings = settings
        self.permission = permission
    }

    var onWorkspace: ((UUID) -> Void)?

    func perform(_ owner: ShortcutOwner) {
        switch owner {
        case let .action(action): perform(action)
        case let .customLayout(id): performCustomLayout(id)
        case let .workspace(id):
            guard permission.isTrusted else { onNeedsPermission?(); return }
            onWorkspace?(id)
        }
    }

    func perform(_ action: LayoutAction) {
        guard let window = frontWindow() else { return }
        engine.perform(action, on: window, displays: Displays.current())
    }

    func performCustomLayout(_ id: UUID) {
        guard let layout = settings.customLayouts.first(where: { $0.id == id }), let window = frontWindow() else { return }
        engine.perform(region: layout.region, on: window, displays: Displays.current())
    }

    /// 最前面那个可以挪的窗口；没权限时弹授权引导。
    private func frontWindow() -> AXWindow? {
        guard permission.isTrusted else {
            onNeedsPermission?()
            return nil
        }
        guard let window = FocusedWindow.current(), !window.isFullScreen,
              !settings.isExcluded(window.bundleIdentifier) else { return nil }
        return window
    }
}
