import AppKit

/// 拖拽时的预览：一个半透明的高亮框（目标位置），细分模式下再加一层格子线。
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
            view.needsDisplay = true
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

/// 目标位置的高亮框：跟系统强调色，半透明填充加描边。
private final class HighlightView: NSView {
    var color: NSColor = .controlAccentColor
    var opacity: CGFloat = 0.22

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 4, dy: 4)
        let path = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
        color.withAlphaComponent(opacity).setFill()
        path.fill()
        path.lineWidth = 2
        color.withAlphaComponent(0.85).setStroke()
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
