import Foundation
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

    @Test("设键：设上新的组合键")
    func assignNewCombo() {
        var map = ShortcutMap.defaults
        let combo = KeyCombo(keyCode: Key.l, modifiers: [.control, .command])
        #expect(map.assign(combo, to: .leftHalf) == .assigned)
        #expect(map[.leftHalf] == combo)
    }

    @Test("设键：组合键已被别的动作占了，不设，并指出被谁占")
    func assignConflict() {
        var map = ShortcutMap.defaults
        let taken = KeyCombo(keyCode: Key.rightArrow, modifiers: ctrlOpt)
        #expect(map.assign(taken, to: .leftHalf) == .conflict(.rightHalf))
        #expect(map == ShortcutMap.defaults)
    }

    @Test("设键：给动作设它自己现在的键，不算撞键")
    func assignSameComboToSameAction() {
        var map = ShortcutMap.defaults
        let own = KeyCombo(keyCode: Key.leftArrow, modifiers: ctrlOpt)
        #expect(map.assign(own, to: .leftHalf) == .assigned)
        #expect(map == ShortcutMap.defaults)
    }

    @Test("清空：这个动作没有键了，别的不变")
    func clearRemovesOnlyThatAction() {
        var map = ShortcutMap.defaults
        map.clear(.center)
        #expect(map[.center] == nil)
        #expect(map[.leftHalf] == ShortcutMap.defaults[.leftHalf])
    }

    @Test("清空后，原来的键可以给别的动作用")
    func clearedComboCanBeReused() {
        var map = ShortcutMap.defaults
        let centerKey = KeyCombo(keyCode: Key.c, modifiers: ctrlOpt)
        map.clear(.center)
        #expect(map.assign(centerKey, to: .maximize) == .assigned)
    }

    @Test("恢复默认")
    func resetToDefaults() {
        var map = ShortcutMap.defaults
        map.clear(.leftHalf)
        _ = map.assign(KeyCombo(keyCode: Key.l, modifiers: [.command]), to: .center)
        map.resetToDefaults()
        #expect(map == ShortcutMap.defaults)
    }

    @Test("保存后再读出来一致，清空过的动作读出来仍然没有键")
    func storageRoundTrip() {
        let store = MemoryStore()
        var map = ShortcutMap.defaults
        map.clear(.restore)
        _ = map.assign(KeyCombo(keyCode: Key.l, modifiers: [.control, .command]), to: .leftHalf)
        ShortcutStorage.save(map, to: store)
        let loaded = ShortcutStorage.load(from: store)
        #expect(loaded == map)
        #expect(loaded[.restore] == nil)
    }

    @Test("什么都没存过、或者存的东西坏了：读出默认值")
    func storageFallsBackToDefaults() {
        let empty = MemoryStore()
        #expect(ShortcutStorage.load(from: empty) == ShortcutMap.defaults)
        let broken = MemoryStore()
        broken.set(Data("not json".utf8), forKey: ShortcutStorage.key)
        #expect(ShortcutStorage.load(from: broken) == ShortcutMap.defaults)
    }

    @Test("显示文字：修饰键按 ⌃⌥⇧⌘ 的顺序，字母大写", arguments: [
        (KeyCombo(keyCode: Key.u, modifiers: [.control, .option, .shift]), "⌃⌥⇧U"),
        (KeyCombo(keyCode: Key.leftArrow, modifiers: [.control, .option]), "⌃⌥←"),
        (KeyCombo(keyCode: Key.rightArrow, modifiers: [.command, .option, .control]), "⌃⌥⌘→"),
        (KeyCombo(keyCode: Key.returnKey, modifiers: [.control, .option]), "⌃⌥↩"),
        (KeyCombo(keyCode: Key.delete, modifiers: [.control, .option]), "⌃⌥⌫"),
        (KeyCombo(keyCode: Key.one, modifiers: [.control, .option]), "⌃⌥1"),
        (KeyCombo(keyCode: 0x60, modifiers: [.command, .shift]), "⇧⌘F5"),
    ])
    func formatting(_ combo: KeyCombo, _ text: String) {
        #expect(KeyComboFormatter.string(for: combo) == text)
    }
}

/// 内存里的设置存储替身。
final class MemoryStore: KeyValueStore {
    private var values: [String: Any] = [:]
    func data(forKey key: String) -> Data? { values[key] as? Data }
    func set(_ value: Any?, forKey key: String) { values[key] = value }
}
