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
                                   visibleFrame: CGRect(x: 0, y: 0, width: 2560, height: 1050))

    /// 竖着放的 1080×1920 屏，单独一块，菜单栏 30 点：可用区域在辅助功能坐标里是 x 0～1080，y 30～1920。
    static let portrait = Display(frame: CGRect(x: 0, y: 0, width: 1080, height: 1920),
                                  visibleFrame: CGRect(x: 0, y: 0, width: 1080, height: 1890))
}
