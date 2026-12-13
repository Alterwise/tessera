import AppKit
import SwiftUI

/// 承载设置界面的窗口。
@MainActor
final class SettingsWindowController {
    private let settings: AppSettings
    private let permission: AccessibilityPermission
    private let onRecordingChanged: (Bool) -> Void
    private var window: NSWindow?

    init(settings: AppSettings, permission: AccessibilityPermission, onRecordingChanged: @escaping (Bool) -> Void) {
        self.settings = settings
        self.permission = permission
        self.onRecordingChanged = onRecordingChanged
    }

    func show() {
        if window == nil {
            let view = SettingsView(settings: settings, permission: permission, onRecordingChanged: onRecordingChanged)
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
}
