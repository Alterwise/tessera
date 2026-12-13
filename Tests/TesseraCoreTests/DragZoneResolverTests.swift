import CoreGraphics
import Testing
import TesseraCore

/// 一条「鼠标位置 → 期望命中的动作」用例。鼠标用辅助功能坐标。
struct ZoneCase: Sendable, CustomTestStringConvertible {
    let point: CGPoint
    let expected: LayoutAction?
    var testDescription: String { "(\(Int(point.x)), \(Int(point.y))) → \(expected?.rawValue ?? "无")" }
    init(_ x: CGFloat, _ y: CGFloat, _ expected: LayoutAction?) {
        point = CGPoint(x: x, y: y)
        self.expected = expected
    }
}

@Suite("拖拽区域判断")
struct DragZoneResolverTests {
    /// 边缘一窄条 8 点宽，角沿着边各占 40 点。主屏在辅助功能坐标里是 x 0～2560，y 0～1080。
    let resolver = DragZoneResolver(edgeThickness: 8, cornerSize: 40)

    @Test("普通拖动：角、边、顶边、底边分段", arguments: [
        ZoneCase(2, 2, .topLeftQuarter),
        ZoneCase(30, 3, .topLeftQuarter),
        ZoneCase(3, 30, .topLeftQuarter),
        ZoneCase(2557, 2, .topRightQuarter),
        ZoneCase(2, 1077, .bottomLeftQuarter),
        ZoneCase(2557, 1077, .bottomRightQuarter),
        ZoneCase(3, 540, .leftHalf),
        ZoneCase(2556, 540, .rightHalf),
        ZoneCase(3, 200, .topHalf),
        ZoneCase(3, 900, .bottomHalf),
        ZoneCase(2556, 100, .topHalf),
        ZoneCase(2556, 1000, .bottomHalf),
        ZoneCase(1280, 3, .maximize),
        ZoneCase(400, 1077, .leftThird),
        ZoneCase(853, 1077, .leftTwoThirds),
        ZoneCase(1280, 1077, .centerThird),
        ZoneCase(1707, 1077, .rightTwoThirds),
        ZoneCase(2300, 1077, .rightThird),
        ZoneCase(1280, 540, nil),
        ZoneCase(20, 540, nil),
    ])
    func normalZones(_ c: ZoneCase) {
        let target = resolver.target(at: c.point, displays: [Screens.ultrawide], fineMode: false)
        #expect(target?.action == c.expected)
        if c.expected != nil { #expect(target?.display == Screens.ultrawide) }
    }

    @Test("两块屏相邻的边：停在哪块屏那一窄条里，就贴哪块屏")
    func sharedEdgeBetweenDisplays() {
        // 副屏在左边，x -1920～0。
        let onSecondary = resolver.target(at: CGPoint(x: -3, y: 540), displays: Screens.dual, fineMode: false)
        #expect(onSecondary == DragTarget(action: .rightHalf, display: Screens.leftOfPrimary))
        let onPrimary = resolver.target(at: CGPoint(x: 2, y: 540), displays: Screens.dual, fineMode: false)
        #expect(onPrimary == DragTarget(action: .leftHalf, display: Screens.ultrawide))
        let farLeft = resolver.target(at: CGPoint(x: -1918, y: 540), displays: Screens.dual, fineMode: false)
        #expect(farLeft == DragTarget(action: .leftHalf, display: Screens.leftOfPrimary))
    }

    @Test("鼠标不在任何一块屏上：没有命中")
    func outsideAllDisplays() {
        #expect(resolver.target(at: CGPoint(x: 5000, y: 540), displays: Screens.dual, fineMode: false) == nil)
    }

    @Test("按住 ⇧：屏幕分成 3×2 格子贴六分之一，底边分四段贴竖条", arguments: [
        ZoneCase(400, 300, .topLeftSixth),
        ZoneCase(1280, 300, .topCenterSixth),
        ZoneCase(2300, 300, .topRightSixth),
        ZoneCase(400, 800, .bottomLeftSixth),
        ZoneCase(1280, 800, .bottomCenterSixth),
        ZoneCase(2300, 800, .bottomRightSixth),
        // 角上也一样按格子算，不再是四分之一。
        ZoneCase(2, 2, .topLeftSixth),
        ZoneCase(300, 1077, .firstFourth),
        ZoneCase(900, 1077, .secondFourth),
        ZoneCase(1500, 1077, .thirdFourth),
        ZoneCase(2400, 1077, .fourthFourth),
    ])
    func fineZones(_ c: ZoneCase) {
        let target = resolver.target(at: c.point, displays: [Screens.ultrawide], fineMode: true)
        #expect(target?.action == c.expected)
    }

    @Test("按住 ⇧ 在竖屏上：2 列 × 3 行，按阅读顺序对应六分之一")
    func fineZonesOnPortrait() {
        // 竖屏在辅助功能坐标里是 x 0～1080，y 0～1920。右列中间一行是第 4 格。
        let target = resolver.target(at: CGPoint(x: 800, y: 1000), displays: [Screens.portrait], fineMode: true)
        #expect(target?.action == .bottomLeftSixth)
    }

    @Test("边缘宽度可调：改成 16 点后，离左边 12 点也算碰到边")
    func adjustableEdgeThickness() {
        let wide = DragZoneResolver(edgeThickness: 16, cornerSize: 40)
        #expect(wide.target(at: CGPoint(x: 12, y: 540), displays: [Screens.ultrawide], fineMode: false)?.action == .leftHalf)
        #expect(resolver.target(at: CGPoint(x: 12, y: 540), displays: [Screens.ultrawide], fineMode: false) == nil)
    }
}
