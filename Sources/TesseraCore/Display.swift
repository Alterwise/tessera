import CoreGraphics

/// 一块显示器。frame 和 visibleFrame 用 AppKit 的坐标（主屏左下角为原点，y 向上），和 NSScreen 给的一样。
/// visibleFrame 是去掉菜单栏和 Dock 之后的可用区域。
public struct Display: Equatable, Sendable {
    public var frame: CGRect
    public var visibleFrame: CGRect
    /// 显示器名字（NSScreen.localizedName），App 组合按它找屏。
    public var name: String

    public init(frame: CGRect, visibleFrame: CGRect, name: String = "") {
        self.frame = frame
        self.visibleFrame = visibleFrame
        self.name = name
    }
}
