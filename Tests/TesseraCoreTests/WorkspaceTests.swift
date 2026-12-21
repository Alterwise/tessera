import CoreGraphics
import Foundation
import Testing
import TesseraCore

/// App 组合。测试用的排布：主屏「Ultrawide」x 0～2560，副屏「4K Display」在左边 x -1920～0；可用区域都是 y 30～1080。
@Suite("App 组合")
struct WorkspaceTests {
    let halfLayout = CustomLayout(id: UUID(), name: "中间一半", region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1), shortcut: nil)

    func rule(_ display: String?, _ placement: Placement) -> WorkspaceRule {
        WorkspaceRule(bundleID: "com.example.app", appName: "Example", displayName: display, placement: placement)
    }

    @Test("按显示器名字找屏")
    func targetOnNamedDisplay() {
        let target = WorkspacePlanner.target(for: rule("4K Display", .action(.leftHalf)), displays: Screens.dual, customLayouts: [])
        #expect(target == WorkspaceTarget(display: Screens.leftOfPrimary, placement: .action(.leftHalf)))
    }

    @Test("那块屏没接、或者没记屏：放主屏")
    func fallsBackToPrimary() {
        let missing = WorkspacePlanner.target(for: rule("Studio Display", .action(.maximize)), displays: Screens.dual, customLayouts: [])
        #expect(missing?.display == Screens.ultrawide)
        let none = WorkspacePlanner.target(for: rule(nil, .action(.maximize)), displays: Screens.dual, customLayouts: [])
        #expect(none?.display == Screens.ultrawide)
    }

    @Test("自定义布局换成它的区域；布局被删了就跳过这条")
    func customLayoutPlacement() {
        let target = WorkspacePlanner.target(for: rule(nil, .customLayout(halfLayout.id)), displays: Screens.dual, customLayouts: [halfLayout])
        #expect(target?.placement == .region(halfLayout.region))
        #expect(WorkspacePlanner.target(for: rule(nil, .customLayout(UUID())), displays: Screens.dual, customLayouts: [halfLayout]) == nil)
    }

    @Test("居中、还原、换屏不能当组合里的位置")
    func relativeActionsAreSkipped() {
        for action in [LayoutAction.center, .restore, .nextDisplay, .previousDisplay] {
            #expect(WorkspacePlanner.target(for: rule(nil, .action(action)), displays: Screens.dual, customLayouts: []) == nil)
        }
    }

    @Test("保存当前排布：落在布局上的记成布局，其余按百分比记，屏按名字记")
    func captureCurrentArrangement() {
        let engine = WindowEngine()
        let windows = [
            WindowSnapshot(bundleID: "com.microsoft.VSCode", appName: "Code", frame: CGRect(x: 0, y: 30, width: 1707, height: 1050)),
            WindowSnapshot(bundleID: "com.google.Chrome", appName: "Chrome", frame: CGRect(x: 1707, y: 30, width: 853, height: 1049)),
            WindowSnapshot(bundleID: "com.tinyspeck.slackmacgap", appName: "Slack", frame: CGRect(x: -1920, y: 30, width: 1920, height: 1050)),
            WindowSnapshot(bundleID: "com.apple.Notes", appName: "Notes", frame: CGRect(x: 256, y: 135, width: 768, height: 525)),
            WindowSnapshot(bundleID: "com.example.half", appName: "Half", frame: CGRect(x: 640, y: 30, width: 1280, height: 1050)),
        ]
        let rules = engine.capture(windows, displays: Screens.dual, customLayouts: [halfLayout])
        #expect(rules.map(\.bundleID) == windows.map(\.bundleID))
        #expect(rules.map(\.displayName) == ["Ultrawide", "Ultrawide", "4K Display", "Ultrawide", "Ultrawide"])
        #expect(rules[0].placement == .action(.leftTwoThirds))
        #expect(rules[1].placement == .action(.rightThird))
        #expect(rules[2].placement == .action(.maximize))
        #expect(rules[3].placement == .region(LayoutRegion(x: 0.1, y: 0.1, width: 0.3, height: 0.5)))
        #expect(rules[4].placement == .customLayout(halfLayout.id))
    }

    @Test("有间距时保存当前排布也认得出布局")
    func captureWithGap() {
        let engine = WindowEngine()
        engine.gap = 10
        let windows = [WindowSnapshot(bundleID: "a", appName: "A", frame: CGRect(x: 10, y: 40, width: 1265, height: 1030))]
        #expect(engine.capture(windows, displays: Screens.dual, customLayouts: []).first?.placement == .action(.leftHalf))
    }

    @Test("保存后再读出来一致")
    func storageRoundTrip() {
        let store = MemoryStore()
        let workspaces = [Workspace(id: UUID(), name: "写代码", rules: [
            rule("4K Display", .action(.maximize)),
            rule(nil, .customLayout(halfLayout.id)),
            rule("Ultrawide", .region(LayoutRegion(x: 0.1, y: 0.1, width: 0.3, height: 0.5))),
        ], shortcut: KeyCombo(keyCode: Key.one, modifiers: ctrlOptCmd))]
        WorkspaceStorage.save(workspaces, to: store)
        #expect(WorkspaceStorage.load(from: store) == workspaces)
        #expect(WorkspaceStorage.load(from: MemoryStore()).isEmpty)
    }
}
