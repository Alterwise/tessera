import AppKit
import SwiftUI

/// 承载设置界面的窗口。
@MainActor
final class SettingsWindowController {
    private let settings: AppSettings
    private let permission: AccessibilityPermission
    private let workspaceRunner: WorkspaceRunner
    private let onRecordingChanged: (Bool) -> Void
    private var window: NSWindow?

    init(settings: AppSettings, permission: AccessibilityPermission, workspaceRunner: WorkspaceRunner,
         onRecordingChanged: @escaping (Bool) -> Void) {
        self.settings = settings
        self.permission = permission
        self.workspaceRunner = workspaceRunner
        self.onRecordingChanged = onRecordingChanged
    }

    func show() {
        if window == nil {
            let view = SettingsView(settings: settings, permission: permission, workspaceRunner: workspaceRunner,
                                    onRecordingChanged: onRecordingChanged)
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = L10n.text("settings.windowTitle")
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// 界面语言换了以后更新窗口标题（界面内容自己会重建）。
    func languageChanged() {
        window?.title = L10n.text("settings.windowTitle")
    }
}
