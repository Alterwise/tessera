import CoreGraphics
import Testing
import TesseraCore

/// 一条「动作 → 期望的窗口框」用例。期望值都是手算的具体数字。
struct LayoutCase: Sendable, CustomTestStringConvertible {
    let action: LayoutAction
    let expected: CGRect
    var testDescription: String { action.rawValue }
    init(_ action: LayoutAction, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
        self.action = action
        self.expected = CGRect(x: x, y: y, width: width, height: height)
    }
}

@Suite("窗口引擎")
struct WindowEngineTests {
    let engine = WindowEngine()

    /// 主屏 2560×1080，菜单栏 30 点：可用区域在辅助功能坐标里是 x 0～2560，y 30～1080。
    @Test("横屏上各布局的位置和大小", arguments: [
        LayoutCase(.leftHalf, 0, 30, 1280, 1050),
        LayoutCase(.rightHalf, 1280, 30, 1280, 1050),
        LayoutCase(.topHalf, 0, 30, 2560, 525),
        LayoutCase(.bottomHalf, 0, 555, 2560, 525),
        LayoutCase(.topLeftQuarter, 0, 30, 1280, 525),
        LayoutCase(.topRightQuarter, 1280, 30, 1280, 525),
        LayoutCase(.bottomLeftQuarter, 0, 555, 1280, 525),
        LayoutCase(.bottomRightQuarter, 1280, 555, 1280, 525),
        // 2560 / 3 = 853.33：边界取整到 853 和 1707，中间那块宽 854。
        LayoutCase(.leftThird, 0, 30, 853, 1050),
        LayoutCase(.centerThird, 853, 30, 854, 1050),
        LayoutCase(.rightThird, 1707, 30, 853, 1050),
        LayoutCase(.leftTwoThirds, 0, 30, 1707, 1050),
        LayoutCase(.rightTwoThirds, 853, 30, 1707, 1050),
        // 中间三分之二：左右各留六分之一，2560 / 6 = 426.67 → 427 和 2133。
        LayoutCase(.centerTwoThirds, 427, 30, 1706, 1050),
        LayoutCase(.firstFourth, 0, 30, 640, 1050),
        LayoutCase(.secondFourth, 640, 30, 640, 1050),
        LayoutCase(.thirdFourth, 1280, 30, 640, 1050),
        LayoutCase(.fourthFourth, 1920, 30, 640, 1050),
        LayoutCase(.topLeftSixth, 0, 30, 853, 525),
        LayoutCase(.topCenterSixth, 853, 30, 854, 525),
        LayoutCase(.topRightSixth, 1707, 30, 853, 525),
        LayoutCase(.bottomLeftSixth, 0, 555, 853, 525),
        LayoutCase(.bottomCenterSixth, 853, 555, 854, 525),
        LayoutCase(.bottomRightSixth, 1707, 555, 853, 525),
        LayoutCase(.maximize, 0, 30, 2560, 1050),
    ])
    func landscapeLayouts(_ c: LayoutCase) {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(c.action, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == c.expected)
    }

    /// 竖屏上按列切的布局改成按行切；半屏、四分之一不变。六分之一变成 2 列 × 3 行，按阅读顺序排。
    @Test("竖屏上各布局的位置和大小", arguments: [
        LayoutCase(.leftHalf, 0, 30, 540, 1890),
        LayoutCase(.topRightQuarter, 540, 30, 540, 945),
        LayoutCase(.leftThird, 0, 30, 1080, 630),
        LayoutCase(.centerThird, 0, 660, 1080, 630),
        LayoutCase(.rightThird, 0, 1290, 1080, 630),
        LayoutCase(.leftTwoThirds, 0, 30, 1080, 1260),
        LayoutCase(.rightTwoThirds, 0, 660, 1080, 1260),
        LayoutCase(.centerTwoThirds, 0, 345, 1080, 1260),
        // 1890 / 4 = 472.5：边界取整到 473、945、1418。
        LayoutCase(.firstFourth, 0, 30, 1080, 473),
        LayoutCase(.secondFourth, 0, 503, 1080, 472),
        LayoutCase(.thirdFourth, 0, 975, 1080, 473),
        LayoutCase(.fourthFourth, 0, 1448, 1080, 472),
        LayoutCase(.topLeftSixth, 0, 30, 540, 630),
        LayoutCase(.topCenterSixth, 540, 30, 540, 630),
        LayoutCase(.topRightSixth, 0, 660, 540, 630),
        LayoutCase(.bottomLeftSixth, 540, 660, 540, 630),
        LayoutCase(.bottomCenterSixth, 0, 1290, 540, 630),
        LayoutCase(.bottomRightSixth, 540, 1290, 540, 630),
    ])
    func portraitLayouts(_ c: LayoutCase) {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 600, height: 600))
        engine.perform(c.action, on: window, displays: [Screens.portrait])
        #expect(window.frame == c.expected)
    }

    @Test("居中：大小不变，放到可用区域正中")
    func centerKeepsSize() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.center, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 880, y: 255, width: 800, height: 600))
    }

    @Test("居中：窗口比可用区域还大时缩进可用区域")
    func centerShrinksOversizedWindow() {
        let window = FakeWindow(CGRect(x: 0, y: 0, width: 3000, height: 1200))
        engine.perform(.center, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 0, y: 30, width: 2560, height: 1050))
    }

    @Test("还原：回到贴靠前的位置和大小")
    func restoreAfterSnap() {
        let original = CGRect(x: 100, y: 200, width: 800, height: 600)
        let window = FakeWindow(original)
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == original)
    }

    @Test("还原：连续贴靠几次后，回到第一次贴靠之前")
    func restoreAfterSeveralSnaps() {
        let original = CGRect(x: 100, y: 200, width: 800, height: 600)
        let window = FakeWindow(original)
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        engine.perform(.rightThird, on: window, displays: [Screens.ultrawide])
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == original)
    }

    @Test("还原：贴靠后被手动挪过，再贴靠一次，还原到手动挪过的位置")
    func restoreAfterManualMove() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        let moved = CGRect(x: 300, y: 400, width: 700, height: 500)
        window.setFrame(moved)
        engine.perform(.rightHalf, on: window, displays: [Screens.ultrawide])
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == moved)
    }

    @Test("还原：没被贴靠过的窗口不动；还原过一次后再按也不动")
    func restoreWithoutRecordDoesNothing() {
        let original = CGRect(x: 100, y: 200, width: 800, height: 600)
        let untouched = FakeWindow(original, id: "untouched")
        engine.perform(.restore, on: untouched, displays: [Screens.ultrawide])
        #expect(untouched.frame == original)

        let window = FakeWindow(original)
        engine.perform(.maximize, on: window, displays: [Screens.ultrawide])
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        window.setFrame(CGRect(x: 10, y: 50, width: 400, height: 300))
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 10, y: 50, width: 400, height: 300))
    }

    @Test("还原：不同窗口各记各的")
    func restoreIsPerWindow() {
        let a = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600), id: "a")
        let b = FakeWindow(CGRect(x: 500, y: 300, width: 600, height: 400), id: "b")
        engine.perform(.leftHalf, on: a, displays: [Screens.ultrawide])
        engine.perform(.rightHalf, on: b, displays: [Screens.ultrawide])
        engine.perform(.restore, on: a, displays: [Screens.ultrawide])
        #expect(a.frame == CGRect(x: 100, y: 200, width: 800, height: 600))
        #expect(b.frame == CGRect(x: 1280, y: 30, width: 1280, height: 1050))
    }

    @Test("最小宽度比目标宽：贴着目标那一侧的屏幕边，不伸出屏幕", arguments: [
        // 右半屏，窗口最窄 1500：右边贴住屏幕右边。
        LayoutCase(.rightHalf, 1060, 30, 1500, 1050),
        // 左半屏：左边贴住屏幕左边。
        LayoutCase(.leftHalf, 0, 30, 1500, 1050),
        // 中间三分之一（853～1707，中心 1280）两边都不贴：以目标中心为中心。
        LayoutCase(.centerThird, 530, 30, 1500, 1050),
    ])
    func minimumWidth(_ c: LayoutCase) {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600),
                                minimumSize: CGSize(width: 1500, height: 0))
        engine.perform(c.action, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == c.expected)
    }

    @Test("最小高度比目标高：下半屏贴住屏幕下边")
    func minimumHeight() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600),
                                minimumSize: CGSize(width: 0, height: 700))
        engine.perform(.bottomHalf, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 0, y: 380, width: 2560, height: 700))
    }

    @Test("拖拽预览框：目标在哪块屏，就按那块屏的可用区域算")
    func previewFrameOnGivenDisplay() {
        #expect(engine.previewFrame(for: .leftHalf, on: Screens.leftOfPrimary, displays: Screens.dual)
                == CGRect(x: -1920, y: 30, width: 960, height: 1050))
        #expect(engine.previewFrame(for: .topRightSixth, on: Screens.ultrawide, displays: Screens.dual)
                == CGRect(x: 1707, y: 30, width: 853, height: 525))
    }

    @Test("拖拽预览框：居中、还原、换屏没有固定目标")
    func previewFrameForActionsWithoutFixedTarget() {
        for action in [LayoutAction.center, .restore, .nextDisplay, .previousDisplay] {
            #expect(engine.previewFrame(for: action, on: Screens.ultrawide, displays: [Screens.ultrawide]) == nil)
        }
    }

    @Test("拖拽松手：贴到指定的那块屏，不管窗口现在在哪块屏")
    func performOnTargetDisplay() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: Screens.dual, targetDisplay: Screens.leftOfPrimary)
        #expect(window.frame == CGRect(x: -1920, y: 30, width: 960, height: 1050))
    }

    @Test("拖走恢复原尺寸：缩回贴靠前的大小，鼠标还在标题栏同样的相对位置")
    func unsnapRestoresSizeUnderCursor() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        // 用户刚开始拖：窗口已经跟着鼠标挪了一点，大小没变。鼠标在标题栏横向 (640-10)/1280 处。
        window.setFrame(CGRect(x: 10, y: 40, width: 1280, height: 1050))
        let restored = engine.unsnapFrame(for: window, cursor: CGPoint(x: 640, y: 50))
        // 新宽 800，鼠标仍在 0.4921875 处：x = 640 - 393.75，取整 246；顶边不变。
        #expect(restored == CGRect(x: 246, y: 40, width: 800, height: 600))
    }

    @Test("拖走恢复原尺寸：没被贴靠过的窗口不恢复")
    func unsnapWithoutRecord() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        #expect(engine.unsnapFrame(for: window, cursor: CGPoint(x: 300, y: 210)) == nil)
    }

    @Test("拖走恢复原尺寸：贴靠后被改过大小的不恢复")
    func unsnapAfterResize() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        window.setFrame(CGRect(x: 0, y: 30, width: 1000, height: 1050))
        #expect(engine.unsnapFrame(for: window, cursor: CGPoint(x: 500, y: 40)) == nil)
    }

    @Test("拖走恢复过一次后，就不算贴靠状态了：再拖、按还原都不动")
    func unsnapClearsRecord() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        if let restored = engine.unsnapFrame(for: window, cursor: CGPoint(x: 640, y: 40)) {
            window.setFrame(restored)
        }
        #expect(engine.unsnapFrame(for: window, cursor: CGPoint(x: 640, y: 40)) == nil)
        let afterDrag = window.frame
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == afterDrag)
    }
}
