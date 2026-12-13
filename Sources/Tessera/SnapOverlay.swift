import AppKit

/// 拖拽时的预览：一块毛玻璃高亮框（目标位置），细分模式下再加一层格子线。
/// 两个浮层都不抢焦点、不接收鼠标。
@MainActor
final class SnapOverlay {
    private let highlight = OverlayPanel(view: HighlightView())
    private let grid = OverlayPanel(view: GridView())

    /// frame 和 cells 都用 AppKit 坐标。cells 为空表示不画格子。
    func show(frame: CGRect, cells: [CGRect], gridBounds: CGRect?, color: NSColor, opacity: CGFloat) {
        if let view = highlight.contentView as? HighlightView {
            view.color = color
            view.opacity = opacity
        }
        (grid.contentView as? GridView)?.color = color
        if let gridBounds, !cells.isEmpty {
            (grid.contentView as? GridView)?.cells = cells.map { $0.offsetBy(dx: -gridBounds.minX, dy: -gridBounds.minY) }
            grid.setFrame(gridBounds, display: true)
            grid.orderFrontRegardless()
        } else {
            grid.orderOut(nil)
        }

        let wasVisible = highlight.isVisible
        if wasVisible {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                highlight.animator().setFrame(frame, display: true)
            }
        } else {
            highlight.setFrame(frame, display: true)
            highlight.alphaValue = 0
            highlight.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                highlight.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        highlight.orderOut(nil)
        grid.orderOut(nil)
    }
}

private final class OverlayPanel: NSPanel {
    init(view: NSView) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
        contentView = view
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// 目标位置的高亮框：毛玻璃底，上面一层强调色（或自选颜色）的半透明填充，加一圈描边，
/// 跟 macOS 自带的窗口平铺预览一个样子。
private final class HighlightView: NSView {
    var color: NSColor = .controlAccentColor { didSet { tint.needsDisplay = true; tint.color = color } }
    var opacity: CGFloat = 0.22 { didSet { tint.opacity = opacity } }

    private static let radius: CGFloat = 12
    private static let inset: CGFloat = 4
    private let blur = NSVisualEffectView()
    private let tint = TintView()

    override init(frame: NSRect) {
        super.init(frame: frame)
        blur.material = .popover
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.maskImage = Self.mask(radius: Self.radius)
        tint.radius = Self.radius
        addSubview(blur)
        addSubview(tint)
    }

    required init?(coder: NSCoder) { nil }

    // 面板改大小（包括动画的每一帧）时都会走到这里，毛玻璃和颜色层跟着铺满。
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        // 面板刚建出来时大小是 0，往里缩会得到无效的框，这时先放一个空框。
        let fits = bounds.width > Self.inset * 2 && bounds.height > Self.inset * 2
        let rect = fits ? bounds.insetBy(dx: Self.inset, dy: Self.inset) : .zero
        blur.frame = rect
        tint.frame = rect
    }

    /// 圆角遮罩：可拉伸的圆角矩形，毛玻璃按它裁出圆角。
    private static func mask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

/// 毛玻璃上面那层颜色和描边。
private final class TintView: NSView {
    var color: NSColor = .controlAccentColor { didSet { needsDisplay = true } }
    var opacity: CGFloat = 0.22 { didSet { needsDisplay = true } }
    var radius: CGFloat = 12

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.75, dy: 0.75), xRadius: radius, yRadius: radius)
        color.withAlphaComponent(opacity).setFill()
        path.fill()
        path.lineWidth = 1.5
        color.withAlphaComponent(0.75).setStroke()
        path.stroke()
    }
}

/// 细分模式的格子线（虚线）。
private final class GridView: NSView {
    var cells: [CGRect] = [] { didSet { needsDisplay = true } }
    var color: NSColor = .controlAccentColor

    override func draw(_ dirtyRect: NSRect) {
        color.withAlphaComponent(0.45).setStroke()
        for cell in cells {
            let path = NSBezierPath(roundedRect: cell.insetBy(dx: 6, dy: 6), xRadius: 8, yRadius: 8)
            path.lineWidth = 1.5
            path.setLineDash([6, 4], count: 2, phase: 0)
            path.stroke()
        }
    }
}
