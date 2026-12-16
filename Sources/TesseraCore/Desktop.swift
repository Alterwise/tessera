import CoreGraphics
import Foundation

/// 一块屏上的桌面（macOS 的 Space），按调度中心里从左到右的顺序。
/// 桌面用系统给的 UUID 认：调度中心里拖动重排、注销、重启都不变；删掉再新建是新的 UUID。
/// displayUUID 和 Display.uuid 是同一个东西；「显示器共用空间」时整台机器只有一组，可能叫 "Main"。
public struct DisplayDesktops: Equatable, Sendable {
    public var displayUUID: String
    public var desktopUUIDs: [String]
    public var currentUUID: String?

    public init(displayUUID: String, desktopUUIDs: [String], currentUUID: String?) {
        self.displayUUID = displayUUID
        self.desktopUUIDs = desktopUUIDs
        self.currentUUID = currentUUID
    }
}

/// 一个桌面现在的位置：在哪块屏、这块屏上第几个、调度中心里的全局编号（各屏接着往下数），都从 1 开始。
public struct DesktopPosition: Equatable, Sendable {
    public var displayUUID: String
    public var index: Int
    public var number: Int

    public init(displayUUID: String, index: Int, number: Int) {
        self.displayUUID = displayUUID
        self.index = index
        self.number = number
    }
}

/// 设置菜单里的一个桌面选项。
public struct DesktopChoice: Equatable, Sendable {
    public var uuid: String
    public var index: Int
    public var number: Int
}

/// 一条规则在应用时要去的桌面。
public enum DesktopTarget: Equatable, Sendable {
    /// 没选桌面：窗口留在它现在所在的桌面。
    case unspecified
    case desktop(DesktopPosition)
    /// 选了桌面，但它被删了、不在目标屏上，或者读不到桌面信息：只摆屏和位置。
    case missing
}

public enum DesktopPlanner {
    /// 桌面现在的位置；找不到（删了）返回 nil。编号每次按当时的排布现算。
    public static func position(of uuid: String, in layout: [DisplayDesktops]) -> DesktopPosition? {
        var before = 0
        for entry in layout {
            if let i = entry.desktopUUIDs.firstIndex(of: uuid) {
                return DesktopPosition(displayUUID: entry.displayUUID, index: i + 1, number: before + i + 1)
            }
            before += entry.desktopUUIDs.count
        }
        return nil
    }

    /// 一块屏上的桌面，按顺序。屏认不出、但整台机器只有一组桌面（显示器共用空间）时用那一组。
    public static func desktops(on display: Display, layout: [DisplayDesktops]) -> [DesktopChoice] {
        guard let entry = entry(for: display, layout: layout) else { return [] }
        return entry.desktopUUIDs.compactMap { uuid in
            position(of: uuid, in: layout).map { DesktopChoice(uuid: uuid, index: $0.index, number: $0.number) }
        }
    }

    /// 规则要去的桌面：选的桌面在目标屏上才算数。
    public static func target(for rule: WorkspaceRule, on display: Display, layout: [DisplayDesktops]) -> DesktopTarget {
        guard let uuid = rule.desktopUUID, !uuid.isEmpty else { return .unspecified }
        guard desktops(on: display, layout: layout).contains(where: { $0.uuid == uuid }),
              let position = position(of: uuid, in: layout) else { return .missing }
        return .desktop(position)
    }

    /// 同一块屏上从 from 桌面到 to 桌面要切几格：往右为正、往左为负；不在同一块屏上或找不到返回 nil。
    public static func offset(from: String, to: String, layout: [DisplayDesktops]) -> Int? {
        for entry in layout {
            if let a = entry.desktopUUIDs.firstIndex(of: from), let b = entry.desktopUUIDs.firstIndex(of: to) {
                return b - a
            }
        }
        return nil
    }

    static func entry(for display: Display, layout: [DisplayDesktops]) -> DisplayDesktops? {
        if !display.uuid.isEmpty, let match = layout.first(where: { $0.displayUUID == display.uuid }) { return match }
        return layout.count == 1 ? layout.first : nil
    }
}
