import CoreGraphics
import TesseraCore

/// 测试用的窗口替身：记住被设成什么框；可以模拟 App 的最小尺寸。
final class FakeWindow: WindowHandle {
    let identity: AnyHashable
    private(set) var frame: CGRect
    var minimumSize: CGSize

    init(_ frame: CGRect, minimumSize: CGSize = .zero, id: String = "window") {
        self.frame = frame
        self.minimumSize = minimumSize
        self.identity = id
    }

    func setFrame(_ frame: CGRect) {
        self.frame = CGRect(x: frame.minX, y: frame.minY,
                            width: max(frame.width, minimumSize.width),
                            height: max(frame.height, minimumSize.height))
    }
}

/// 常用的屏幕排布。frame / visibleFrame 都是 AppKit 坐标（左下原点，y 向上），和 NSScreen 一样。
enum Screens {
    /// 主屏 2560×1080 点（带鱼屏），顶部菜单栏 30 点，Dock 自动隐藏。
    static let ultrawide = Display(frame: CGRect(x: 0, y: 0, width: 2560, height: 1080),
                                   visibleFrame: CGRect(x: 0, y: 0, width: 2560, height: 1050), name: "Ultrawide")

    /// 竖着放的 1080×1920 屏，单独一块，菜单栏 30 点：可用区域在辅助功能坐标里是 x 0～1080，y 30～1920。
    static let portrait = Display(frame: CGRect(x: 0, y: 0, width: 1080, height: 1920),
                                  visibleFrame: CGRect(x: 0, y: 0, width: 1080, height: 1890))

    /// 副屏 1920×1080 点放在主屏左边，也有 30 点菜单栏：可用区域在辅助功能坐标里是 x -1920～0，y 30～1080。
    static let leftOfPrimary = Display(frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080),
                                       visibleFrame: CGRect(x: -1920, y: 0, width: 1920, height: 1050), name: "4K Display")

    /// 副屏 1920×1080 点放在主屏上边：可用区域在辅助功能坐标里是 x 0～1920，y -1050～0。
    static let abovePrimary = Display(frame: CGRect(x: 0, y: 1080, width: 1920, height: 1080),
                                      visibleFrame: CGRect(x: 0, y: 1080, width: 1920, height: 1050))

    /// 测试用的排布：带鱼屏是主屏（排第一），副屏在左边。
    static let dual = [ultrawide, leftOfPrimary]
}
