import AppKit

/// 菜单栏图标：一个圆角框里拼着三块小方块，是 App 图标的简化版。模板图，浅色深色菜单栏都能看清。
enum StatusIcon {
    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let frame = NSRect(x: 1.5, y: 2.5, width: 15, height: 13)
            let outline = NSBezierPath(roundedRect: frame, xRadius: 3, yRadius: 3)
            outline.lineWidth = 1.4
            NSColor.black.setStroke()
            outline.stroke()

            NSColor.black.setFill()
            let inner = frame.insetBy(dx: 2.6, dy: 2.6)
            let gap: CGFloat = 1.4
            let halfW = (inner.width - gap) / 2
            let halfH = (inner.height - gap) / 2
            NSBezierPath(roundedRect: NSRect(x: inner.minX, y: inner.minY, width: halfW, height: inner.height),
                         xRadius: 1, yRadius: 1).fill()
            NSBezierPath(roundedRect: NSRect(x: inner.minX + halfW + gap, y: inner.minY + halfH + gap,
                                             width: halfW, height: halfH),
                         xRadius: 1, yRadius: 1).fill()
            NSBezierPath(roundedRect: NSRect(x: inner.minX + halfW + gap, y: inner.minY,
                                             width: halfW, height: halfH),
                         xRadius: 1, yRadius: 1).fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
