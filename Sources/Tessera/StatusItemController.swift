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
    var onPerform: ((ShortcutOwner) -> Void)?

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
            addHeader(group.title)
            for action in group.actions {
                addItem(title: action.title, owner: .action(action), combo: settings.shortcuts[action])
            }
        }

        if !settings.customLayouts.isEmpty {
            addHeader(L10n.text("group.custom"))
            for layout in settings.customLayouts {
                addItem(title: layout.name, owner: .customLayout(layout.id), combo: layout.shortcut)
            }
        }
        if !settings.workspaces.isEmpty {
            addHeader(L10n.text("group.workspaces"))
            for workspace in settings.workspaces {
                addItem(title: workspace.name, owner: .workspace(workspace.id), combo: workspace.shortcut)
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

    private func addHeader(_ title: String) {
        let header = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
    }

    private func addItem(title: String, owner: ShortcutOwner, combo: KeyCombo?) {
        let item = NSMenuItem(title: title, action: #selector(performAction(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = OwnerBox(owner)
        item.indentationLevel = 1
        item.isEnabled = permission.isTrusted
        if let combo, let equivalent = KeyEquivalents.menuEquivalent(for: combo) {
            item.keyEquivalent = equivalent.key
            item.keyEquivalentModifierMask = equivalent.modifiers
        }
        menu.addItem(item)
    }

    @objc private func performAction(_ sender: NSMenuItem) {
        guard let box = sender.representedObject as? OwnerBox else { return }
        onPerform?(box.owner)
    }

    @objc private func showOnboarding() { onShowOnboarding?() }
    @objc private func showSettings() { onShowSettings?() }

    @objc private func showAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }
}

/// 菜单项的 representedObject 要是对象，用它包一下 ShortcutOwner。
private final class OwnerBox: NSObject {
    let owner: ShortcutOwner
    init(_ owner: ShortcutOwner) { self.owner = owner }
}
