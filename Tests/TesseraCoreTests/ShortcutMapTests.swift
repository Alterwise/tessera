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

@Suite("快捷键设置")
struct ShortcutMapTests {
    @Test("默认：⌃⌥← 左半屏，⌃⌥→ 右半屏")
    func defaultHalves() {
        let map = ShortcutMap.defaults
        #expect(map[.leftHalf] == KeyCombo(keyCode: Key.leftArrow, modifiers: ctrlOpt))
        #expect(map[.rightHalf] == KeyCombo(keyCode: Key.rightArrow, modifiers: ctrlOpt))
    }
}
