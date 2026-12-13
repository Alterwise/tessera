import CoreGraphics

/// 一扇可以被 Tessera 挪动的窗口。frame 用辅助功能接口的坐标（主屏左上角为原点，y 向下）。
/// App 层用辅助功能接口实现它；测试里用替身。
public protocol WindowHandle: AnyObject {
    /// 用来区分不同窗口，记「贴靠前的大小」时用。
    var identity: AnyHashable { get }
    /// 窗口当前的位置和大小。
    var frame: CGRect { get }
    /// 请求把窗口设成这个位置和大小。App 可能不完全照办（比如有最小宽度），设完要重新读 frame。
    func setFrame(_ frame: CGRect)
}
