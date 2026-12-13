import AppKit

/// 辅助功能坐标（主屏左上原点、y 向下）转成 AppKit 坐标（主屏左下原点、y 向上），给 NSWindow 用。
enum ScreenCoordinates {
    static func cocoaRect(fromAX rect: CGRect) -> CGRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// 当前鼠标位置，辅助功能坐标。
    static func cursorAX() -> CGPoint {
        CGEvent(source: nil)?.location ?? .zero
    }
}
