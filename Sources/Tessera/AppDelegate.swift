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
    private lazy var workspaceRunner = WorkspaceRunner(engine: engine, settings: settings)
    private lazy var onboarding = OnboardingWindowController(permission: permission)
    private lazy var settingsWindow = SettingsWindowController(
        settings: settings, permission: permission, workspaceRunner: workspaceRunner,
        onRecordingChanged: { [weak self] recording in
            self?.hotkeys.setSuspended(recording, for: .recording)
        })

    func applicationDidFinishLaunching(_ notification: Notification) {
        performer.onNeedsPermission = { [weak self] in self?.onboarding.show() }
        performer.onWorkspace = { [weak self] id in self?.workspaceRunner.apply(id) }
        applyEngineSettings()
        settings.onEngineSettingsChanged = { [weak self] in self?.applyEngineSettings() }
        settings.onLanguageChanged = { [weak self] in
            self?.settingsWindow.languageChanged()
            self?.onboarding.languageChanged()
        }

        let statusItem = StatusItemController(permission: permission, settings: settings)
        statusItem.onShowOnboarding = { [weak self] in self?.onboarding.show() }
        statusItem.onShowSettings = { [weak self] in self?.settingsWindow.show() }
        statusItem.onShowAbout = { [weak self] in self?.settingsWindow.show(selecting: .about) }
        statusItem.onPerform = { [weak self] owner in self?.performer.perform(owner) }
        self.statusItem = statusItem

        hotkeys.onAction = { [weak self] owner in self?.performer.perform(owner) }
        hotkeys.register(settings.registry.allBindings)
        settings.onShortcutsChanged = { [weak self] in
            guard let self else { return }
            hotkeys.register(settings.registry.allBindings)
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

    /// 自动化入口，用 `open -g` 打开就不会把 Tessera 切到前台，脚本、Raycast、Alfred 都能调：
    /// - tessera://perform?action=<动作名>：对最前面的窗口执行 29 个动作之一
    /// - tessera://perform?layout=<自定义布局名>：套用自定义布局
    /// - tessera://perform?workspace=<App 组合名>：应用 App 组合
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard url.scheme == "tessera", url.host == "perform",
                  let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { continue }
            func value(_ name: String) -> String? { items.first(where: { $0.name == name })?.value }
            if let name = value("action"), let action = LayoutAction(rawValue: name) {
                performer.perform(.action(action))
            } else if let name = value("layout"), let layout = settings.customLayouts.first(where: { $0.name == name }) {
                performer.perform(.customLayout(layout.id))
            } else if let name = value("workspace"), let workspace = settings.workspaces.first(where: { $0.name == name }) {
                performer.perform(.workspace(workspace.id))
            }
        }
    }

    /// 把设置里和窗口引擎有关的项同步给引擎。
    private func applyEngineSettings() {
        engine.edgeSwitchEnabled = settings.edgeSwitchEnabled
        engine.gap = CGFloat(settings.gap)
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
