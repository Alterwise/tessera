import CoreGraphics
import Foundation
import Testing
import TesseraCore

/// 跨多块屏的 App 组合：按显示器 UUID 认屏、名字兜底，屏不在就放主屏；记下现在的位置；预览每个 App 落在哪。
/// 测试用的排布：主屏「Ultrawide」x 0～2560；两块同型号的「External Display」，一块在左边 x -1920～0，一块在右边 x 2560～4480。
/// 可用区域都是 y 30～1080（辅助功能坐标）。
@Suite("多屏 App 组合")
struct MultiDisplayWorkspaceTests {
    static let main = Display(frame: CGRect(x: 0, y: 0, width: 2560, height: 1080),
                              visibleFrame: CGRect(x: 0, y: 0, width: 2560, height: 1050), name: "Ultrawide", uuid: "UUID-MAIN")
    static let externalLeft = Display(frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080),
                                      visibleFrame: CGRect(x: -1920, y: 0, width: 1920, height: 1050), name: "External Display", uuid: "UUID-LEFT")
    static let externalRight = Display(frame: CGRect(x: 2560, y: 0, width: 1920, height: 1080),
                                       visibleFrame: CGRect(x: 2560, y: 0, width: 1920, height: 1050), name: "External Display", uuid: "UUID-RIGHT")
    /// 主屏排第一，和 NSScreen.screens 一样；两块外接屏故意先右后左，验证按位置排。
    static let triple = [main, externalRight, externalLeft]

    func rule(_ name: String?, _ uuid: String?, _ placement: Placement, bundleID: String = "com.example.app") -> WorkspaceRule {
        WorkspaceRule(bundleID: bundleID, appName: bundleID, displayName: name, displayUUID: uuid, placement: placement)
    }

    // MARK: - 认屏

    @Test("记了 UUID 的按 UUID 找，同名的两块屏也分得清")
    func uuidWinsOverName() {
        let right = WorkspacePlanner.target(for: rule("External Display", "UUID-RIGHT", .action(.leftHalf)),
                                            displays: Self.triple, customLayouts: [])
        #expect(right == WorkspaceTarget(display: Self.externalRight, placement: .action(.leftHalf)))
        let left = WorkspacePlanner.target(for: rule("External Display", "UUID-LEFT", .action(.leftHalf)),
                                           displays: Self.triple, customLayouts: [])
        #expect(left?.display == Self.externalLeft)
    }

    @Test("两块屏报了同一个 UUID（没有序列号的同型号屏）：再按名字分，分不出取最左边")
    func duplicateUUIDs() {
        var left = Self.externalLeft, right = Self.externalRight
        left.uuid = "UUID-SAME"
        right.uuid = "UUID-SAME"
        right.name = "External Display (2)"
        let byName = WorkspacePlanner.target(for: rule("External Display (2)", "UUID-SAME", .action(.maximize)),
                                             displays: [Self.main, right, left], customLayouts: [])
        #expect(byName?.display == right)
        let leftmost = WorkspacePlanner.target(for: rule("Other", "UUID-SAME", .action(.maximize)),
                                               displays: [Self.main, right, left], customLayouts: [])
        #expect(leftmost?.display == left)
    }

    @Test("旧配置只记了名字：按名字找；同名的几块取最左边那块")
    func oldConfigMatchesByName() {
        let target = WorkspacePlanner.target(for: rule("External Display", nil, .action(.maximize)),
                                             displays: Self.triple, customLayouts: [])
        #expect(target?.display == Self.externalLeft)
        #expect(target?.isFallback == false)
    }

    @Test("UUID 对不上（换了一块同型号的屏）但名字对得上：按名字找，不算回退")
    func replacedMonitorMatchesByName() {
        let target = WorkspacePlanner.target(for: rule("External Display", "UUID-GONE", .action(.maximize)),
                                             displays: [Self.main, Self.externalRight], customLayouts: [])
        #expect(target?.display == Self.externalRight)
        #expect(target?.isFallback == false)
    }

    @Test("记的屏没接：放主屏，标成回退；没记屏的本来就放主屏，不算回退")
    func missingDisplayFallsBackToMain() {
        let missing = WorkspacePlanner.target(for: rule("Studio Display", "UUID-STUDIO", .action(.rightHalf)),
                                              displays: [Self.main], customLayouts: [])
        #expect(missing == WorkspaceTarget(display: Self.main, placement: .action(.rightHalf), isFallback: true))
        let unspecified = WorkspacePlanner.target(for: rule(nil, nil, .action(.rightHalf)), displays: Self.triple, customLayouts: [])
        #expect(unspecified == WorkspaceTarget(display: Self.main, placement: .action(.rightHalf), isFallback: false))
    }

    @Test("一块屏都没有时不崩，返回 nil")
    func noDisplays() {
        #expect(WorkspacePlanner.target(for: rule(nil, nil, .action(.maximize)), displays: [], customLayouts: []) == nil)
    }

    // MARK: - 显示器在界面上的名字

    @Test("同名的显示器按从左到右加编号，不同名的保持原名")
    func displayLabels() {
        #expect(DisplayNaming.labels(for: Self.triple) == ["Ultrawide", "External Display 2", "External Display 1"])
        #expect(DisplayNaming.labels(for: Screens.dual) == ["Ultrawide", "4K Display"])
    }

    // MARK: - 保存和兼容

    @Test("保存当前排布时屏的名字和 UUID 都记下")
    func captureRecordsUUID() {
        let engine = WindowEngine()
        let windows = [
            WindowSnapshot(bundleID: "slack", appName: "Slack", frame: CGRect(x: -1920, y: 30, width: 960, height: 1050)),
            WindowSnapshot(bundleID: "chrome", appName: "Chrome", frame: CGRect(x: 1280, y: 30, width: 1280, height: 1050)),
            WindowSnapshot(bundleID: "mail", appName: "Mail", frame: CGRect(x: 2560, y: 30, width: 1920, height: 1050)),
        ]
        let rules = engine.capture(windows, displays: Self.triple, customLayouts: [])
        #expect(rules.map(\.displayUUID) == ["UUID-LEFT", "UUID-MAIN", "UUID-RIGHT"])
        #expect(rules.map(\.displayName) == ["External Display", "Ultrawide", "External Display"])
        #expect(rules.map(\.placement) == [.action(.leftHalf), .action(.rightHalf), .action(.maximize)])
    }

    @Test("没有 UUID 的屏（测试替身、拿不到的情况）不记 UUID")
    func captureWithoutUUID() {
        let windows = [WindowSnapshot(bundleID: "a", appName: "A", frame: CGRect(x: -1920, y: 30, width: 1920, height: 1050))]
        #expect(WindowEngine().capture(windows, displays: Screens.dual, customLayouts: []).first?.displayUUID == nil)
    }

    @Test("旧版本存的组合（没有 displayUUID）照样读得出来")
    func decodesOldWorkspaces() throws {
        let id = UUID(), ruleID = UUID()
        let json = """
        [{"id":"\(id.uuidString)","name":"写代码","rules":[{"id":"\(ruleID.uuidString)","bundleID":"com.tinyspeck.slackmacgap",\
        "appName":"Slack","displayName":"4K Display","placement":{"action":{"_0":"leftHalf"}}}]}]
        """
        let workspaces = try JSONDecoder().decode([Workspace].self, from: Data(json.utf8))
        #expect(workspaces.first?.rules.first?.displayName == "4K Display")
        #expect(workspaces.first?.rules.first?.displayUUID == nil)
        #expect(workspaces.first?.rules.first?.placement == .action(.leftHalf))
        let target = WorkspacePlanner.target(for: workspaces[0].rules[0], displays: Screens.dual, customLayouts: [])
        #expect(target == WorkspaceTarget(display: Screens.leftOfPrimary, placement: .action(.leftHalf)))
    }

    @Test("新字段存进去再读出来一致")
    func roundTrip() throws {
        let rules = [rule("External Display", "UUID-RIGHT", .region(LayoutRegion(x: 0.1, y: 0.2, width: 0.3, height: 0.4)))]
        let data = try JSONEncoder().encode(rules)
        #expect(try JSONDecoder().decode([WorkspaceRule].self, from: data) == rules)
    }

    // MARK: - 记下现在的位置

    @Test("记下现在的位置：开着的 App 换成现在的屏和位置，没开的保持原样，名字和 id 不变")
    func recapture() {
        let slack = rule("Ultrawide", "UUID-MAIN", .action(.maximize), bundleID: "slack")
        let chrome = rule("External Display", "UUID-LEFT", .action(.leftHalf), bundleID: "chrome")
        let notes = rule(nil, nil, .action(.leftThird), bundleID: "notes")
        let windows: [String: CGRect] = [
            "slack": CGRect(x: -1920, y: 30, width: 960, height: 1050),
            "chrome": CGRect(x: 1280, y: 30, width: 1280, height: 1050),
        ]
        let updated = WindowEngine().recapture([slack, chrome, notes], windows: windows, displays: Self.triple, customLayouts: [])
        #expect(updated.map(\.id) == [slack.id, chrome.id, notes.id])
        #expect(updated.map(\.appName) == ["slack", "chrome", "notes"])
        #expect(updated[0].displayUUID == "UUID-LEFT")
        #expect(updated[0].placement == .action(.leftHalf))
        #expect(updated[1].displayUUID == "UUID-MAIN")
        #expect(updated[1].placement == .action(.rightHalf))
        #expect(updated[2] == notes)
    }

    // MARK: - 预览

    @Test("预览：每个 App 落在哪块屏的哪一块，和真正应用时一样")
    func preview() {
        let engine = WindowEngine()
        let rules = [
            rule("External Display", "UUID-LEFT", .action(.leftHalf), bundleID: "slack"),
            rule(nil, nil, .action(.rightHalf), bundleID: "chrome"),
            rule("External Display", "UUID-RIGHT", .region(LayoutRegion(x: 0.5, y: 0, width: 0.5, height: 0.5)), bundleID: "notes"),
            rule(nil, nil, .action(.center), bundleID: "skipped"),
        ]
        let items = engine.previewFrames(for: rules, displays: Self.triple, customLayouts: [])
        #expect(items.map(\.bundleID) == ["slack", "chrome", "notes"])
        #expect(items[0].display == Self.externalLeft)
        #expect(items[0].frame == CGRect(x: -1920, y: 30, width: 960, height: 1050))
        #expect(items[1].frame == CGRect(x: 1280, y: 30, width: 1280, height: 1050))
        #expect(items[2].frame == CGRect(x: 3520, y: 30, width: 960, height: 525))
        #expect(items.allSatisfy { !$0.isFallback })
    }

    @Test("预览：屏不在时画到主屏上，标成回退；分辨率不同按比例换算")
    func previewFallback() {
        let engine = WindowEngine()
        let rules = [rule("External Display", "UUID-LEFT", .region(LayoutRegion(x: 0.5, y: 0, width: 0.5, height: 1)), bundleID: "slack")]
        let items = engine.previewFrames(for: rules, displays: [Self.main], customLayouts: [])
        #expect(items.count == 1)
        #expect(items[0].display == Self.main)
        #expect(items[0].isFallback)
        #expect(items[0].frame == CGRect(x: 1280, y: 30, width: 1280, height: 1050))
    }

    @Test("预览带上间距，和应用时一致")
    func previewWithGap() {
        let engine = WindowEngine()
        engine.gap = 10
        let items = engine.previewFrames(for: [rule(nil, nil, .action(.leftHalf))], displays: [Self.main], customLayouts: [])
        #expect(items.first?.frame == CGRect(x: 10, y: 40, width: 1265, height: 1030))
    }
}
