import AppKit

/// 菜单栏图标和菜单。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let permission: AccessibilityPermission
    private let menu = NSMenu()

    var onShowOnboarding: (() -> Void)?

    init(permission: AccessibilityPermission) {
        self.permission = permission
        super.init()
        statusItem.button?.image = StatusIcon.make()
        statusItem.button?.toolTip = "Tessera"
        menu.delegate = self
        statusItem.menu = menu
        rebuildMenu()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        if !permission.isTrusted {
            let warning = NSMenuItem(title: L10n.text("menu.needsPermission"), action: #selector(showOnboarding), keyEquivalent: "")
            warning.target = self
            warning.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
            menu.addItem(warning)
            menu.addItem(.separator())
        }

        let about = NSMenuItem(title: L10n.text("menu.about"), action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)

        let quit = NSMenuItem(title: L10n.text("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    @objc private func showOnboarding() {
        onShowOnboarding?()
    }

    @objc private func showAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }
}
