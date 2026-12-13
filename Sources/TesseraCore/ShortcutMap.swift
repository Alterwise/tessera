import Foundation

/// 给某个动作设快捷键的结果。
public enum ShortcutAssignment: Equatable, Sendable {
    case assigned
    /// 这个组合键已经被另一个动作占了，没有设上。
    case conflict(LayoutAction)
}

/// 29 个动作各自的快捷键。没有键的动作只能从菜单栏或拖拽触发。
public struct ShortcutMap: Codable, Equatable, Sendable {
    public private(set) var bindings: [LayoutAction: KeyCombo]

    /// 存成以动作名为键的 JSON 对象；认不出的动作名（比如以后的版本加的）跳过。
    public init(from decoder: Decoder) throws {
        let raw = try [String: KeyCombo](from: decoder)
        var bindings: [LayoutAction: KeyCombo] = [:]
        for (name, combo) in raw {
            if let action = LayoutAction(rawValue: name) { bindings[action] = combo }
        }
        self.bindings = bindings
    }

    public func encode(to encoder: Encoder) throws {
        let raw = Dictionary(uniqueKeysWithValues: bindings.map { ($0.key.rawValue, $0.value) })
        try raw.encode(to: encoder)
    }

    public init(bindings: [LayoutAction: KeyCombo]) {
        self.bindings = bindings
    }

    /// 出厂默认的快捷键。
    public static var defaults: ShortcutMap {
        typealias K = VirtualKey
        let ctrlOpt: KeyModifiers = [.control, .option]
        let ctrlOptShift: KeyModifiers = [.control, .option, .shift]
        let ctrlOptCmd: KeyModifiers = [.control, .option, .command]
        func key(_ code: UInt16, _ modifiers: KeyModifiers) -> KeyCombo { KeyCombo(keyCode: code, modifiers: modifiers) }
        return ShortcutMap(bindings: [
            .leftHalf: key(K.leftArrow, ctrlOpt), .rightHalf: key(K.rightArrow, ctrlOpt),
            .topHalf: key(K.upArrow, ctrlOpt), .bottomHalf: key(K.downArrow, ctrlOpt),
            .topLeftQuarter: key(K.u, ctrlOpt), .topRightQuarter: key(K.i, ctrlOpt),
            .bottomLeftQuarter: key(K.j, ctrlOpt), .bottomRightQuarter: key(K.k, ctrlOpt),
            .leftThird: key(K.d, ctrlOpt), .centerThird: key(K.f, ctrlOpt), .rightThird: key(K.g, ctrlOpt),
            .leftTwoThirds: key(K.e, ctrlOpt), .centerTwoThirds: key(K.r, ctrlOpt), .rightTwoThirds: key(K.t, ctrlOpt),
            .firstFourth: key(K.one, ctrlOpt), .secondFourth: key(K.two, ctrlOpt),
            .thirdFourth: key(K.three, ctrlOpt), .fourthFourth: key(K.four, ctrlOpt),
            .topLeftSixth: key(K.u, ctrlOptShift), .topCenterSixth: key(K.i, ctrlOptShift),
            .topRightSixth: key(K.o, ctrlOptShift), .bottomLeftSixth: key(K.j, ctrlOptShift),
            .bottomCenterSixth: key(K.k, ctrlOptShift), .bottomRightSixth: key(K.l, ctrlOptShift),
            .maximize: key(K.returnKey, ctrlOpt), .center: key(K.c, ctrlOpt), .restore: key(K.delete, ctrlOpt),
            .nextDisplay: key(K.rightArrow, ctrlOptCmd), .previousDisplay: key(K.leftArrow, ctrlOptCmd),
        ])
    }

    public subscript(action: LayoutAction) -> KeyCombo? { bindings[action] }

    public mutating func assign(_ combo: KeyCombo, to action: LayoutAction) -> ShortcutAssignment {
        if let owner = bindings.first(where: { $0.value == combo && $0.key != action })?.key {
            return .conflict(owner)
        }
        bindings[action] = combo
        return .assigned
    }

    public mutating func clear(_ action: LayoutAction) {
        bindings[action] = nil
    }

    public mutating func resetToDefaults() {
        self = .defaults
    }
}

/// 存设置的地方。App 里用 UserDefaults，测试里用内存替身。
public protocol KeyValueStore: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: KeyValueStore {}

/// 快捷键的保存和读取。
public enum ShortcutStorage {
    public static let key = "shortcuts.v1"

    public static func load(from store: KeyValueStore) -> ShortcutMap {
        guard let data = store.data(forKey: key),
              let map = try? JSONDecoder().decode(ShortcutMap.self, from: data) else { return .defaults }
        return map
    }

    public static func save(_ map: ShortcutMap, to store: KeyValueStore) {
        guard let data = try? JSONEncoder().encode(map) else { return }
        store.set(data, forKey: key)
    }
}

/// 把组合键写成「⌃⌥⇧U」这样的文字。
public enum KeyComboFormatter {
    public static func string(for combo: KeyCombo) -> String {
        var text = ""
        if combo.modifiers.contains(.control) { text += "⌃" }
        if combo.modifiers.contains(.option) { text += "⌥" }
        if combo.modifiers.contains(.shift) { text += "⇧" }
        if combo.modifiers.contains(.command) { text += "⌘" }
        return text + keyName(combo.keyCode)
    }

    private static func keyName(_ code: UInt16) -> String {
        typealias K = VirtualKey
        let names: [UInt16: String] = [
            K.a: "A", K.b: "B", K.c: "C", K.d: "D", K.e: "E", K.f: "F", K.g: "G", K.h: "H", K.i: "I",
            K.j: "J", K.k: "K", K.l: "L", K.m: "M", K.n: "N", K.o: "O", K.p: "P", K.q: "Q", K.r: "R",
            K.s: "S", K.t: "T", K.u: "U", K.v: "V", K.w: "W", K.x: "X", K.y: "Y", K.z: "Z",
            K.zero: "0", K.one: "1", K.two: "2", K.three: "3", K.four: "4",
            K.five: "5", K.six: "6", K.seven: "7", K.eight: "8", K.nine: "9",
            K.equal: "=", K.minus: "-", K.leftBracket: "[", K.rightBracket: "]", K.quote: "'",
            K.semicolon: ";", K.backslash: "\\", K.comma: ",", K.slash: "/", K.period: ".", K.grave: "`",
            K.leftArrow: "←", K.rightArrow: "→", K.upArrow: "↑", K.downArrow: "↓",
            K.returnKey: "↩", K.delete: "⌫", K.forwardDelete: "⌦", K.escape: "⎋", K.tab: "⇥", K.space: "Space",
            K.home: "↖", K.end: "↘", K.pageUp: "⇞", K.pageDown: "⇟",
            K.f1: "F1", K.f2: "F2", K.f3: "F3", K.f4: "F4", K.f5: "F5", K.f6: "F6",
            K.f7: "F7", K.f8: "F8", K.f9: "F9", K.f10: "F10", K.f11: "F11", K.f12: "F12",
        ]
        return names[code] ?? "#\(code)"
    }
}
