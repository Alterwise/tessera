import CoreGraphics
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

/// 一扇窗口的快照，保存当前排布时用。frame 用辅助功能坐标。
public struct WindowSnapshot: Equatable, Sendable {
    public var bundleID: String
    public var appName: String
    public var frame: CGRect

    public init(bundleID: String, appName: String, frame: CGRect) {
        self.bundleID = bundleID
        self.appName = appName
        self.frame = frame
    }
}

/// 一条规则落到哪块屏、怎么摆。
public struct WorkspaceTarget: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case action(LayoutAction)
        case region(LayoutRegion)
    }

    public var display: Display
    public var placement: Kind

    public init(display: Display, placement: Kind) {
        self.display = display
        self.placement = placement
    }
}

public enum WorkspacePlanner {
    /// 规则对应的屏和摆法。那块屏没接就放主屏；位置无效（布局被删、居中这类没有固定位置的动作）返回 nil。
    public static func target(for rule: WorkspaceRule, displays: [Display], customLayouts: [CustomLayout]) -> WorkspaceTarget? {
        guard let display = displays.first(where: { !$0.name.isEmpty && $0.name == rule.displayName }) ?? displays.first else {
            return nil
        }
        switch rule.placement {
        case let .action(action):
            guard action.gridCell(portrait: false) != nil else { return nil }
            return WorkspaceTarget(display: display, placement: .action(action))
        case let .customLayout(id):
            guard let layout = customLayouts.first(where: { $0.id == id }) else { return nil }
            return WorkspaceTarget(display: display, placement: .region(layout.region))
        case let .region(region):
            return WorkspaceTarget(display: display, placement: .region(region))
        }
    }
}

public enum WorkspaceStorage {
    public static let key = "workspaces.v1"

    public static func load(from store: KeyValueStore) -> [Workspace] {
        guard let data = store.data(forKey: key),
              let workspaces = try? JSONDecoder().decode([Workspace].self, from: data) else { return [] }
        return workspaces
    }

    public static func save(_ workspaces: [Workspace], to store: KeyValueStore) {
        guard let data = try? JSONEncoder().encode(workspaces) else { return }
        store.set(data, forKey: key)
    }
}

extension WindowEngine {
    /// 保存当前排布：每扇窗口记成「哪块屏 + 什么位置」。正好落在某个布局（含间距，差几个点也算）上的记成那个布局，
    /// 落在自定义布局上的记成自定义布局，其余按可用区域的百分比记（保留三位小数）。
    public func capture(_ windows: [WindowSnapshot], displays: [Display], customLayouts: [CustomLayout]) -> [WorkspaceRule] {
        let space = CoordinateSpace(displays: displays)
        let fixedLayouts = LayoutAction.allCases.filter { $0.gridCell(portrait: false) != nil }
        return windows.compactMap { window in
            guard let display = space.display(containing: window.frame, among: displays) else { return nil }
            let visible = space.axRect(fromCocoa: display.visibleFrame)
            let placement: Placement
            if let action = fixedLayouts.first(where: { action in
                previewFrame(for: action, on: display, displays: displays).map { window.frame.isClose(to: $0, tolerance: 3) } ?? false
            }) {
                placement = .action(action)
            } else if let layout = customLayouts.first(where: {
                window.frame.isClose(to: withGap($0.region.clamped.rect(in: visible), in: visible), tolerance: 3)
            }) {
                placement = .customLayout(layout.id)
            } else {
                func fraction(_ value: CGFloat, _ total: CGFloat) -> Double { (Double(value / total) * 1000).rounded() / 1000 }
                placement = .region(LayoutRegion(
                    x: fraction(window.frame.minX - visible.minX, visible.width),
                    y: fraction(window.frame.minY - visible.minY, visible.height),
                    width: fraction(window.frame.width, visible.width),
                    height: fraction(window.frame.height, visible.height)).clamped)
            }
            return WorkspaceRule(bundleID: window.bundleID, appName: window.appName,
                                 displayName: display.name.isEmpty ? nil : display.name, placement: placement)
        }
    }
}
