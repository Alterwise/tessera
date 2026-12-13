import AppKit
import TesseraCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let permission = AccessibilityPermission()
    private let settings = AppSettings()
    private let engine = WindowEngine()
    private let hotkeys = HotkeyCenter()
    private var statusItem: StatusItemController?
    private lazy var performer = ActionPerformer(engine: engine, settings: settings, permission: permission)
    private lazy var dragSnap = DragSnapController(engine: engine, settings: settings)
    private lazy var onboarding = OnboardingWindowController(permission: permission)
    private lazy var settingsWindow = SettingsWindowController(
        settings: settings, permission: permission,
        onRecordingChanged: { [weak self] recording in
            self?.hotkeys.setSuspended(recording, for: .recording)
        })

    func applicationDidFinishLaunching(_ notification: Notification) {
        performer.onNeedsPermission = { [weak self] in self?.onboarding.show() }

        let statusItem = StatusItemController(permission: permission, settings: settings)
        statusItem.onShowOnboarding = { [weak self] in self?.onboarding.show() }
        statusItem.onShowSettings = { [weak self] in self?.settingsWindow.show() }
        statusItem.onPerform = { [weak self] action in self?.performer.perform(action) }
        self.statusItem = statusItem

        hotkeys.onAction = { [weak self] action in self?.performer.perform(action) }
        hotkeys.register(settings.shortcuts.bindings)
        settings.onShortcutsChanged = { [weak self] in
            guard let self else { return }
            hotkeys.register(settings.shortcuts.bindings)
        }

        // 排除的 App 到最前面时，把快捷键让给它。
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateExclusion() }
        }
        settings.onExclusionsChanged = { [weak self] in self?.updateExclusion() }
        updateExclusion()

        // 鼠标的全局监听要在拿到辅助功能权限之后装才有效。
        permission.onChange = { [weak self] _ in self?.updateDragSnapping() }
        permission.startMonitoring()
        updateDragSnapping()

        if !permission.isTrusted {
            onboarding.show()
        }
    }

    private func updateExclusion() {
        let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        hotkeys.setSuspended(settings.isExcluded(front), for: .excludedAppActive)
    }

    private func updateDragSnapping() {
        if permission.isTrusted {
            dragSnap.stop()
            dragSnap.start()
        } else {
            dragSnap.stop()
        }
    }
}
