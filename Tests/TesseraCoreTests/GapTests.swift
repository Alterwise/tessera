import CoreGraphics
import Testing
import TesseraCore

/// 窗口间距：窗口和屏幕边缘之间留一个间距，相邻两个窗口之间也正好留一个间距（各让一半）。
/// 主屏可用区域在辅助功能坐标里是 x 0～2560，y 30～1080。
@Suite("窗口引擎：窗口间距")
struct GapTests {
    func engine(gap: CGFloat) -> WindowEngine {
        let engine = WindowEngine()
        engine.gap = gap
        return engine
    }

    @Test("间距 10：左右半屏外侧留 10，中间两窗之间正好 10", arguments: [
        LayoutCase(.leftHalf, 10, 40, 1265, 1030),
        LayoutCase(.rightHalf, 1285, 40, 1265, 1030),
        LayoutCase(.maximize, 10, 40, 2540, 1030),
        // 左上六分之一 (0, 30, 853, 525)：左、上贴屏幕边留 10，右、下挨着别的格子各让 5。
        LayoutCase(.topLeftSixth, 10, 40, 838, 510),
        // 中间三分之一 (853, 30, 854, 1050)：左右都挨着别的格子。
        LayoutCase(.centerThird, 858, 40, 844, 1030),
    ])
    func gapApplied(_ c: LayoutCase) {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine(gap: 10).perform(c.action, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == c.expected)
    }

    @Test("居中不受间距影响")
    func centerIgnoresGap() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine(gap: 10).perform(.center, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 880, y: 255, width: 800, height: 600))
    }

    @Test("预览框也按间距算")
    func previewIncludesGap() {
        #expect(engine(gap: 10).previewFrame(for: .leftHalf, on: Screens.ultrawide, displays: [Screens.ultrawide])
                == CGRect(x: 10, y: 40, width: 1265, height: 1030))
    }

    @Test("有间距时边缘换屏照样认得「已经在这个布局上」")
    func edgeSwitchWithGap() {
        let window = FakeWindow(CGRect(x: 10, y: 40, width: 1265, height: 1030))
        engine(gap: 10).perform(.leftHalf, on: window, displays: Screens.dual)
        // 副屏右半屏 (-960, 30, 960, 1050)：左边挨着格子让 5，其余贴屏幕边留 10。
        #expect(window.frame == CGRect(x: -955, y: 40, width: 945, height: 1030))
    }
}
