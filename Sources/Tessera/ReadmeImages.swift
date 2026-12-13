import AppKit
import SwiftUI
import TesseraCore

/// 生成 README 用的图（tessera --readme-images <目录> [-AppleLanguages '(zh-Hans)']）：
/// 设置界面截图（示例数据、离屏渲染，不需要录屏权限，也不碰用户自己的设置）和几张功能示意图。
/// 示意图里窗口的位置都由 Tessera 自己的布局算法算出来，和真实效果一致。
@MainActor
enum ReadmeImages {
    static func render(to directory: URL) {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let zh = Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true
        let suffix = zh ? "zh" : "en"

        write(hero(zh: zh), "hero-\(suffix)", directory)
        write(layoutsOverview(), "layouts-\(suffix)", directory)
        write(dragZones(zh: zh), "drag-\(suffix)", directory)
        write(edgeSwitch(zh: zh), "edge-switch-\(suffix)", directory)

        let suiteName = "io.github.maxiaoyancn.tessera.readme-images"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.removePersistentDomain(forName: suiteName)
        let settings = AppSettings(defaults: defaults)
        fillSampleData(settings, zh: zh)
        let runner = WorkspaceRunner(engine: WindowEngine(), settings: settings)
        let permission = AccessibilityPermission(forcedTrusted: true)
        let heights: [SettingsTab: CGFloat] = [.general: 680, .drag: 520, .custom: 560, .workspaces: 560]
        for tab in [SettingsTab.general, .drag, .custom, .workspaces] {
            let view = SettingsView(settings: settings, permission: permission, workspaceRunner: runner,
                                    onRecordingChanged: { _ in }, selection: tab, height: heights[tab] ?? 560)
            if let data = windowShot(view, title: L10n.text("settings.windowTitle")) {
                write(data, "settings-\(tab.rawValue)-\(suffix)", directory)
            }
        }
        defaults.removePersistentDomain(forName: suiteName)
    }

    // MARK: - 示例数据

    private static func fillSampleData(_ settings: AppSettings, zh: Bool) {
        settings.gap = 8
        let center = CustomLayout(id: UUID(), name: zh ? "中间一半" : "Center Half",
                                  region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1),
                                  shortcut: KeyCombo(keyCode: 0x08, modifiers: [.control, .option, .shift]))
        let left40 = CustomLayout(id: UUID(), name: zh ? "左 40%" : "Left 40%",
                                  region: LayoutRegion(x: 0, y: 0, width: 5.0 / 12, height: 1), shortcut: nil)
        settings.customLayouts = [center, left40]
        settings.workspaces = [
            Workspace(id: UUID(), name: zh ? "写代码" : "Coding", rules: [
                WorkspaceRule(bundleID: "com.microsoft.VSCode", appName: "Visual Studio Code", displayName: nil,
                              placement: .action(.leftTwoThirds)),
                WorkspaceRule(bundleID: "com.google.Chrome", appName: "Google Chrome", displayName: nil,
                              placement: .action(.rightThird)),
                WorkspaceRule(bundleID: "com.tinyspeck.slackmacgap", appName: "Slack", displayName: "4K Display",
                              placement: .action(.maximize)),
            ], shortcut: KeyCombo(keyCode: 0x12, modifiers: [.control, .option, .command])),
            Workspace(id: UUID(), name: zh ? "写文档" : "Writing", rules: [
                WorkspaceRule(bundleID: "com.apple.Notes", appName: "Notes", displayName: nil, placement: .customLayout(center.id)),
            ], shortcut: nil),
        ]
    }

    // MARK: - 配色（和 App 图标一致）

    private static let navy = NSColor(srgbRed: 0.07, green: 0.09, blue: 0.17, alpha: 1)
    private static let panel = NSColor(srgbRed: 0.13, green: 0.17, blue: 0.29, alpha: 1)
    private static let screenFill = NSColor(srgbRed: 0.19, green: 0.24, blue: 0.38, alpha: 1)
    private static let coral = NSColor(srgbRed: 1.00, green: 0.42, blue: 0.36, alpha: 1)
    private static let amber = NSColor(srgbRed: 1.00, green: 0.71, blue: 0.28, alpha: 1)
    private static let teal = NSColor(srgbRed: 0.18, green: 0.77, blue: 0.71, alpha: 1)
    private static let cream = NSColor(srgbRed: 0.96, green: 0.93, blue: 0.86, alpha: 1)
    private static let muted = NSColor(white: 1, alpha: 0.6)

    // MARK: - 首图

    private static func hero(zh: Bool) -> Data {
        drawing(CGSize(width: 1280, height: 560)) { bounds in
            NSGradient(starting: panel, ending: navy)!.draw(in: NSBezierPath(roundedRect: bounds, xRadius: 28, yRadius: 28), angle: 90)
            if let icon = NSApp.applicationIconImage {
                icon.draw(in: CGRect(x: 70, y: 120, width: 150, height: 150))
            }
            text("Tessera", at: CGPoint(x: 72, y: 290), size: 64, weight: .bold, color: .white)
            text(zh ? "用快捷键或拖拽，把窗口摆到该在的位置。" : "Snap windows into place with the keyboard or by dragging.",
                 at: CGPoint(x: 74, y: 375), size: 22, color: cream, width: 470)
            let chips = zh ? ["29 种布局", "拖拽贴靠", "多显示器", "自定义布局", "App 组合"]
                           : ["29 layouts", "Drag to snap", "Multi-display", "Custom layouts", "App workspaces"]
            var x: CGFloat = 74
            var y: CGFloat = 455
            for chip in chips {
                let width = chipWidth(chip)
                if x + width > 560 { x = 74; y += 42 }
                drawChip(chip, at: CGPoint(x: x, y: y))
                x += width + 10
            }
            // 右边：一块带鱼屏上摆好的几扇窗口。
            let screen = CGRect(x: 600, y: 110, width: 620, height: 300)
            drawMonitor(screen)
            let display = Display(frame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height),
                                  visibleFrame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height - 14))
            let engine = WindowEngine()
            engine.gap = 6
            let windows: [(LayoutAction, NSColor)] = [(.leftTwoThirds, coral), (.topRightSixth, amber), (.bottomRightSixth, teal)]
            for (action, color) in windows {
                guard let frame = engine.previewFrame(for: action, on: display, displays: [display]) else { continue }
                drawWindow(frame.offsetBy(dx: screen.minX, dy: screen.minY), color: color)
            }
        }
    }

    // MARK: - 布局一览

    private static func layoutsOverview() -> Data {
        let rows: [[LayoutAction]] = [
            [.leftHalf, .rightHalf, .topHalf, .bottomHalf, .maximize],
            [.topLeftQuarter, .topRightQuarter, .bottomLeftQuarter, .bottomRightQuarter],
            [.leftThird, .centerThird, .rightThird, .leftTwoThirds, .centerTwoThirds, .rightTwoThirds],
            [.firstFourth, .secondFourth, .thirdFourth, .fourthFourth],
            [.topLeftSixth, .topCenterSixth, .topRightSixth, .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth],
        ]
        let cell = CGSize(width: 214, height: 158), pad: CGFloat = 36
        let size = CGSize(width: pad * 2 + cell.width * 6, height: pad * 2 + cell.height * CGFloat(rows.count))
        let screen = CGSize(width: 190, height: 95)
        let display = Display(frame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height),
                              visibleFrame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height - 7))
        let engine = WindowEngine()
        engine.gap = 3
        return drawing(size) { bounds in
            navy.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 24, yRadius: 24).fill()
            for (row, actions) in rows.enumerated() {
                for (column, action) in actions.enumerated() {
                    let origin = CGPoint(x: pad + CGFloat(column) * cell.width, y: pad + CGFloat(row) * cell.height)
                    let screenRect = CGRect(origin: origin, size: screen)
                    drawMiniScreen(screenRect)
                    if let frame = engine.previewFrame(for: action, on: display, displays: [display]) {
                        coral.setFill()
                        NSBezierPath(roundedRect: frame.offsetBy(dx: origin.x, dy: origin.y), xRadius: 4, yRadius: 4).fill()
                    }
                    text(action.title, at: CGPoint(x: origin.x, y: origin.y + screen.height + 10), size: 14,
                         weight: .medium, color: .white, width: cell.width - 14)
                    if let combo = ShortcutMap.defaults[action] {
                        text(KeyComboFormatter.string(for: combo), at: CGPoint(x: origin.x, y: origin.y + screen.height + 31),
                             size: 13, color: muted, monospaced: true)
                    }
                }
            }
        }
    }

    // MARK: - 拖拽区域

    private static func dragZones(zh: Bool) -> Data {
        let size = CGSize(width: 1280, height: 440)
        return drawing(size) { bounds in
            navy.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 24, yRadius: 24).fill()
            let left = CGRect(x: 40, y: 80, width: 580, height: 300)
            let right = CGRect(x: 660, y: 80, width: 580, height: 300)
            text(zh ? "拖到边缘或角落" : "Drag to an edge or corner", at: CGPoint(x: left.minX, y: 36), size: 20, weight: .semibold, color: .white)
            text(zh ? "按住 ⇧ 拖：六分之一和竖条" : "Hold ⇧ while dragging: sixths and columns",
                 at: CGPoint(x: right.minX, y: 36), size: 20, weight: .semibold, color: .white)

            // 普通拖动：区域画得比实际宽，方便看。
            drawMonitor(left)
            let band: CGFloat = 16, corner: CGFloat = 46
            let inner = left.insetBy(dx: 10, dy: 10)
            func zone(_ rect: CGRect, _ color: NSColor) {
                color.withAlphaComponent(0.85).setFill()
                NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()
            }
            for (x, y) in [(inner.minX, inner.minY), (inner.maxX - corner, inner.minY),
                           (inner.minX, inner.maxY - corner), (inner.maxX - corner, inner.maxY - corner)] {
                zone(CGRect(x: x, y: y, width: corner, height: corner), coral)
            }
            let sideTop = inner.minY + corner + 4, sideHeight = inner.height - 2 * corner - 8
            for x in [inner.minX, inner.maxX - band] {
                zone(CGRect(x: x, y: sideTop, width: band, height: sideHeight * 0.22), amber)
                zone(CGRect(x: x, y: sideTop + sideHeight * 0.25, width: band, height: sideHeight * 0.5), teal)
                zone(CGRect(x: x, y: sideTop + sideHeight * 0.78, width: band, height: sideHeight * 0.22), amber)
            }
            zone(CGRect(x: inner.minX + corner + 4, y: inner.minY, width: inner.width - 2 * corner - 8, height: band), cream)
            let bottomX = inner.minX + corner + 4, bottomWidth = inner.width - 2 * corner - 8
            let seams: [(CGFloat, CGFloat, NSColor)] = [(0, 0.29, teal), (0.30, 0.07, amber), (0.38, 0.24, teal), (0.63, 0.07, amber), (0.71, 0.29, teal)]
            for (start, width, color) in seams {
                zone(CGRect(x: bottomX + bottomWidth * start, y: inner.maxY - band, width: bottomWidth * width, height: band), color)
            }
            let labels = zh
                ? [("四个角 → 四分之一", CGPoint(x: inner.minX + 56, y: inner.minY + 26)),
                   ("顶边 → 最大化", CGPoint(x: inner.midX - 50, y: inner.minY + 26)),
                   ("左右边中段 → 半屏", CGPoint(x: inner.minX + 28, y: inner.midY - 10)),
                   ("靠上 / 靠下 → 上 / 下半屏", CGPoint(x: inner.minX + 28, y: inner.midY + 52)),
                   ("底边 → 三分之一，交界处 → 三分之二", CGPoint(x: inner.minX + 56, y: inner.maxY - 48))]
                : [("Corners → quarters", CGPoint(x: inner.minX + 56, y: inner.minY + 26)),
                   ("Top edge → maximize", CGPoint(x: inner.midX - 60, y: inner.minY + 26)),
                   ("Side edges → halves", CGPoint(x: inner.minX + 28, y: inner.midY - 10)),
                   ("Upper / lower part → top / bottom half", CGPoint(x: inner.minX + 28, y: inner.midY + 52)),
                   ("Bottom edge → thirds; where they meet → two-thirds", CGPoint(x: inner.minX + 56, y: inner.maxY - 48))]
            for (label, point) in labels {
                text(label, at: point, size: 14, color: .white)
            }

            // 按住 ⇧：3×2 格子 + 底边四段。
            drawMonitor(right)
            let display = Display(frame: CGRect(x: 0, y: 0, width: right.width, height: right.height),
                                  visibleFrame: CGRect(x: 0, y: 0, width: right.width, height: right.height - 14))
            let engine = WindowEngine()
            engine.gap = 10
            let sixths: [LayoutAction] = [.topLeftSixth, .topCenterSixth, .topRightSixth, .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth]
            for action in sixths {
                guard let frame = engine.previewFrame(for: action, on: display, displays: [display])?
                    .offsetBy(dx: right.minX, dy: right.minY) else { continue }
                let highlighted = action == .topRightSixth
                let path = NSBezierPath(roundedRect: frame, xRadius: 8, yRadius: 8)
                if highlighted {
                    coral.withAlphaComponent(0.85).setFill()
                    path.fill()
                } else {
                    path.lineWidth = 1.5
                    path.setLineDash([6, 4], count: 2, phase: 0)
                    cream.withAlphaComponent(0.6).setStroke()
                    path.stroke()
                }
                text(action.title, at: CGPoint(x: frame.minX + 12, y: frame.minY + 12), size: 13, color: .white, width: frame.width - 20)
            }
            let fourthsY = right.maxY - 26
            let fourthsWidth = (right.width - 50) / 4
            for index in 0..<4 {
                let rect = CGRect(x: right.minX + 10 + CGFloat(index) * (fourthsWidth + 10), y: fourthsY, width: fourthsWidth, height: 14)
                teal.withAlphaComponent(0.85).setFill()
                NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()
            }
            text(zh ? "底边四段 → 第 1～4 条竖条" : "Bottom edge, four parts → columns 1–4",
                 at: CGPoint(x: right.minX, y: right.maxY + 24), size: 14, color: muted)
        }
    }

    // MARK: - 贴边换屏

    private static func edgeSwitch(zh: Bool) -> Data {
        drawing(CGSize(width: 1280, height: 440)) { bounds in
            navy.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 24, yRadius: 24).fill()
            let leftScreen = CGRect(x: 80, y: 110, width: 400, height: 225)
            let rightScreen = CGRect(x: 540, y: 90, width: 640, height: 270)
            drawMonitor(leftScreen)
            drawMonitor(rightScreen)
            text(zh ? "4K 副屏" : "4K display", at: CGPoint(x: leftScreen.minX, y: leftScreen.maxY + 28), size: 13, color: muted)
            text(zh ? "主屏（带鱼屏）" : "Main display (ultrawide)", at: CGPoint(x: rightScreen.minX, y: rightScreen.maxY + 28), size: 13, color: muted)

            let engine = WindowEngine()
            engine.gap = 8
            func frame(_ action: LayoutAction, in screen: CGRect) -> CGRect? {
                let display = Display(frame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height),
                                      visibleFrame: CGRect(x: 0, y: 0, width: screen.width, height: screen.height - 14))
                return engine.previewFrame(for: action, on: display, displays: [display])?.offsetBy(dx: screen.minX, dy: screen.minY)
            }
            if let start = frame(.leftHalf, in: rightScreen) {
                let path = NSBezierPath(roundedRect: start, xRadius: 8, yRadius: 8)
                path.lineWidth = 2
                path.setLineDash([8, 5], count: 2, phase: 0)
                coral.withAlphaComponent(0.8).setStroke()
                path.stroke()
                text(zh ? "已经是左半屏" : "Already the left half", at: CGPoint(x: start.minX + 16, y: start.minY + 16), size: 15, color: cream)
            }
            if let end = frame(.rightHalf, in: leftScreen) {
                drawWindow(end, color: coral)
            }
            let arrow = NSBezierPath()
            arrow.move(to: CGPoint(x: rightScreen.minX + 150, y: rightScreen.midY + 20))
            arrow.curve(to: CGPoint(x: leftScreen.maxX - 60, y: leftScreen.midY + 20),
                        controlPoint1: CGPoint(x: rightScreen.minX + 60, y: rightScreen.maxY + 40),
                        controlPoint2: CGPoint(x: leftScreen.maxX + 20, y: leftScreen.maxY + 40))
            arrow.lineWidth = 4
            amber.setStroke()
            arrow.stroke()
            let tip = CGPoint(x: leftScreen.maxX - 60, y: leftScreen.midY + 20)
            let head = NSBezierPath()
            head.move(to: tip)
            head.line(to: CGPoint(x: tip.x + 18, y: tip.y + 4))
            head.line(to: CGPoint(x: tip.x + 8, y: tip.y + 18))
            head.close()
            amber.setFill()
            head.fill()
            text(zh ? "再按一次 ⌃⌥←，挪到左边那块屏的右半屏" : "Press ⌃⌥← again: it moves to the right half of the display on the left",
                 at: CGPoint(x: 80, y: 36), size: 20, weight: .semibold, color: .white)
        }
    }

    // MARK: - 画图小工具

    private static func drawMonitor(_ rect: CGRect) {
        let bezel = NSBezierPath(roundedRect: rect.insetBy(dx: -6, dy: -6), xRadius: 14, yRadius: 14)
        NSColor(white: 0.02, alpha: 1).setFill()
        bezel.fill()
        screenFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8).fill()
        NSColor(white: 1, alpha: 0.12).setFill()
        NSBezierPath(rect: CGRect(x: rect.minX + 8, y: rect.minY, width: rect.width - 16, height: 14)).fill()
        let stand = CGRect(x: rect.midX - 40, y: rect.maxY + 6, width: 80, height: 10)
        NSColor(white: 0.25, alpha: 1).setFill()
        NSBezierPath(roundedRect: stand, xRadius: 3, yRadius: 3).fill()
    }

    private static func drawMiniScreen(_ rect: CGRect) {
        screenFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
        NSColor(white: 1, alpha: 0.12).setFill()
        NSBezierPath(rect: CGRect(x: rect.minX + 6, y: rect.minY, width: rect.width - 12, height: 7)).fill()
    }

    private static func drawWindow(_ rect: CGRect, color: NSColor) {
        let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
        color.withAlphaComponent(0.92).setFill()
        path.fill()
        NSColor(white: 0, alpha: 0.18).setFill()
        NSBezierPath(roundedRect: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 18), xRadius: 8, yRadius: 8).fill()
        for (index, dot) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
            dot.setFill()
            NSBezierPath(ovalIn: CGRect(x: rect.minX + 8 + CGFloat(index) * 12, y: rect.minY + 5, width: 8, height: 8)).fill()
        }
        NSColor(white: 1, alpha: 0.35).setFill()
        for line in 0..<4 {
            let width = rect.width * [0.55, 0.7, 0.4, 0.62][line]
            guard rect.height > 40 + CGFloat(line) * 16 else { break }
            NSBezierPath(roundedRect: CGRect(x: rect.minX + 14, y: rect.minY + 32 + CGFloat(line) * 16, width: width - 28, height: 6),
                         xRadius: 3, yRadius: 3).fill()
        }
    }

    private static func chipWidth(_ label: String) -> CGFloat {
        (label as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 15, weight: .medium)]).width + 28
    }

    private static func drawChip(_ label: String, at point: CGPoint) {
        let rect = CGRect(x: point.x, y: point.y, width: chipWidth(label), height: 32)
        NSColor(white: 1, alpha: 0.1).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 16, yRadius: 16).fill()
        text(label, at: CGPoint(x: point.x + 14, y: point.y + 7), size: 15, weight: .medium, color: .white)
    }

    private static func text(_ string: String, at point: CGPoint, size: CGFloat, weight: NSFont.Weight = .regular,
                             color: NSColor, width: CGFloat? = nil, monospaced: Bool = false) {
        let font = monospaced ? NSFont.monospacedSystemFont(ofSize: size, weight: weight) : NSFont.systemFont(ofSize: size, weight: weight)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let attributed = NSAttributedString(string: string, attributes: attributes)
        if let width {
            attributed.draw(with: CGRect(x: point.x, y: point.y, width: width, height: size * 4),
                            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        } else {
            attributed.draw(at: point)
        }
    }

    /// 在一张 2 倍分辨率的位图上画图，坐标原点在左上角。
    private static func drawing(_ size: CGSize, _ draw: (CGRect) -> Void) -> Data {
        let scale: CGFloat = 2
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

    /// 把 SwiftUI 界面放进一个不显示出来的窗口，连标题栏一起渲染成图。
    private static func windowShot<V: View>(_ view: V, title: String, appearance: NSAppearance.Name = .aqua) -> Data? {
        let hosting = NSHostingView(rootView: view)
        hosting.frame = CGRect(origin: .zero, size: hosting.fittingSize)
        let window = ScreenshotWindow(contentRect: hosting.frame, styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.title = title
        window.contentView = hosting
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()
        guard let frameView = window.contentView?.superview else { return nil }
        guard let rep = frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds) else { return nil }
        frameView.cacheDisplay(in: frameView.bounds, to: rep)
        return rep.representation(using: .png, properties: [:])
    }

    private static func write(_ data: Data, _ name: String, _ directory: URL) {
        let url = directory.appendingPathComponent("\(name).png")
        try? data.write(to: url)
        print("wrote \(name).png")
    }
}

/// 截图用的窗口：不显示出来，但按活动窗口的样子画（开关、红绿灯是彩色的）。
private final class ScreenshotWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
}
