import CoreGraphics
import Testing
import TesseraCore

@Suite("窗口引擎：多显示器")
struct MultiDisplayTests {
    let engine = WindowEngine()

    @Test("窗口在左边的副屏上：贴到副屏的左半屏（负坐标）")
    func snapOnSecondaryLeft() {
        let window = FakeWindow(CGRect(x: -1500, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -1920, y: 30, width: 960, height: 1050))
    }

    @Test("窗口跨两块屏，大半在主屏：按主屏算")
    func spanningMostlyOnPrimary() {
        let window = FakeWindow(CGRect(x: -200, y: 100, width: 1000, height: 600))
        engine.perform(.leftHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("窗口跨两块屏，大半在副屏：按副屏算")
    func spanningMostlyOnSecondary() {
        let window = FakeWindow(CGRect(x: -800, y: 100, width: 1000, height: 600))
        engine.perform(.rightHalf, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: -960, y: 30, width: 960, height: 1050))
    }

    @Test("副屏在主屏上边：最大化到副屏的可用区域")
    func snapOnSecondaryAbove() {
        let window = FakeWindow(CGRect(x: 100, y: -800, width: 800, height: 600))
        engine.perform(.maximize, on: window, displays: [Screens.ultrawide, Screens.abovePrimary])
        #expect(window.frame == CGRect(x: 0, y: -1050, width: 1920, height: 1050))
    }

    @Test("下一块屏：左边副屏的左半屏 → 主屏的左半屏（相对位置和大小不变）")
    func nextDisplayKeepsRelativeFrame() {
        let window = FakeWindow(CGRect(x: -1920, y: 30, width: 960, height: 1050))
        engine.perform(.nextDisplay, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("下一块屏：最右边那块的下一块是最左边那块，按比例换算")
    func nextDisplayWrapsAround() {
        // 主屏上居中的 800×600：x 占 880/2560，宽占 800/2560；y 占 225/1050，高占 600/1050。
        let window = FakeWindow(CGRect(x: 880, y: 255, width: 800, height: 600))
        engine.perform(.nextDisplay, on: window, displays: Screens.dual)
        // 换到 1920 宽的副屏：x = -1920 + 660，宽 600；高度一样的屏，y 和高不变。
        #expect(window.frame == CGRect(x: -1260, y: 255, width: 600, height: 600))
    }

    @Test("上一块屏：最左边那块的上一块是最右边那块")
    func previousDisplayWrapsAround() {
        let window = FakeWindow(CGRect(x: -1920, y: 30, width: 960, height: 1050))
        engine.perform(.previousDisplay, on: window, displays: Screens.dual)
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("只有一块屏时换屏不动")
    func singleDisplayDoesNothing() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.nextDisplay, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 100, y: 200, width: 800, height: 600))
    }

    @Test("换屏之后按还原，回到原来那块屏上的位置")
    func restoreAfterDisplayMove() {
        let original = CGRect(x: 880, y: 255, width: 800, height: 600)
        let window = FakeWindow(original)
        engine.perform(.nextDisplay, on: window, displays: Screens.dual)
        engine.perform(.restore, on: window, displays: Screens.dual)
        #expect(window.frame == original)
    }
}
