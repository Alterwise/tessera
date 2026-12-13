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

    func perform(_ action: LayoutAction) {
        guard permission.isTrusted else {
            onNeedsPermission?()
            return
        }
        guard let window = FocusedWindow.current(), !window.isFullScreen,
              !settings.isExcluded(window.bundleIdentifier) else { return }
        engine.perform(action, on: window, displays: Displays.current())
    }
}
