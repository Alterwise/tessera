import CoreGraphics
import Foundation
import Testing
import TesseraCore

/// App 组合里的「桌面」（macOS 的 Space）。桌面按系统给的 UUID 记，编号每次按当时的排布现算。
/// 测试用的排布：内建屏 3 个桌面、左边外接屏 2 个、右边外接屏 6 个，调度中心里的编号依次是 1～3、4～5、6～11。
@Suite("App 组合的桌面")
struct DesktopTests {
    static let builtIn = Display(frame: CGRect(x: 0, y: 0, width: 1470, height: 956),
                                 visibleFrame: CGRect(x: 0, y: 0, width: 1470, height: 920), name: "Built-in", uuid: "D-BUILTIN")
    /// 两块外接屏比内建屏高，AppKit 坐标里 y 从 -131 起；可用区域在辅助功能坐标里是 y -323～1087。
    static let extLeft = Display(frame: CGRect(x: 1470, y: -131, width: 2560, height: 1440),
                                visibleFrame: CGRect(x: 1470, y: -131, width: 2560, height: 1410), name: "外接屏 1", uuid: "D-EXT1")
    static let extRight = Display(frame: CGRect(x: 4030, y: -131, width: 2560, height: 1440),
                                 visibleFrame: CGRect(x: 4030, y: -131, width: 2560, height: 1410), name: "外接屏 2", uuid: "D-EXT2")
    static let displays = [builtIn, extLeft, extRight]

    static let layout = [
        DisplayDesktops(displayUUID: "D-BUILTIN", desktopUUIDs: ["S1", "S2", "S3"], currentUUID: "S1"),
        DisplayDesktops(displayUUID: "D-EXT1", desktopUUIDs: ["S4", "S5"], currentUUID: "S4"),
        DisplayDesktops(displayUUID: "D-EXT2", desktopUUIDs: ["S6", "S7", "S8", "S9", "S10", "S11"], currentUUID: "S6"),
    ]

    func rule(_ display: Display?, desktop: String?, _ placement: Placement = .action(.leftHalf),
              bundleID: String = "com.example.app") -> WorkspaceRule {
        WorkspaceRule(bundleID: bundleID, appName: bundleID, displayName: display?.name, displayUUID: display?.uuid,
                      desktopUUID: desktop, placement: placement)
    }

    // MARK: - 编号

    @Test("桌面的编号：这块屏上第几个，和调度中心里的全局编号（各屏接着数）")
    func positions() {
        #expect(DesktopPlanner.position(of: "S1", in: Self.layout) == DesktopPosition(displayUUID: "D-BUILTIN", index: 1, number: 1))
        #expect(DesktopPlanner.position(of: "S5", in: Self.layout) == DesktopPosition(displayUUID: "D-EXT1", index: 2, number: 5))
        #expect(DesktopPlanner.position(of: "S7", in: Self.layout) == DesktopPosition(displayUUID: "D-EXT2", index: 2, number: 7))
        #expect(DesktopPlanner.position(of: "GONE", in: Self.layout) == nil)
    }

    @Test("重排、增删以后编号跟着变，认的还是同一个桌面")
    func numbersFollowRearrangement() {
        // 右边外接屏上把 S7 拖到最前，内建屏删掉 S2、左边外接屏新加 S12
        let changed = [
            DisplayDesktops(displayUUID: "D-BUILTIN", desktopUUIDs: ["S1", "S3"], currentUUID: "S1"),
            DisplayDesktops(displayUUID: "D-EXT1", desktopUUIDs: ["S4", "S5", "S12"], currentUUID: "S4"),
            DisplayDesktops(displayUUID: "D-EXT2", desktopUUIDs: ["S7", "S6", "S8", "S9", "S10", "S11"], currentUUID: "S6"),
        ]
        #expect(DesktopPlanner.position(of: "S7", in: changed) == DesktopPosition(displayUUID: "D-EXT2", index: 1, number: 6))
        #expect(DesktopPlanner.position(of: "S12", in: changed) == DesktopPosition(displayUUID: "D-EXT1", index: 3, number: 5))
        #expect(DesktopPlanner.position(of: "S2", in: changed) == nil)
    }

    @Test("列出一块屏上的桌面，给设置里的菜单用")
    func desktopsOnDisplay() {
        let list = DesktopPlanner.desktops(on: Self.extLeft, layout: Self.layout)
        #expect(list.map(\.uuid) == ["S4", "S5"])
        #expect(list.map(\.number) == [4, 5])
        #expect(DesktopPlanner.desktops(on: Screens.ultrawide, layout: Self.layout).isEmpty)
    }

    @Test("「显示器共用空间」时只有一组桌面，屏认不出就用那一组")
    func sharedSpaces() {
        let shared = [DisplayDesktops(displayUUID: "Main", desktopUUIDs: ["A", "B"], currentUUID: "A")]
        #expect(DesktopPlanner.desktops(on: Self.extLeft, layout: shared).map(\.uuid) == ["A", "B"])
    }

    // MARK: - 目标桌面

    @Test("没选桌面：不管桌面")
    func unspecified() {
        #expect(DesktopPlanner.target(for: rule(Self.extRight, desktop: nil), on: Self.extRight, layout: Self.layout) == .unspecified)
    }

    @Test("选的桌面在目标屏上：给出它这块屏上第几个、全局编号")
    func desktopOnTargetDisplay() {
        #expect(DesktopPlanner.target(for: rule(Self.extRight, desktop: "S7"), on: Self.extRight, layout: Self.layout)
                == .desktop(DesktopPosition(displayUUID: "D-EXT2", index: 2, number: 7)))
    }

    @Test("选的桌面被删了，或者不在目标屏上（屏没接、改放主屏）：标成找不到，只摆屏和位置")
    func missingDesktop() {
        #expect(DesktopPlanner.target(for: rule(Self.extRight, desktop: "GONE"), on: Self.extRight, layout: Self.layout) == .missing)
        #expect(DesktopPlanner.target(for: rule(Self.extRight, desktop: "S7"), on: Self.builtIn, layout: Self.layout) == .missing)
    }

    @Test("读不到桌面信息时，选了桌面的也只摆屏和位置")
    func noLayout() {
        #expect(DesktopPlanner.target(for: rule(Self.extRight, desktop: "S7"), on: Self.extRight, layout: []) == .missing)
    }

    // MARK: - 要切几格

    @Test("同一块屏上从一个桌面到另一个：往右为正、往左为负")
    func steps() {
        #expect(DesktopPlanner.offset(from: "S6", to: "S8", layout: Self.layout) == 2)
        #expect(DesktopPlanner.offset(from: "S9", to: "S6", layout: Self.layout) == -3)
        #expect(DesktopPlanner.offset(from: "S6", to: "S6", layout: Self.layout) == 0)
        #expect(DesktopPlanner.offset(from: "S1", to: "S6", layout: Self.layout) == nil)
        #expect(DesktopPlanner.offset(from: "GONE", to: "S6", layout: Self.layout) == nil)
    }

    // MARK: - 存取和兼容

    @Test("没有 desktopUUID 的旧组合照样读得出来")
    func decodesWithoutDesktop() throws {
        let json = """
        {"id":"\(UUID().uuidString)","bundleID":"a","appName":"A","displayName":"外接屏 2","displayUUID":"D-EXT2",\
        "placement":{"action":{"_0":"maximize"}}}
        """
        let decoded = try JSONDecoder().decode(WorkspaceRule.self, from: Data(json.utf8))
        #expect(decoded.desktopUUID == nil)
        #expect(decoded.displayUUID == "D-EXT2")
    }

    @Test("带桌面的规则存进去再读出来一致")
    func roundTrip() throws {
        let rules = [rule(Self.extRight, desktop: "S7")]
        #expect(try JSONDecoder().decode([WorkspaceRule].self, from: JSONEncoder().encode(rules)) == rules)
    }

    // MARK: - 保存当前排布、记下现在的位置

    @Test("保存当前排布时记下每扇窗口所在的桌面（只记在它那块屏上的）")
    func captureRecordsDesktop() {
        let engine = WindowEngine()
        let windows = [
            WindowSnapshot(bundleID: "slack", appName: "Slack", frame: CGRect(x: 1470, y: -323, width: 1280, height: 1410), desktopUUID: "S5"),
            WindowSnapshot(bundleID: "chrome", appName: "Chrome", frame: CGRect(x: 0, y: 36, width: 735, height: 920), desktopUUID: nil),
            WindowSnapshot(bundleID: "odd", appName: "Odd", frame: CGRect(x: 0, y: 36, width: 735, height: 920), desktopUUID: "S7"),
        ]
        let rules = engine.capture(windows, displays: Self.displays, customLayouts: [], desktops: Self.layout)
        #expect(rules.map(\.desktopUUID) == ["S5", nil, nil])
        #expect(rules[0].displayUUID == "D-EXT1")
    }

    @Test("记下现在的位置：桌面也跟着更新；没开的 App 保持原样")
    func recaptureDesktop() {
        let engine = WindowEngine()
        let slack = rule(Self.builtIn, desktop: "S1", .action(.maximize), bundleID: "slack")
        let notes = rule(Self.extRight, desktop: "S9", .action(.leftThird), bundleID: "notes")
        let updated = engine.recapture([slack, notes],
                                       windows: ["slack": CGRect(x: 4030, y: -323, width: 1280, height: 1410)],
                                       desktops: ["slack": "S8"], displays: Self.displays, customLayouts: [], layout: Self.layout)
        #expect(updated[0].displayUUID == "D-EXT2")
        #expect(updated[0].desktopUUID == "S8")
        #expect(updated[0].placement == .action(.leftHalf))
        #expect(updated[1] == notes)
    }

    // MARK: - 预览

    @Test("预览里带上桌面编号；记的桌面没了标出来")
    func previewDesktop() {
        let engine = WindowEngine()
        let rules = [
            rule(Self.extRight, desktop: "S7", bundleID: "slack"),
            rule(Self.extLeft, desktop: "GONE", bundleID: "chrome"),
            rule(Self.builtIn, desktop: nil, bundleID: "notes"),
        ]
        let items = engine.previewFrames(for: rules, displays: Self.displays, customLayouts: [], desktops: Self.layout)
        #expect(items.map(\.desktopNumber) == [7, nil, nil])
        #expect(items.map(\.isDesktopMissing) == [false, true, false])
    }
}
