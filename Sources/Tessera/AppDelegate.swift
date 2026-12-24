import AppKit
import AppUpdater
import TesseraCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let permission = AccessibilityPermission()
    private let settings = AppSettings()
    private let engine = WindowEngine()
    private let hotkeys = HotkeyCenter()
    private let dockIcon = DockIcon()
    private var recentApps = RecentApps(own: ProcessInfo.processInfo.processIdentifier)
    private var statusItem: StatusItemController?
    private lazy var performer = ActionPerformer(
        engine: engine, settings: settings, permission: permission,
        targetApp: { [weak self] trigger in
            self?.recentApps.target(for: trigger, frontmost: NSWorkspace.shared.frontmostApplication?.processIdentifier)
        })
    private lazy var dragSnap = DragSnapController(engine: engine, settings: settings)
    private lazy var workspaceRunner = WorkspaceRunner(engine: engine, settings: settings)
    private lazy var onboarding = OnboardingWindowController(permission: permission)
    private let updates = UpdateController(options: Updates.options, localization: Updates.localization)
    private lazy var statusLayoutMenu = makeLayoutMenu(trigger: .frontmost)
    private lazy var dockLayoutMenu = makeLayoutMenu(trigger: .dockMenu)
    private lazy var settingsWindow = SettingsWindowController(
        settings: settings, permission: permission, workspaceRunner: workspaceRunner, updates: updates,
        onRecordingChanged: { [weak self] recording in
            self?.hotkeys.setSuspended(recording, for: .recording)
        })

    /// main.swift 在 App 跑起来之前调。
    func applyDockIconAtLaunch() {
        dockIcon.applyAtLaunch(visible: settings.showInDock)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        performer.onNeedsPermission = { [weak self] in self?.onboarding.show() }
        performer.onWorkspace = { [weak self] id in self?.workspaceRunner.apply(id) }
        applyEngineSettings()
        settings.onEngineSettingsChanged = { [weak self] in self?.applyEngineSettings() }
        settings.onLanguageChanged = { [weak self] in
            guard let self else { return }
            settingsWindow.languageChanged()
            onboarding.languageChanged()
            dockIcon.rebuildMainMenu(visible: settings.showInDock)
        }

        let statusItem = StatusItemController(layoutMenu: statusLayoutMenu, updates: updates)
        statusItem.onShowSettings = { [weak self] in self?.settingsWindow.show() }
        statusItem.onShowAbout = { [weak self] in self?.settingsWindow.show(selecting: .about) }
        self.statusItem = statusItem

        dockIcon.onShowSettings = { [weak self] in self?.settingsWindow.show() }
        dockIcon.onShowAbout = { [weak self] in self?.settingsWindow.show(selecting: .about) }
        dockIcon.onCheckForUpdates = { [weak self] in self?.updates.checkNow() }
        settings.onShowInDockChanged = { [weak self] in
            guard let self else { return }
            dockIcon.setVisible(settings.showInDock)
        }

        hotkeys.onAction = { [weak self] owner in self?.performer.perform(owner) }
        if !UpdateDebug.isActive { hotkeys.register(settings.registry.allBindings) }
        settings.onShortcutsChanged = { [weak self] in
            guard let self else { return }
            hotkeys.register(settings.registry.allBindings)
        }

        // 排除的 App 到最前面时，把快捷键让给它；顺便记下最近用的是哪个 App（Dock 右键菜单要用）。
        if let front = NSWorkspace.shared.frontmostApplication {
            recentApps.activated(front.processIdentifier)
        }
        observeApps(NSWorkspace.didActivateApplicationNotification) { [weak self] pid in
            self?.recentApps.activated(pid)
            self?.updateExclusion()
        }
        observeApps(NSWorkspace.didTerminateApplicationNotification) { [weak self] pid in
            self?.recentApps.terminated(pid)
        }
        settings.onExclusionsChanged = { [weak self] in self?.updateExclusion() }
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: nil, queue: .main
        ) { [weak self] _ in
            // 等窗口真的关掉再看还剩哪些：换界面语言时引导窗口会关掉马上重开，那不算。
            DispatchQueue.main.async { self?.returnToRecentApp() }
        }
        updateExclusion()

        // 鼠标的全局监听要在拿到辅助功能权限之后装才有效。
        permission.onChange = { [weak self] _ in self?.updateDragSnapping() }
        permission.startMonitoring()
        updateDragSnapping()

        if !permission.isTrusted, !UpdateDebug.isActive {
            onboarding.show()
        }

        // 正在拖窗口、摆 App 组合、开着文件面板时，不弹更新提示也不安装。
        updates.isBusy = { [weak self] in
            guard let self else { return false }
            return NSEvent.pressedMouseButtons != 0 || workspaceRunner.isApplying || NSApp.modalWindow != nil
        }
        updates.onUpdated = { version in Toast.show(L10n.format("update.done", version), lines: [], seconds: 4) }
        updates.start()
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

    /// 点 Dock 图标：打开设置窗口。不在 Dock 里时按系统默认处理。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard settings.showInDock else { return true }
        settingsWindow.show()
        return false
    }

    /// 右键 Dock 图标：直接列布局。
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        guard settings.showInDock else { return nil }
        let menu = NSMenu()
        menu.autoenablesItems = false
        dockLayoutMenu.addItems(to: menu)
        return menu
    }

    private func makeLayoutMenu(trigger: ArrangeTrigger) -> LayoutMenu {
        LayoutMenu(permission: permission, settings: settings,
                   onShowOnboarding: { [weak self] in self?.onboarding.show() },
                   onPerform: { [weak self] owner in self?.performer.perform(owner, from: trigger) })
    }

    private func observeApps(_ name: Notification.Name, _ handler: @escaping @MainActor (pid_t) -> Void) {
        NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            MainActor.assumeIsolated { handler(app.processIdentifier) }
        }
    }

    /// 关掉最后一个 Tessera 窗口后，回到刚才在用的 App。不然最前面还是 Tessera，快捷键没有窗口可摆。
    private func returnToRecentApp() {
        // 设置、授权引导、导入导出的文件面板都有标题栏；预览框和屏幕上方的提示没有，不算。
        let hasOpenWindow = NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
        let pid = recentApps.appToReturnTo(isActive: NSApp.isActive, hasOpenWindow: hasOpenWindow) { pid in
            guard let app = NSRunningApplication(processIdentifier: pid) else { return false }
            return !app.isTerminated && !app.isHidden
        }
        guard let pid, let app = NSRunningApplication(processIdentifier: pid) else { return }
        NSApp.yieldActivation(to: app)
        app.activate(from: .current)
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
