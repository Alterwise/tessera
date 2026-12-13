import AppKit
import SwiftUI
import TesseraCore

/// 布局小图标：一个圆角的屏幕框，里面填上窗口会占的那块。
/// 是模板图，菜单和设置里跟着系统的明暗、选中状态变色。
@MainActor
enum LayoutGlyph {
    static let size = NSSize(width: 22, height: 16)

    /// 动作在横屏上占的区域（0…1，左上角为原点）。居中给一个示意框；还原、换屏没有固定区域，返回 nil。
    static func region(for action: LayoutAction) -> CGRect? {
        if action == .center { return CGRect(x: 0.2, y: 0.18, width: 0.6, height: 0.64) }
        let bounds = CGRect(x: 0, y: 0, width: 1200, height: 600)
        let display = Display(frame: bounds, visibleFrame: bounds)
        guard let frame = WindowEngine().previewFrame(for: action, on: display, displays: [display]) else { return nil }
        return CGRect(x: frame.minX / bounds.width, y: frame.minY / bounds.height,
                      width: frame.width / bounds.width, height: frame.height / bounds.height)
    }

    static func image(for action: LayoutAction) -> NSImage {
        switch action {
        case .restore: return symbol("arrow.uturn.backward")
        case .nextDisplay: return symbol("rectangle.righthalf.inset.filled.arrow.right", fallback: "arrow.right")
        case .previousDisplay: return symbol("rectangle.lefthalf.inset.filled.arrow.left", fallback: "arrow.left")
        default: return image(region: region(for: action))
        }
    }

    /// region 用 0…1 的比例，左上角为原点；nil 只画屏幕框。
    static func image(region: CGRect?) -> NSImage {
        let image = NSImage(size: size, flipped: true) { bounds in
            let outline = bounds.insetBy(dx: 1, dy: 1.5)
            let path = NSBezierPath(roundedRect: outline, xRadius: 3, yRadius: 3)
            path.lineWidth = 1.3
            NSColor.black.setStroke()
            path.stroke()
            if let region {
                let inner = outline.insetBy(dx: 2.2, dy: 2.2)
                let rect = CGRect(x: inner.minX + region.minX * inner.width, y: inner.minY + region.minY * inner.height,
                                  width: region.width * inner.width, height: region.height * inner.height)
                    .insetBy(dx: 0.45, dy: 0.45)
                NSColor.black.setFill()
                NSBezierPath(roundedRect: rect, xRadius: 1.2, yRadius: 1.2).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    static func image(for region: LayoutRegion) -> NSImage {
        image(region: CGRect(x: region.x, y: region.y, width: region.width, height: region.height))
    }

    private static func symbol(_ name: String, fallback: String? = nil) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
            ?? fallback.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
            ?? NSImage()
        return image.withSymbolConfiguration(configuration) ?? image
    }
}

/// SwiftUI 里用的布局小图标。
struct LayoutGlyphView: View {
    let image: NSImage

    init(_ action: LayoutAction) { image = LayoutGlyph.image(for: action) }
    init(_ region: LayoutRegion) { image = LayoutGlyph.image(for: region) }

    var body: some View {
        Image(nsImage: image)
            .renderingMode(.template)
            .foregroundStyle(.secondary)
            .frame(width: LayoutGlyph.size.width, height: LayoutGlyph.size.height)
    }
}
