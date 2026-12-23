import AppKit
import TesseraCore

/// 菜单里的布局部分：29 个动作按分组列出，后面是自定义布局和 App 组合。
/// 菜单栏的菜单和 Dock 图标的右键菜单共用。
@MainActor
final class LayoutMenu: NSObject {
    private let permission: AccessibilityPermission
    private let settings: AppSettings
    private let onShowOnboarding: () -> Void
    private let onPerform: (ShortcutOwner) -> Void

    init(permission: AccessibilityPermission, settings: AppSettings,
         onShowOnboarding: @escaping () -> Void, onPerform: @escaping (ShortcutOwner) -> Void) {
        self.permission = permission
        self.settings = settings
        self.onShowOnboarding = onShowOnboarding
        self.onPerform = onPerform
    }

    func addItems(to menu: NSMenu) {
        if !permission.isTrusted {
            let warning = NSMenuItem(title: L10n.text("menu.needsPermission"), action: #selector(showOnboarding), keyEquivalent: "")
            warning.target = self
            warning.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
            menu.addItem(warning)
            menu.addItem(.separator())
        }

        for (index, group) in ActionGroup.allCases.enumerated() {
            addHeader(group.title, separated: index > 0, to: menu)
            for action in group.actions {
                addItem(title: action.title, image: LayoutGlyph.image(for: action), owner: .action(action),
                        combo: settings.shortcuts[action], to: menu)
            }
        }

        if !settings.customLayouts.isEmpty {
            addHeader(L10n.text("group.custom"), separated: true, to: menu)
            for layout in settings.customLayouts {
                addItem(title: layout.name, image: LayoutGlyph.image(for: layout.region), owner: .customLayout(layout.id),
                        combo: layout.shortcut, to: menu)
            }
        }
        if !settings.workspaces.isEmpty {
            addHeader(L10n.text("group.workspaces"), separated: true, to: menu)
            for workspace in settings.workspaces {
                addItem(title: workspace.name, image: NSImage(systemSymbolName: "rectangle.3.group", accessibilityDescription: nil),
                        owner: .workspace(workspace.id), combo: workspace.shortcut, to: menu)
            }
        }
    }

    /// 分组标题用系统的小标题样式（macOS 14 起有），组与组之间加分隔线。
    private func addHeader(_ title: String, separated: Bool, to menu: NSMenu) {
        if separated { menu.addItem(.separator()) }
        menu.addItem(NSMenuItem.sectionHeader(title: title))
    }

    private func addItem(title: String, image: NSImage?, owner: ShortcutOwner, combo: KeyCombo?, to menu: NSMenu) {
        let item = NSMenuItem(title: title, action: #selector(performAction(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = OwnerBox(owner)
        item.image = image
        item.isEnabled = permission.isTrusted
        if let combo, let equivalent = KeyEquivalents.menuEquivalent(for: combo) {
            item.keyEquivalent = equivalent.key
            item.keyEquivalentModifierMask = equivalent.modifiers
        }
        menu.addItem(item)
    }

    @objc private func performAction(_ sender: NSMenuItem) {
        guard let box = sender.representedObject as? OwnerBox else { return }
        onPerform(box.owner)
    }

    @objc private func showOnboarding() { onShowOnboarding() }
}

/// 菜单项的 representedObject 要是对象，用它包一下 ShortcutOwner。
private final class OwnerBox: NSObject {
    let owner: ShortcutOwner
    init(_ owner: ShortcutOwner) { self.owner = owner }
}
