import Foundation

/// App 组合里一条规则把窗口放到哪儿。
public enum Placement: Codable, Equatable, Sendable {
    case action(LayoutAction)
    case customLayout(UUID)
    case region(LayoutRegion)
}

/// App 组合里的一条规则：哪个 App、哪块屏（按显示器名字）、什么位置。
public struct WorkspaceRule: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var bundleID: String
    public var appName: String
    /// 显示器名字；nil 或者那块屏没接时放主屏。
    public var displayName: String?
    public var placement: Placement

    public init(id: UUID = UUID(), bundleID: String, appName: String, displayName: String?, placement: Placement) {
        self.id = id
        self.bundleID = bundleID
        self.appName = appName
        self.displayName = displayName
        self.placement = placement
    }
}

/// App 组合：一键把几个 App 摆到指定屏幕的指定位置。
public struct Workspace: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var rules: [WorkspaceRule]
    public var shortcut: KeyCombo?

    public init(id: UUID, name: String, rules: [WorkspaceRule], shortcut: KeyCombo?) {
        self.id = id
        self.name = name
        self.rules = rules
        self.shortcut = shortcut
    }
}
