import AppKit
import TesseraCore

/// README 里的示意图，照 Apple 产品页的样子画：透明底、浅色（和深色）两套、
/// 显示器加底座、像 macOS 的窗口、毛玻璃预览框。窗口的位置都由 Tessera 自己的布局算法算出来。
/// 除了布局一览要写动作名，其他图里没有文字，中英文共用。
@MainActor
enum ReadmeIllustrations {
    struct Theme {
        let name: String
        let text: NSColor
        let secondary: NSColor
        let bezel: NSColor
        let bezelEdge: NSColor
        let wallpaper: [NSColor]
        let menuBar: NSColor
        let window: NSColor
        let sidebar: NSColor
        let line: NSColor
        let heading: NSColor
        let previewFill: NSColor
        let previewStroke: NSColor
        let accent: NSColor
        let keycap: NSColor
        let keycapEdge: NSColor
        let stand: [NSColor]
        let shadow: NSColor
        let tint: CGFloat
    }

    static let light = Theme(
        name: "light", text: rgb(0x1D1D1F), secondary: rgb(0x6E6E73),
        bezel: rgb(0x1D1D1F), bezelEdge: rgb(0x1D1D1F),
        wallpaper: [rgb(0x7FB2F0), rgb(0xA99BEA), rgb(0xF2B8B0)],
        menuBar: NSColor(white: 1, alpha: 0.55),
        window: .white, sidebar: rgb(0xF2F2F5), line: rgb(0xE2E2E7), heading: rgb(0x3A3A3C),
        previewFill: NSColor(white: 1, alpha: 0.38), previewStroke: NSColor(white: 1, alpha: 0.9),
        accent: rgb(0x0071E3), keycap: .white, keycapEdge: rgb(0xD2D2D7),
        stand: [rgb(0xE6E6E9), rgb(0xC2C2C7)], shadow: NSColor(white: 0, alpha: 0.22), tint: 0.22)

    static let dark = Theme(
        name: "dark", text: rgb(0xF5F5F7), secondary: rgb(0x98989D),
        bezel: rgb(0x0A0A0B), bezelEdge: rgb(0x48484A),
        wallpaper: [rgb(0x23356A), rgb(0x4A3378), rgb(0x8C4466)],
        menuBar: NSColor(white: 0, alpha: 0.35),
        window: rgb(0x2A2A2C), sidebar: rgb(0x232325), line: rgb(0x46464A), heading: rgb(0xD1D1D6),
        previewFill: NSColor(white: 1, alpha: 0.18), previewStroke: NSColor(white: 1, alpha: 0.55),
        accent: rgb(0x2997FF), keycap: rgb(0x2C2C2E), keycapEdge: rgb(0x48484A),
        stand: [rgb(0x8E8E93), rgb(0x5A5A5F)], shadow: NSColor(white: 0, alpha: 0.5), tint: 0.34)

    // MARK: - 图

    /// App 图标，README 顶部用。
    static func icon() -> Data {
        drawing(CGSize(width: 128, height: 128), scale: 2) { bounds in
            NSApp.applicationIconImage?.draw(in: bounds)
        }
    }

    /// 首图：一块显示器，上面三扇窗口各就各位。
    static func hero(_ theme: Theme) -> Data {
        drawing(CGSize(width: 1280, height: 720)) { _ in
            let screen = display(CGRect(x: 160, y: 24, width: 960, height: 560), theme: theme)
            let engine = WindowEngine()
            let s = screen.width / 1440
            engine.gap = 12 * s
            let layout: [(LayoutAction, WindowKind)] = [(.leftHalf, .sidebar), (.topRightQuarter, .cards), (.bottomRightQuarter, .photos)]
            for (action, kind) in layout {
                guard let frame = frame(action, in: screen, engine: engine) else { continue }
                window(frame, kind: kind, scale: s, theme: theme)
            }
        }
    }

    /// 布局一览：每种布局一块小屏幕，窗口画在它会去的位置，下面写名字和默认快捷键。
    static func layouts(_ theme: Theme) -> Data {
        let rows: [[LayoutAction]] = [
            [.leftHalf, .rightHalf, .topHalf, .bottomHalf, .maximize],
            [.topLeftQuarter, .topRightQuarter, .bottomLeftQuarter, .bottomRightQuarter],
            [.leftThird, .centerThird, .rightThird, .leftTwoThirds, .centerTwoThirds, .rightTwoThirds],
            [.firstFourth, .secondFourth, .thirdFourth, .fourthFourth],
            [.topLeftSixth, .topCenterSixth, .topRightSixth, .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth],
        ]
        let cell = CGSize(width: 208, height: 200)
        let thumb = CGSize(width: 184, height: 115)
        let size = CGSize(width: cell.width * 6, height: cell.height * CGFloat(rows.count))
        return drawing(size) { _ in
            let engine = WindowEngine()
            engine.gap = 3
            for (row, actions) in rows.enumerated() {
                for (column, action) in actions.enumerated() {
                    let origin = CGPoint(x: CGFloat(column) * cell.width + 12, y: CGFloat(row) * cell.height + 8)
                    let rect = CGRect(origin: origin, size: thumb)
                    let screen = miniScreen(rect, theme: theme)
                    if let frame = frame(action, in: screen, engine: engine) {
                        window(frame, kind: .plain, scale: 0.32, theme: theme)
                    }
                    // GitHub 上这张图会缩到大约三分之二，字要画大一点才看得清。
                    text(action.title, at: CGPoint(x: origin.x + 2, y: rect.maxY + 10), size: 21, weight: .medium,
                         color: theme.text, width: thumb.width + 20)
                    if let combo = ShortcutMap.defaults[action] {
                        text(KeyComboFormatter.string(for: combo), at: CGPoint(x: origin.x + 2, y: rect.maxY + 42),
                             size: 19, color: theme.secondary)
                    }
                }
            }
        }
    }

    /// 拖拽：左边把窗口拖到左边缘，毛玻璃预览出现在左半屏；右边按住 ⇧ 拖，屏幕分成六格。
    static func drag(_ theme: Theme) -> Data {
        drawing(CGSize(width: 1280, height: 530)) { _ in
            let engine = WindowEngine()
            let left = display(CGRect(x: 20, y: 20, width: 600, height: 350), theme: theme)
            let s = left.width / 1440
            engine.gap = 12 * s
            if let target = frame(.leftHalf, in: left, engine: engine) {
                preview(target, scale: s, theme: theme)
            }
            let dragged = CGRect(x: left.minX + left.width * 0.06, y: left.minY + left.height * 0.24,
                                 width: left.width * 0.46, height: left.height * 0.58)
            window(dragged, kind: .sidebar, scale: s, theme: theme)
            cursor(at: CGPoint(x: left.minX + 4, y: dragged.minY + 10 * s), size: 22)

            let right = display(CGRect(x: 660, y: 20, width: 600, height: 350), theme: theme)
            let sixths: [LayoutAction] = [.topLeftSixth, .topCenterSixth, .topRightSixth, .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth]
            for action in sixths where action != .topRightSixth {
                guard let cell = frame(action, in: right, engine: engine) else { continue }
                let path = NSBezierPath(roundedRect: cell.insetBy(dx: 3, dy: 3), xRadius: 8, yRadius: 8)
                path.lineWidth = 1.5
                path.setLineDash([6, 4], count: 2, phase: 0)
                theme.previewStroke.withAlphaComponent(0.7).setStroke()
                path.stroke()
            }
            if let target = frame(.topRightSixth, in: right, engine: engine) {
                preview(target, scale: s, theme: theme)
                let dragged = CGRect(x: target.minX - target.width * 0.35, y: target.minY + target.height * 0.3,
                                     width: target.width * 1.05, height: target.height * 1.1)
                window(dragged, kind: .cards, scale: s, theme: theme)
                cursor(at: CGPoint(x: dragged.midX + 20, y: dragged.minY + 10 * s), size: 22)
            }
            keycaps(["⇧"], centerX: right.midX, y: 462, theme: theme)
        }
    }

    /// 贴边换屏：主屏上已经在左半屏的窗口，再按一次 ⌃⌥←，到了左边那块屏的右半屏。
    static func edgeSwitch(_ theme: Theme) -> Data {
        drawing(CGSize(width: 1280, height: 530)) { _ in
            let engine = WindowEngine()
            let leftScreen = display(CGRect(x: 30, y: 74, width: 470, height: 296), theme: theme)
            let rightScreen = display(CGRect(x: 540, y: 20, width: 710, height: 350), theme: theme, ultrawide: true)
            let s = rightScreen.width / 1720
            engine.gap = 12 * s
            guard let start = frame(.leftHalf, in: rightScreen, engine: engine),
                  let end = frame(.rightHalf, in: leftScreen, engine: engine) else { return }

            let ghost = NSBezierPath(roundedRect: start, xRadius: 10 * s, yRadius: 10 * s)
            theme.previewFill.setFill()
            ghost.fill()
            ghost.lineWidth = 1.5
            ghost.setLineDash([7, 5], count: 2, phase: 0)
            theme.previewStroke.setStroke()
            ghost.stroke()
            window(end, kind: .sidebar, scale: s, theme: theme)

            // 从原来的位置弯过去的箭头。
            let from = CGPoint(x: start.midX, y: start.midY)
            let to = CGPoint(x: end.midX + 30, y: end.midY - 10)
            let arrow = NSBezierPath()
            arrow.move(to: from)
            arrow.curve(to: to, controlPoint1: CGPoint(x: from.x - 60, y: from.y - 120),
                        controlPoint2: CGPoint(x: to.x + 90, y: to.y - 120))
            arrow.lineWidth = 5
            arrow.lineCapStyle = .round
            theme.accent.setStroke()
            withShadow(theme, blur: 6, offset: 2) { arrow.stroke() }
            let angle = atan2(to.y - (to.y - 120), to.x - (to.x + 90))
            let head = NSBezierPath()
            let length: CGFloat = 22, spread: CGFloat = 0.45
            head.move(to: to)
            head.line(to: CGPoint(x: to.x - length * cos(angle - spread), y: to.y - length * sin(angle - spread)))
            head.line(to: CGPoint(x: to.x - length * cos(angle + spread), y: to.y - length * sin(angle + spread)))
            head.close()
            theme.accent.setFill()
            head.fill()

            keycaps(["⌃", "⌥", "←"], centerX: 640, y: 462, theme: theme)
        }
    }

    // MARK: - 显示器

    /// 画一块带底座的显示器，返回屏幕里菜单栏以下、可以放窗口的区域。
    @discardableResult
    private static func display(_ outer: CGRect, theme: Theme, ultrawide: Bool = false) -> CGRect {
        let bezelWidth = outer.width * (ultrawide ? 0.014 : 0.018)
        let radius = outer.width * 0.02

        // 底座：一截立柱加一块底板。
        let neckWidth = outer.width * (ultrawide ? 0.1 : 0.14)
        let neck = CGRect(x: outer.midX - neckWidth / 2, y: outer.maxY - 4, width: neckWidth, height: max(outer.height * 0.16, 40))
        let gradient = NSGradient(colors: theme.stand)!
        gradient.draw(in: NSBezierPath(rect: neck), angle: 0)
        let base = CGRect(x: outer.midX - neckWidth * 0.9, y: neck.maxY - 2, width: neckWidth * 1.8, height: 10)
        withShadow(theme, blur: 10, offset: 4) {
            theme.stand[1].setFill()
            NSBezierPath(roundedRect: base, xRadius: 4, yRadius: 4).fill()
        }
        gradient.draw(in: NSBezierPath(roundedRect: base, xRadius: 4, yRadius: 4), angle: 90)

        // 外框和屏幕。
        withShadow(theme, blur: 30, offset: 14) {
            theme.bezel.setFill()
            NSBezierPath(roundedRect: outer, xRadius: radius, yRadius: radius).fill()
        }
        let edge = NSBezierPath(roundedRect: outer.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        edge.lineWidth = 1
        theme.bezelEdge.setStroke()
        edge.stroke()
        let screen = outer.insetBy(dx: bezelWidth, dy: bezelWidth)
        let menuHeight = max(screen.height * 0.034, 7)
        wallpaper(screen, radius: radius * 0.45, theme: theme)
        theme.menuBar.setFill()
        NSBezierPath(rect: CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: menuHeight)).fill()
        // 菜单栏上几个看不清的菜单名和图标，只是示意。
        theme.text.withAlphaComponent(0.55).setFill()
        var x = screen.minX + menuHeight
        for width in [0.035, 0.03, 0.028, 0.034] {
            let w = screen.width * width
            NSBezierPath(roundedRect: CGRect(x: x, y: screen.minY + menuHeight * 0.35, width: w, height: menuHeight * 0.3),
                         xRadius: menuHeight * 0.15, yRadius: menuHeight * 0.15).fill()
            x += w + menuHeight * 0.8
        }
        for index in 0..<3 {
            let d = menuHeight * 0.42
            NSBezierPath(ovalIn: CGRect(x: screen.maxX - menuHeight * (1.2 + CGFloat(index) * 1.3) - d, y: screen.minY + (menuHeight - d) / 2,
                                        width: d, height: d)).fill()
        }
        return CGRect(x: screen.minX, y: screen.minY + menuHeight, width: screen.width, height: screen.height - menuHeight)
    }

    /// 布局一览里的小屏幕：只有壁纸和菜单栏，返回可以放窗口的区域。
    private static func miniScreen(_ rect: CGRect, theme: Theme) -> CGRect {
        withShadow(theme, blur: 8, offset: 3) {
            theme.bezel.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8).fill()
        }
        let screen = rect.insetBy(dx: 2, dy: 2)
        wallpaper(screen, radius: 6, theme: theme)
        let menuHeight: CGFloat = 6
        theme.menuBar.setFill()
        NSBezierPath(rect: CGRect(x: screen.minX + 2, y: screen.minY, width: screen.width - 4, height: menuHeight)).fill()
        return CGRect(x: screen.minX, y: screen.minY + menuHeight, width: screen.width, height: screen.height - menuHeight)
    }

    private static func wallpaper(_ rect: CGRect, radius: CGFloat, theme: Theme) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).addClip()
        NSGradient(colors: theme.wallpaper)!.draw(from: CGPoint(x: rect.minX, y: rect.minY),
                                                  to: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
        // 一团柔光，壁纸不至于太平。
        let glow = NSGradient(colors: [NSColor(white: 1, alpha: theme.name == "light" ? 0.35 : 0.12), NSColor(white: 1, alpha: 0)])!
        glow.draw(fromCenter: CGPoint(x: rect.minX + rect.width * 0.7, y: rect.minY + rect.height * 0.25), radius: 0,
                  toCenter: CGPoint(x: rect.minX + rect.width * 0.7, y: rect.minY + rect.height * 0.25), radius: rect.width * 0.45,
                  options: [])
        NSGraphicsContext.restoreGraphicsState()
    }

    /// 某个布局在一块屏幕区域里的位置。
    private static func frame(_ action: LayoutAction, in area: CGRect, engine: WindowEngine) -> CGRect? {
        let display = Display(frame: CGRect(origin: .zero, size: area.size), visibleFrame: CGRect(origin: .zero, size: area.size))
        return engine.previewFrame(for: action, on: display, displays: [display])?.offsetBy(dx: area.minX, dy: area.minY)
    }

    // MARK: - 窗口

    enum WindowKind { case plain, sidebar, cards, photos }

    private static let pastels: [NSColor] = [
        rgb(0x0A84FF), rgb(0x30D158), rgb(0xFF9F0A), rgb(0xBF5AF2), rgb(0xFF375F), rgb(0x64D2FF),
    ]

    /// 像 macOS 的窗口：圆角、阴影、红黄绿三个按钮，里面是示意内容。scale 是相对真实大小的缩放。
    private static func window(_ rect: CGRect, kind: WindowKind, scale s: CGFloat, theme: Theme) {
        let radius = max(12 * s, 3)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        withShadow(theme, blur: max(28 * s, 4), offset: max(10 * s, 1.5)) {
            theme.window.setFill()
            path.fill()
        }
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        let titleHeight = max(30 * s, 8)
        switch kind {
        case .plain:
            break
        case .sidebar:
            let sidebarWidth = min(rect.width * 0.32, 230 * s)
            theme.sidebar.setFill()
            NSBezierPath(rect: CGRect(x: rect.minX, y: rect.minY, width: sidebarWidth, height: rect.height)).fill()
            var y = rect.minY + titleHeight + 16 * s
            var index = 0
            while y + 20 * s < rect.maxY {
                if index == 1 {
                    theme.accent.withAlphaComponent(0.18).setFill()
                    NSBezierPath(roundedRect: CGRect(x: rect.minX + 8 * s, y: y - 8 * s, width: sidebarWidth - 16 * s, height: 26 * s),
                                 xRadius: 6 * s, yRadius: 6 * s).fill()
                }
                theme.line.setFill()
                let width = (sidebarWidth - 40 * s) * [0.7, 0.55, 0.8, 0.5, 0.65][index % 5]
                NSBezierPath(roundedRect: CGRect(x: rect.minX + 18 * s, y: y, width: width, height: 9 * s),
                             xRadius: 4.5 * s, yRadius: 4.5 * s).fill()
                y += 32 * s
                index += 1
            }
            let contentX = rect.minX + sidebarWidth + 28 * s
            let contentWidth = rect.maxX - contentX - 28 * s
            theme.heading.withAlphaComponent(0.85).setFill()
            NSBezierPath(roundedRect: CGRect(x: contentX, y: rect.minY + titleHeight + 18 * s, width: contentWidth * 0.45, height: 16 * s),
                         xRadius: 5 * s, yRadius: 5 * s).fill()
            y = rect.minY + titleHeight + 56 * s
            index = 0
            theme.line.setFill()
            while y + 14 * s < rect.maxY {
                let width = contentWidth * [0.95, 0.88, 0.92, 0.6, 0.97, 0.83, 0.9, 0.4][index % 8]
                NSBezierPath(roundedRect: CGRect(x: contentX, y: y, width: width, height: 9 * s), xRadius: 4.5 * s, yRadius: 4.5 * s).fill()
                y += index % 4 == 3 ? 36 * s : 22 * s
                index += 1
            }
        case .cards:
            let pad = 18 * s, gap = 12 * s
            let top = rect.minY + titleHeight + 10 * s
            let columns = 3, rowsCount = 2
            let w = (rect.width - pad * 2 - gap * CGFloat(columns - 1)) / CGFloat(columns)
            let h = (rect.maxY - top - pad - gap * CGFloat(rowsCount - 1)) / CGFloat(rowsCount)
            for row in 0..<rowsCount {
                for column in 0..<columns {
                    let color = pastels[(row * columns + column) % pastels.count]
                    let card = CGRect(x: rect.minX + pad + CGFloat(column) * (w + gap), y: top + CGFloat(row) * (h + gap), width: w, height: h)
                    color.withAlphaComponent(theme.tint).setFill()
                    NSBezierPath(roundedRect: card, xRadius: 8 * s, yRadius: 8 * s).fill()
                    color.setFill()
                    NSBezierPath(roundedRect: CGRect(x: card.minX, y: card.minY, width: 5 * s, height: card.height),
                                 xRadius: 2.5 * s, yRadius: 2.5 * s).fill()
                    color.withAlphaComponent(0.8).setFill()
                    NSBezierPath(roundedRect: CGRect(x: card.minX + 14 * s, y: card.minY + 14 * s, width: card.width * 0.55, height: 9 * s),
                                 xRadius: 4.5 * s, yRadius: 4.5 * s).fill()
                    color.withAlphaComponent(0.45).setFill()
                    NSBezierPath(roundedRect: CGRect(x: card.minX + 14 * s, y: card.minY + 32 * s, width: card.width * 0.38, height: 8 * s),
                                 xRadius: 4 * s, yRadius: 4 * s).fill()
                }
            }
        case .photos:
            let pad = 16 * s, gap = 8 * s
            let top = rect.minY + titleHeight + 8 * s
            let columns = 4
            let w = (rect.width - pad * 2 - gap * CGFloat(columns - 1)) / CGFloat(columns)
            var y = top, index = 0
            let pairs: [(NSColor, NSColor)] = [
                (rgb(0xFFB199), rgb(0xFF6A88)), (rgb(0x8EC5FC), rgb(0x5B8DEF)), (rgb(0xA8E6CF), rgb(0x3BB78F)),
                (rgb(0xFFD38A), rgb(0xF79D3B)), (rgb(0xD4B5FF), rgb(0x8E6CEF)), (rgb(0x9BE3F0), rgb(0x35A7C4)),
                (rgb(0xF9C5D1), rgb(0xD96C93)), (rgb(0xC3E88D), rgb(0x7CB342)),
            ]
            while y + 10 * s < rect.maxY {
                for column in 0..<columns {
                    let tile = CGRect(x: rect.minX + pad + CGFloat(column) * (w + gap), y: y, width: w, height: w * 0.75)
                    let pair = pairs[index % pairs.count]
                    NSGradient(starting: pair.0, ending: pair.1)!.draw(in: NSBezierPath(roundedRect: tile, xRadius: 6 * s, yRadius: 6 * s), angle: -60)
                    index += 1
                }
                y += w * 0.75 + gap
            }
        }
        NSGraphicsContext.restoreGraphicsState()

        // 红黄绿三个按钮。
        let d = max(12 * s, 3)
        for (index, color) in [rgb(0xFF5F57), rgb(0xFEBC2E), rgb(0x28C840)].enumerated() {
            color.setFill()
            NSBezierPath(ovalIn: CGRect(x: rect.minX + max(14 * s, 4) + CGFloat(index) * d * 1.7, y: rect.minY + (titleHeight - d) / 2,
                                        width: d, height: d)).fill()
        }
        if theme.name == "dark" {
            let edge = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
            edge.lineWidth = 1
            NSColor(white: 1, alpha: 0.12).setStroke()
            edge.stroke()
        }
    }

    /// 毛玻璃预览框（示意：半透明白底加描边）。
    private static func preview(_ rect: CGRect, scale s: CGFloat, theme: Theme) {
        let path = NSBezierPath(roundedRect: rect, xRadius: 12 * s + 4, yRadius: 12 * s + 4)
        theme.previewFill.setFill()
        path.fill()
        theme.accent.withAlphaComponent(0.12).setFill()
        path.fill()
        path.lineWidth = 1.5
        theme.previewStroke.setStroke()
        path.stroke()
    }

    /// 鼠标指针。
    private static func cursor(at tip: CGPoint, size: CGFloat) {
        let k = size / 20
        let points: [(CGFloat, CGFloat)] = [(0, 0), (0, 17), (4.2, 13.2), (7, 19.6), (9.6, 18.5), (6.9, 12.3), (12.3, 12.3)]
        let path = NSBezierPath()
        path.move(to: CGPoint(x: tip.x + points[0].0 * k, y: tip.y + points[0].1 * k))
        for point in points.dropFirst() { path.line(to: CGPoint(x: tip.x + point.0 * k, y: tip.y + point.1 * k)) }
        path.close()
        path.lineJoinStyle = .round
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.shadowColor = NSColor(white: 0, alpha: 0.35)
        shadow.set()
        NSColor.black.setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
        path.lineWidth = 1.4
        NSColor.white.setStroke()
        path.stroke()
    }

    /// 一排键帽，比如 ⌃ ⌥ ←。
    private static func keycaps(_ labels: [String], centerX: CGFloat, y: CGFloat, theme: Theme) {
        let size: CGFloat = 56, gap: CGFloat = 12
        let total = CGFloat(labels.count) * size + CGFloat(labels.count - 1) * gap
        for (index, label) in labels.enumerated() {
            let rect = CGRect(x: centerX - total / 2 + CGFloat(index) * (size + gap), y: y, width: size, height: size)
            let path = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
            withShadow(theme, blur: 4, offset: 2) {
                theme.keycap.setFill()
                path.fill()
            }
            path.lineWidth = 1
            theme.keycapEdge.setStroke()
            path.stroke()
            text(label, in: rect.offsetBy(dx: 0, dy: 13), size: 24, weight: .regular, color: theme.text, alignment: .center)
        }
    }

    // MARK: - 小工具

    private static func withShadow(_ theme: Theme, blur: CGFloat, offset: CGFloat, _ draw: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = blur
        shadow.shadowOffset = NSSize(width: 0, height: -offset)
        shadow.shadowColor = theme.shadow
        shadow.set()
        draw()
        NSGraphicsContext.restoreGraphicsState()
    }

    static func text(_ string: String, at point: CGPoint, size: CGFloat, weight: NSFont.Weight = .regular,
                     color: NSColor, width: CGFloat? = nil) {
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
        let attributed = NSAttributedString(string: string, attributes: attributes)
        if let width {
            attributed.draw(with: CGRect(x: point.x, y: point.y, width: width, height: size * 1.6),
                            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        } else {
            attributed.draw(at: point)
        }
    }

    private static func text(_ string: String, in rect: CGRect, size: CGFloat, weight: NSFont.Weight, color: NSColor,
                             alignment: NSTextAlignment) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: paragraph,
        ]
        NSAttributedString(string: string, attributes: attributes).draw(with: rect, options: [.usesLineFragmentOrigin])
    }

    private static func rgb(_ hex: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    /// 在一张透明底的位图上画图，坐标原点在左上角。
    /// 默认 1.3 倍：GitHub 的 README 栏宽大约 830 点，1280 点宽的图放大 1.3 倍后在 Retina 屏上仍然清楚，
    /// 文件也比 2 倍小一半多（渐变和阴影的 PNG 压不小）。
    static func drawing(_ size: CGSize, scale: CGFloat = 1.3, _ draw: (CGRect) -> Void) -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        let base = NSGraphicsContext(bitmapImageRep: rep)!
        let cg = base.cgContext
        cg.translateBy(x: 0, y: size.height)
        cg.scaleBy(x: 1, y: -1)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
        draw(CGRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])!
    }
}
