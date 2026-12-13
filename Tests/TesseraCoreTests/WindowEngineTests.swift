import CoreGraphics
import Testing
import TesseraCore

@Suite("窗口引擎")
struct WindowEngineTests {
    let engine = WindowEngine()

    @Test("左半屏：占主屏可用区域的左边一半，不压菜单栏")
    func leftHalfOnPrimary() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.leftHalf, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1280, height: 1050))
    }

    @Test("右半屏：占主屏可用区域的右边一半")
    func rightHalfOnPrimary() {
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(.rightHalf, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == CGRect(x: 1280, y: 30, width: 1280, height: 1050))
    }
}
