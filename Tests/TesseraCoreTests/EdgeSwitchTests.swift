import CoreGraphics
import Testing
import TesseraCore

/// 边缘换屏：窗口已经在贴边的布局上，往边缘方向再按同一个键，挪到相邻的屏并换成镜像布局。
/// 测试用的排布：副屏在左边（辅助功能坐标 x -1920～0），主屏 x 0～2560；两块屏的可用区域都是 y 30～1080。
@Suite("窗口引擎：边缘换屏")
struct EdgeSwitchTests {
    let engine = WindowEngine()
    let aboveDisplays = [Screens.ultrawide, Screens.abovePrimary]

    @Test("左半屏再按 ⌃⌥←：到左边那块屏的右半屏")
    func leftHalfMovesLeft() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 1050))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -960, y: 30, width: 960, height: 1050))
    }

    @Test("右三分之一再按：到右边那块屏的左三分之一")
    func rightThirdMovesRight() {
        let window = FakeWindow(CGRect(x: -640, y: 30, width: 640, height: 1050))
        engine.perform(.rightThird, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 853, height: 1050))
    }

    @Test("第 1 条竖条再按：到左边那块屏的第 4 条")
    func firstFourthMovesLeft() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 640, height: 1050))
        engine.perform(.firstFourth, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -480, y: 30, width: 480, height: 1050))
    }

    @Test("左上四分之一再按：左边有屏就到左边那块屏的右上四分之一")
    func cornerPrefersHorizontal() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 525))
        engine.perform(.topLeftQuarter, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -960, y: 30, width: 960, height: 525))
    }

    @Test("左上四分之一再按：左边没屏、上面有屏，到上面那块屏的左下四分之一")
    func cornerFallsBackToVertical() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 525))
        engine.perform(.topLeftQuarter, on: window, displays: aboveDisplays)
        #expect(window.frame == CGRect(x: 0, y: -525, width: 960, height: 525))
    }

    @Test("上半屏再按 ⌃⌥↑：到上面那块屏的下半屏")
    func topHalfMovesUp() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 2560, height: 525))
        engine.perform(.topHalf, on: window, displays: aboveDisplays)
        #expect(window.frame == CGRect(x: 0, y: -525, width: 1920, height: 525))
    }

    @Test("右上六分之一再按：到右边那块屏的左上六分之一")
    func sixthMovesRight() {
        let window = FakeWindow(CGRect(x: -640, y: 30, width: 640, height: 525))
        engine.perform(.topRightSixth, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 853, height: 525))
    }

    @Test("最边上那块屏再往外按：不动，也不绕回另一头")
    func outermostDisplayStays() {
        let window = FakeWindow(CGRect(x: -1920, y: 30, width: 960, height: 1050))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -1920, y: 30, width: 960, height: 1050))
        let bottom = FakeWindow(CGRect(x: 0, y: 555, width: 2560, height: 525), id: "bottom")
        engine.perform(.bottomHalf, on: bottom, displays: aboveDisplays)
        #expect(bottom.frame == CGRect(x: 0, y: 555, width: 2560, height: 525))
    }

    @Test("中间的布局再按不换屏")
    func centeredLayoutsStay() {
        let window = FakeWindow(CGRect(x: 853, y: 30, width: 854, height: 1050))
        engine.perform(.centerThird, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 853, y: 30, width: 854, height: 1050))
    }

    @Test("还没在这个布局上：先贴到当前屏，不换屏")
    func firstPressSnapsOnCurrentDisplay() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("差几个点也算已经在这个布局上（有的 App 会少 1 点高度）")
    func toleranceCountsAsInLayout() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 1049))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -960, y: 30, width: 960, height: 1050))
    }

    @Test("开关关掉：再按就停在原位")
    func disabledKeepsWindow() {
        let engine = WindowEngine()
        engine.edgeSwitchEnabled = false
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 1050))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("拖拽松手（指定了目标屏）时不换屏")
    func dragDropNeverSwitches() {
        let window = FakeWindow(CGRect(x: 0, y: 30, width: 1280, height: 1050))
        engine.perform(.leftHalf, on: window, displays: Screens.dual, targetDisplay: Screens.ultrawide)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }
}
