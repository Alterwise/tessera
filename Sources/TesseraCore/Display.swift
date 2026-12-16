import CoreGraphics

/// 一块显示器。frame 和 visibleFrame 用 AppKit 的坐标（主屏左下角为原点，y 向上），和 NSScreen 给的一样。
/// visibleFrame 是去掉菜单栏和 Dock 之后的可用区域。
public struct Display: Equatable, Sendable {
    public var frame: CGRect
    public var visibleFrame: CGRect
    /// 显示器名字（NSScreen.localizedName）。同型号的两块屏名字一样。
    public var name: String
    /// 显示器的 UUID（CGDisplayCreateUUIDFromDisplayID）：同一块显示器重新插拔、重启后不变，同型号的两块也不一样。
    /// 拿不到时（测试替身）为空字符串。App 组合优先按它认屏，名字兜底。
    public var uuid: String

    public init(frame: CGRect, visibleFrame: CGRect, name: String = "", uuid: String = "") {
        self.frame = frame
        self.visibleFrame = visibleFrame
        self.name = name
        self.uuid = uuid
    }
}

extension Array where Element == Display {
    /// 每块屏的框换成辅助功能坐标（主屏左上原点、y 向下），画预览用。
    public var axFrames: [CGRect] {
        let space = CoordinateSpace(displays: self)
        return map { space.axRect(fromCocoa: $0.frame) }
    }
}

/// 显示器在界面上的名字：同名的几块（同型号）按从左到右加编号「名字 1」「名字 2」，其余保持原名。
public enum DisplayNaming {
    public static func labels(for displays: [Display]) -> [String] {
        displays.map { display in
            let sameName = displays.filter { $0.name == display.name }
            guard sameName.count > 1 else { return display.name }
            let ordered = sameName.sorted { ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY) }
            let index = ordered.firstIndex(of: display) ?? 0
            return "\(display.name) \(index + 1)"
        }
    }
}
