import Foundation

/// 一个快捷键属于谁：29 个动作之一、某个自定义布局、某个 App 组合。
public enum ShortcutOwner: Hashable, Sendable {
    case action(LayoutAction)
    case customLayout(UUID)
    case workspace(UUID)
}

/// 把三类快捷键放在一起：查撞键、列出要注册的全局快捷键。
public struct ShortcutRegistry {
    public var shortcuts: ShortcutMap
    public var customLayouts: [CustomLayout]
    public var workspaces: [Workspace]

    public init(shortcuts: ShortcutMap, customLayouts: [CustomLayout], workspaces: [Workspace]) {
        self.shortcuts = shortcuts
        self.customLayouts = customLayouts
        self.workspaces = workspaces
    }

    public var allBindings: [ShortcutOwner: KeyCombo] {
        var result: [ShortcutOwner: KeyCombo] = [:]
        for (action, combo) in shortcuts.bindings { result[.action(action)] = combo }
        for layout in customLayouts { if let combo = layout.shortcut { result[.customLayout(layout.id)] = combo } }
        for workspace in workspaces { if let combo = workspace.shortcut { result[.workspace(workspace.id)] = combo } }
        return result
    }

    /// 这个组合键被谁占了（不算 excluding 自己）；没人用返回 nil。
    public func owner(of combo: KeyCombo, excluding: ShortcutOwner? = nil) -> ShortcutOwner? {
        allBindings.first(where: { $0.value == combo && $0.key != excluding })?.key
    }
}
