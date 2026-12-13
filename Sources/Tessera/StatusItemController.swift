import AppKit
import TesseraCore

/// 菜单栏图标和菜单：29 个动作按分组列出，旁边显示快捷键。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let permission: AccessibilityPermission
    private let settings: AppSettings
    private let menu = NSMenu()

    var onShowOnboarding: (() -> Void)?
    var onShowSettings: (() -> Void)?
    var onPerform: ((LayoutAction) -> Void)?

    init(permission: AccessibilityPermission, settings: AppSettings) {
        self.permission = permission
        self.settings = settings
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
        if !permission.isTrusted {
            let warning = NSMenuItem(title: L10n.text("menu.needsPermission"), action: #selector(showOnboarding), keyEquivalent: "")
            warning.target = self
            warning.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
            menu.addItem(warning)
            menu.addItem(.separator())
        }

        for group in ActionGroup.allCases {
            let header = NSMenuItem(title: group.title, action: nil, keyEquivalent: "")
            header.isEnabled = false
            menu.addItem(header)
            for action in group.actions {
                let item = NSMenuItem(title: action.title, action: #selector(performAction(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = action.rawValue
                item.indentationLevel = 1
                item.isEnabled = permission.isTrusted
                if let combo = settings.shortcuts[action], let equivalent = KeyEquivalents.menuEquivalent(for: combo) {
                    item.keyEquivalent = equivalent.key
                    item.keyEquivalentModifierMask = equivalent.modifiers
                }
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: L10n.text("menu.settings"), action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        let about = NSMenuItem(title: L10n.text("menu.about"), action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.text("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func performAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = LayoutAction(rawValue: raw) else { return }
        onPerform?(action)
    }

    @objc private func showOnboarding() { onShowOnboarding?() }
    @objc private func showSettings() { onShowSettings?() }

    @objc private func showAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }
}
