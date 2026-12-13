import CoreGraphics
import Foundation
import Testing
import TesseraCore

@Suite("自定义布局")
struct CustomLayoutTests {
    @Test("12×6 格子框选换成百分比：左边 5 列、整高")
    func regionFromGrid() {
        let region = LayoutRegion(grid: GridSelection(column: 0, row: 0, columnSpan: 5, rowSpan: 6))
        #expect(region == LayoutRegion(x: 0, y: 0, width: 5.0 / 12, height: 1))
    }

    @Test("和格子对齐的百分比能换回格子；对不齐的换不回")
    func gridSelectionRoundTrip() {
        let aligned = LayoutRegion(x: 0.25, y: 0.5, width: 0.5, height: 0.5)
        #expect(aligned.gridSelection == GridSelection(column: 3, row: 3, columnSpan: 6, rowSpan: 3))
        #expect(LayoutRegion(x: 0.37, y: 0, width: 0.4, height: 1).gridSelection == nil)
    }

    @Test("超出范围的百分比收回到屏幕内，宽高至少一格的大小")
    func clamping() {
        let region = LayoutRegion(x: 0.9, y: -0.2, width: 0.5, height: 0).clamped
        #expect(region.x == 0.9)
        #expect(region.y == 0)
        #expect(abs(region.width - 0.1) < 1e-9)
        #expect(abs(region.height - 1.0 / 6) < 1e-9)
    }

    @Test("按百分比套到窗口所在屏的可用区域：左 5/12，边界取整")
    func performRegion() {
        let engine = WindowEngine()
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(region: LayoutRegion(x: 0, y: 0, width: 5.0 / 12, height: 1), on: window, displays: [Screens.ultrawide])
        // 2560 × 5/12 = 1066.67，取整 1067。
        #expect(window.frame == CGRect(x: 0, y: 30, width: 1067, height: 1050))
    }

    @Test("带鱼屏正中间 50% 宽，加 10 点间距")
    func performCenteredRegionWithGap() {
        let engine = WindowEngine()
        engine.gap = 10
        let window = FakeWindow(CGRect(x: 100, y: 200, width: 800, height: 600))
        engine.perform(region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1), on: window, displays: [Screens.ultrawide])
        // (640, 30, 1280, 1050)：左右挨着空白区各让 5，上下贴边各留 10。
        #expect(window.frame == CGRect(x: 645, y: 40, width: 1270, height: 1030))
    }

    @Test("自定义布局贴靠后也能还原")
    func restoreAfterRegion() {
        let engine = WindowEngine()
        let original = CGRect(x: 100, y: 200, width: 800, height: 600)
        let window = FakeWindow(original)
        engine.perform(region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1), on: window, displays: [Screens.ultrawide])
        engine.perform(.restore, on: window, displays: [Screens.ultrawide])
        #expect(window.frame == original)
    }

    @Test("保存后再读出来一致")
    func storageRoundTrip() {
        let store = MemoryStore()
        let layouts = [
            CustomLayout(id: UUID(), name: "中间一半", region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1),
                         shortcut: KeyCombo(keyCode: Key.c, modifiers: [.control, .option, .shift])),
            CustomLayout(id: UUID(), name: "左 40%", region: LayoutRegion(x: 0, y: 0, width: 0.4, height: 1), shortcut: nil),
        ]
        CustomLayoutStorage.save(layouts, to: store)
        #expect(CustomLayoutStorage.load(from: store) == layouts)
        #expect(CustomLayoutStorage.load(from: MemoryStore()).isEmpty)
    }
}

@Suite("快捷键：三类一起查撞键")
struct ShortcutRegistryTests {
    let layoutID = UUID()
    let workspaceID = UUID()
    var registry: ShortcutRegistry {
        ShortcutRegistry(
            shortcuts: .defaults,
            customLayouts: [CustomLayout(id: layoutID, name: "中间一半", region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1),
                                         shortcut: KeyCombo(keyCode: Key.c, modifiers: ctrlOptShift))],
            workspaces: [Workspace(id: workspaceID, name: "写代码", rules: [],
                                   shortcut: KeyCombo(keyCode: Key.one, modifiers: ctrlOptCmd))])
    }

    @Test("组合键被 29 个动作之一占了")
    func ownedByAction() {
        #expect(registry.owner(of: KeyCombo(keyCode: Key.leftArrow, modifiers: ctrlOpt)) == .action(.leftHalf))
    }

    @Test("组合键被自定义布局或 App 组合占了")
    func ownedByCustomLayoutOrWorkspace() {
        #expect(registry.owner(of: KeyCombo(keyCode: Key.c, modifiers: ctrlOptShift)) == .customLayout(layoutID))
        #expect(registry.owner(of: KeyCombo(keyCode: Key.one, modifiers: ctrlOptCmd)) == .workspace(workspaceID))
    }

    @Test("查的时候排除自己；没人用就是 nil")
    func excludingSelfAndFree() {
        #expect(registry.owner(of: KeyCombo(keyCode: Key.c, modifiers: ctrlOptShift), excluding: .customLayout(layoutID)) == nil)
        #expect(registry.owner(of: KeyCombo(keyCode: Key.l, modifiers: [.command, .shift])) == nil)
    }

    @Test("所有有键的目标，用来注册全局快捷键")
    func allBindings() {
        let bindings = registry.allBindings
        #expect(bindings[.action(.maximize)] == KeyCombo(keyCode: Key.returnKey, modifiers: ctrlOpt))
        #expect(bindings[.customLayout(layoutID)] == KeyCombo(keyCode: Key.c, modifiers: ctrlOptShift))
        #expect(bindings[.workspace(workspaceID)] == KeyCombo(keyCode: Key.one, modifiers: ctrlOptCmd))
        #expect(bindings.count == 31)
    }
}
