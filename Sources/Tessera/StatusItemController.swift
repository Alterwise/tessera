import AppKit
import AppUpdater
import TesseraCore

/// 菜单栏图标和菜单：29 个动作按分组列出，旁边显示快捷键。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let layoutMenu: LayoutMenu
    private let updates: UpdateController

    var onShowSettings: (() -> Void)?
    var onShowAbout: (() -> Void)?

    init(layoutMenu: LayoutMenu, updates: UpdateController) {
        self.layoutMenu = layoutMenu
        self.updates = updates
        super.init()
        statusItem.button?.image = StatusIcon.make()
        statusItem.button?.toolTip = "Tessera"
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        rebuildMenu()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        layoutMenu.addItems(to: menu)

        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: L10n.text("menu.settings"), action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.image = symbol("gearshape")
        menu.addItem(settingsItem)
        let about = NSMenuItem(title: L10n.text("menu.about"), action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        about.image = symbol("info.circle")
        menu.addItem(about)
        // 查到新版以后，这一项直接写新版本号。
        let title = updates.availableVersion.map { L10n.format("menu.updateAvailable", $0) } ?? L10n.text("menu.checkForUpdates")
        let update = NSMenuItem(title: title, action: #selector(checkForUpdates), keyEquivalent: "")
        update.target = self
        update.image = symbol("arrow.down.circle")
        menu.addItem(update)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: L10n.text("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.image = symbol("power")
        menu.addItem(quit)
    }

    private func symbol(_ name: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)
    }

    @objc private func showSettings() { onShowSettings?() }

    /// 「关于 Tessera」打开设置里的关于页：版本、作者联系方式、源代码都在那儿。
    @objc private func showAbout() { onShowAbout?() }

    @objc private func checkForUpdates() { updates.checkNow() }
}
