import CoreGraphics
import Foundation

/// App 组合里一条规则把窗口放到哪儿。
public enum Placement: Codable, Equatable, Sendable {
    case action(LayoutAction)
    case customLayout(UUID)
    case region(LayoutRegion)
}

/// App 组合里的一条规则：哪个 App、哪块屏、什么位置。
/// 屏先按 UUID 认（同一块显示器重新插拔后不变，同型号的两块也分得清），认不出再按名字；都没有就放主屏。
public struct WorkspaceRule: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var bundleID: String
    public var appName: String
    /// 显示器名字；nil 表示放主屏。也用来在 UUID 对不上（换了同型号的屏）时兜底。
    public var displayName: String?
    /// 显示器 UUID。0.1.7 之前存的组合没有这一项，读出来是 nil，按名字认屏，不用迁移。
    public var displayUUID: String?
    /// 桌面（Space）的 UUID：窗口要放在那块屏的哪个桌面。nil 表示不管桌面，窗口留在它现在所在的桌面。
    public var desktopUUID: String?
    public var placement: Placement

    public init(id: UUID = UUID(), bundleID: String, appName: String, displayName: String?, displayUUID: String? = nil,
                desktopUUID: String? = nil, placement: Placement) {
        self.id = id
        self.bundleID = bundleID
        self.appName = appName
        self.displayName = displayName
        self.displayUUID = displayUUID
        self.desktopUUID = desktopUUID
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
    /// 窗口所在桌面的 UUID；读不到为 nil。
    public var desktopUUID: String?

    public init(bundleID: String, appName: String, frame: CGRect, desktopUUID: String? = nil) {
        self.bundleID = bundleID
        self.appName = appName
        self.frame = frame
        self.desktopUUID = desktopUUID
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
    /// 规则记的那块屏现在没接，改放到了主屏。
    public var isFallback: Bool

    public init(display: Display, placement: Kind, isFallback: Bool = false) {
        self.display = display
        self.placement = placement
        self.isFallback = isFallback
    }
}

public enum WorkspacePlanner {
    /// 规则对应的屏和摆法。那块屏没接就放主屏（标成回退）；位置无效（布局被删、居中这类没有固定位置的动作）返回 nil。
    public static func target(for rule: WorkspaceRule, displays: [Display], customLayouts: [CustomLayout]) -> WorkspaceTarget? {
        guard let (display, isFallback) = display(for: rule, among: displays) else { return nil }
        switch rule.placement {
        case let .action(action):
            guard action.gridCell(portrait: false) != nil else { return nil }
            return WorkspaceTarget(display: display, placement: .action(action), isFallback: isFallback)
        case let .customLayout(id):
            guard let layout = customLayouts.first(where: { $0.id == id }) else { return nil }
            return WorkspaceTarget(display: display, placement: .region(layout.region), isFallback: isFallback)
        case let .region(region):
            return WorkspaceTarget(display: display, placement: .region(region), isFallback: isFallback)
        }
    }

    /// 规则落到哪块屏：先按 UUID，再按名字（同名的几块取最左边那块），都认不出就放主屏（displays 的第一块）。
    /// 规则本来就没记屏的放主屏，不算回退。一块屏都没有时返回 nil。
    public static func display(for rule: WorkspaceRule, among displays: [Display]) -> (display: Display, isFallback: Bool)? {
        guard let primary = displays.first else { return nil }
        func leftmost(_ candidates: [Display]) -> Display? {
            candidates.min { ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY) }
        }
        let name = rule.displayName ?? ""
        if let uuid = rule.displayUUID, !uuid.isEmpty {
            // 个别没有序列号的同型号显示器会报同一个 UUID：这时再看名字，还分不出就取最左边那块。
            let sameUUID = displays.filter { $0.uuid == uuid }
            if let match = leftmost(sameUUID.filter { !name.isEmpty && $0.name == name }) ?? leftmost(sameUUID) {
                return (match, false)
            }
        }
        if !name.isEmpty, let match = leftmost(displays.filter { $0.name == name }) {
            return (match, false)
        }
        let specified = !(rule.displayUUID ?? "").isEmpty || !(rule.displayName ?? "").isEmpty
        return (primary, specified)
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
    /// desktops 给了的话，窗口所在的桌面也记下（只记在它那块屏上的）。
    public func capture(_ windows: [WindowSnapshot], displays: [Display], customLayouts: [CustomLayout],
                        desktops: [DisplayDesktops] = []) -> [WorkspaceRule] {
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
            let desktop = window.desktopUUID.flatMap { uuid in
                DesktopPlanner.desktops(on: display, layout: desktops).contains(where: { $0.uuid == uuid }) ? uuid : nil
            }
            return WorkspaceRule(bundleID: window.bundleID, appName: window.appName,
                                 displayName: display.name.isEmpty ? nil : display.name,
                                 displayUUID: display.uuid.isEmpty ? nil : display.uuid,
                                 desktopUUID: desktop, placement: placement)
        }
    }

    /// 记下现在的位置：组合里每个 App，windows 里有它的窗口（按 Bundle ID）就换成窗口现在所在的屏和位置；
    /// 没有的（App 没开）保持原样。规则的 id、App 名字和顺序不变。
    /// desktops 是每个 App 窗口现在所在的桌面（按 Bundle ID），layout 是当时的桌面排布；都给了才更新桌面。
    public func recapture(_ rules: [WorkspaceRule], windows: [String: CGRect], desktops: [String: String] = [:],
                          displays: [Display], customLayouts: [CustomLayout],
                          layout: [DisplayDesktops] = []) -> [WorkspaceRule] {
        rules.map { rule in
            guard let frame = windows[rule.bundleID],
                  let captured = capture([WindowSnapshot(bundleID: rule.bundleID, appName: rule.appName, frame: frame,
                                                         desktopUUID: desktops[rule.bundleID])],
                                         displays: displays, customLayouts: customLayouts, desktops: layout).first else { return rule }
            var updated = rule
            updated.displayName = captured.displayName
            updated.displayUUID = captured.displayUUID
            updated.desktopUUID = captured.desktopUUID
            updated.placement = captured.placement
            return updated
        }
    }

    /// 预览：每条规则应用后窗口会在哪（辅助功能坐标，带间距），和 apply 时算的一样。
    /// 没有固定位置的规则（居中这类、布局被删）跳过。
    public func previewFrames(for rules: [WorkspaceRule], displays: [Display],
                              customLayouts: [CustomLayout], desktops: [DisplayDesktops] = []) -> [WorkspacePreviewItem] {
        let space = CoordinateSpace(displays: displays)
        return rules.compactMap { rule in
            guard let target = WorkspacePlanner.target(for: rule, displays: displays, customLayouts: customLayouts) else {
                return nil
            }
            let frame: CGRect?
            switch target.placement {
            case let .action(action):
                frame = previewFrame(for: action, on: target.display, displays: displays)
            case let .region(region):
                let visible = space.axRect(fromCocoa: target.display.visibleFrame)
                frame = withGap(region.clamped.rect(in: visible), in: visible)
            }
            guard let frame else { return nil }
            var number: Int?, missing = false
            switch DesktopPlanner.target(for: rule, on: target.display, layout: desktops) {
            case .unspecified: break
            case let .desktop(position): number = position.number
            case .missing: missing = true
            }
            return WorkspacePreviewItem(ruleID: rule.id, bundleID: rule.bundleID, display: target.display,
                                        frame: frame, isFallback: target.isFallback,
                                        desktopNumber: number, isDesktopMissing: missing)
        }
    }
}

/// 预览里的一个 App：落在哪块屏、哪一块（辅助功能坐标）；isFallback 表示记的屏没接、放到了主屏；
/// desktopNumber 是选的桌面现在在调度中心里的编号，isDesktopMissing 表示选的桌面找不到了。
public struct WorkspacePreviewItem: Equatable, Sendable {
    public var ruleID: UUID
    public var bundleID: String
    public var display: Display
    public var frame: CGRect
    public var isFallback: Bool
    public var desktopNumber: Int?
    public var isDesktopMissing: Bool
}
