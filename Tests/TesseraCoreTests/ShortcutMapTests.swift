import Testing
import TesseraCore

/// 虚拟键码，和 Carbon 的 kVK_ 常量一致。
enum Key {
    static let leftArrow: UInt16 = 0x7B
    static let rightArrow: UInt16 = 0x7C
    static let downArrow: UInt16 = 0x7D
    static let upArrow: UInt16 = 0x7E
    static let returnKey: UInt16 = 0x24
    static let delete: UInt16 = 0x33
    static let u: UInt16 = 0x20, i: UInt16 = 0x22, o: UInt16 = 0x1F
    static let j: UInt16 = 0x26, k: UInt16 = 0x28, l: UInt16 = 0x25
    static let d: UInt16 = 0x02, f: UInt16 = 0x03, g: UInt16 = 0x05
    static let e: UInt16 = 0x0E, r: UInt16 = 0x0F, t: UInt16 = 0x11
    static let c: UInt16 = 0x08
    static let one: UInt16 = 0x12, two: UInt16 = 0x13, three: UInt16 = 0x14, four: UInt16 = 0x15
}

let ctrlOpt: KeyModifiers = [.control, .option]
let ctrlOptShift: KeyModifiers = [.control, .option, .shift]
let ctrlOptCmd: KeyModifiers = [.control, .option, .command]

/// 需求文档里的默认快捷键表。
let expectedDefaults: [LayoutAction: KeyCombo] = [
    .leftHalf: KeyCombo(keyCode: Key.leftArrow, modifiers: ctrlOpt),
    .rightHalf: KeyCombo(keyCode: Key.rightArrow, modifiers: ctrlOpt),
    .topHalf: KeyCombo(keyCode: Key.upArrow, modifiers: ctrlOpt),
    .bottomHalf: KeyCombo(keyCode: Key.downArrow, modifiers: ctrlOpt),
    .topLeftQuarter: KeyCombo(keyCode: Key.u, modifiers: ctrlOpt),
    .topRightQuarter: KeyCombo(keyCode: Key.i, modifiers: ctrlOpt),
    .bottomLeftQuarter: KeyCombo(keyCode: Key.j, modifiers: ctrlOpt),
    .bottomRightQuarter: KeyCombo(keyCode: Key.k, modifiers: ctrlOpt),
    .leftThird: KeyCombo(keyCode: Key.d, modifiers: ctrlOpt),
    .centerThird: KeyCombo(keyCode: Key.f, modifiers: ctrlOpt),
    .rightThird: KeyCombo(keyCode: Key.g, modifiers: ctrlOpt),
    .leftTwoThirds: KeyCombo(keyCode: Key.e, modifiers: ctrlOpt),
    .centerTwoThirds: KeyCombo(keyCode: Key.r, modifiers: ctrlOpt),
    .rightTwoThirds: KeyCombo(keyCode: Key.t, modifiers: ctrlOpt),
    .firstFourth: KeyCombo(keyCode: Key.one, modifiers: ctrlOpt),
    .secondFourth: KeyCombo(keyCode: Key.two, modifiers: ctrlOpt),
    .thirdFourth: KeyCombo(keyCode: Key.three, modifiers: ctrlOpt),
    .fourthFourth: KeyCombo(keyCode: Key.four, modifiers: ctrlOpt),
    .topLeftSixth: KeyCombo(keyCode: Key.u, modifiers: ctrlOptShift),
    .topCenterSixth: KeyCombo(keyCode: Key.i, modifiers: ctrlOptShift),
    .topRightSixth: KeyCombo(keyCode: Key.o, modifiers: ctrlOptShift),
    .bottomLeftSixth: KeyCombo(keyCode: Key.j, modifiers: ctrlOptShift),
    .bottomCenterSixth: KeyCombo(keyCode: Key.k, modifiers: ctrlOptShift),
    .bottomRightSixth: KeyCombo(keyCode: Key.l, modifiers: ctrlOptShift),
    .maximize: KeyCombo(keyCode: Key.returnKey, modifiers: ctrlOpt),
    .center: KeyCombo(keyCode: Key.c, modifiers: ctrlOpt),
    .restore: KeyCombo(keyCode: Key.delete, modifiers: ctrlOpt),
    .nextDisplay: KeyCombo(keyCode: Key.rightArrow, modifiers: ctrlOptCmd),
    .previousDisplay: KeyCombo(keyCode: Key.leftArrow, modifiers: ctrlOptCmd),
]

@Suite("快捷键设置")
struct ShortcutMapTests {
    @Test("默认：29 个动作都有键，和需求文档的表一致")
    func defaultsMatchSpec() {
        #expect(expectedDefaults.count == 29)
        for action in LayoutAction.allCases {
            #expect(ShortcutMap.defaults[action] == expectedDefaults[action], "\(action)")
        }
    }

    @Test("默认：没有两个动作共用一个键")
    func defaultsAreUnique() {
        let combos = LayoutAction.allCases.compactMap { ShortcutMap.defaults[$0] }
        #expect(Set(combos).count == combos.count)
    }
}
