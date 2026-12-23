import Testing
import TesseraCore

@Suite("最近用的 App：布局摆谁的窗口、关掉窗口后回到谁")
struct RecentAppsTests {
    private let own: Int32 = 1
    private let editor: Int32 = 100
    private let browser: Int32 = 200

    private func used(_ apps: Int32...) -> RecentApps {
        var recent = RecentApps(own: own)
        for app in apps { recent.activated(app) }
        return recent
    }

    @Test("别的 App 在最前面：不管从哪里触发，都摆它")
    func otherAppInFront() {
        let recent = used(editor, browser)
        #expect(recent.target(for: .frontmost, frontmost: editor) == editor)
        #expect(recent.target(for: .dockMenu, frontmost: editor) == editor)
    }

    @Test("Tessera 自己在最前面，从 Dock 菜单选：摆刚才在用的那个 App")
    func ownAppInFrontFromDock() {
        #expect(used(editor, browser, own).target(for: .dockMenu, frontmost: own) == browser)
        #expect(used(browser, editor, own, own).target(for: .dockMenu, frontmost: own) == editor)
    }

    @Test("Tessera 自己在最前面，用快捷键或菜单栏：什么都不做，和没有 Dock 图标时一样")
    func ownAppInFrontFromShortcut() {
        #expect(used(editor, own).target(for: .frontmost, frontmost: own) == nil)
    }

    @Test("刚才在用的 App 退出了：退回到再前面用过的那个")
    func recentAppQuit() {
        var recent = used(editor, browser, own)
        recent.terminated(browser)
        #expect(recent.target(for: .dockMenu, frontmost: own) == editor)
        recent.terminated(editor)
        #expect(recent.target(for: .dockMenu, frontmost: own) == nil)
    }

    @Test("来回切换：只认最近一次的先后")
    func switchingBackAndForth() {
        #expect(used(editor, browser, editor, own).target(for: .dockMenu, frontmost: own) == editor)
    }

    @Test("没有最前面的 App：Dock 菜单摆刚才用的，快捷键什么都不做")
    func nothingInFront() {
        #expect(used(editor).target(for: .dockMenu, frontmost: nil) == editor)
        #expect(used(editor).target(for: .frontmost, frontmost: nil) == nil)
        #expect(used().target(for: .dockMenu, frontmost: nil) == nil)
    }

    @Test("关掉最后一个 Tessera 窗口：回到刚才在用的 App")
    func returnAfterClosingLastWindow() {
        let recent = used(editor, browser, own)
        #expect(recent.appToReturnTo(isActive: true, hasOpenWindow: false) { _ in true } == browser)
    }

    @Test("还有别的 Tessera 窗口开着：不动")
    func stayWhileAnotherWindowIsOpen() {
        let recent = used(editor, own)
        #expect(recent.appToReturnTo(isActive: true, hasOpenWindow: true) { _ in true } == nil)
    }

    @Test("用户已经在用别的 App 了：不动")
    func stayWhenNotActive() {
        let recent = used(editor, browser)
        #expect(recent.appToReturnTo(isActive: false, hasOpenWindow: false) { _ in true } == nil)
    }

    @Test("刚才在用的 App 退出或隐藏了：回到再前面的那个；都不行就不动")
    func returnSkipsUnavailableApps() {
        let recent = used(editor, browser, own)
        #expect(recent.appToReturnTo(isActive: true, hasOpenWindow: false) { $0 != browser } == editor)
        #expect(recent.appToReturnTo(isActive: true, hasOpenWindow: false) { _ in false } == nil)
        #expect(used(own).appToReturnTo(isActive: true, hasOpenWindow: false) { _ in true } == nil)
    }
}
