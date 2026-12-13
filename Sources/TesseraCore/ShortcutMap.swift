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

    public init(bindings: [LayoutAction: KeyCombo]) {
        self.bindings = bindings
    }

    /// 出厂默认的快捷键。
    public static var defaults: ShortcutMap {
        let ctrlOpt: KeyModifiers = [.control, .option]
        return ShortcutMap(bindings: [
            .leftHalf: KeyCombo(keyCode: VirtualKey.leftArrow, modifiers: ctrlOpt),
            .rightHalf: KeyCombo(keyCode: VirtualKey.rightArrow, modifiers: ctrlOpt),
        ])
    }

    public subscript(action: LayoutAction) -> KeyCombo? { bindings[action] }

    public mutating func assign(_ combo: KeyCombo, to action: LayoutAction) -> ShortcutAssignment {
        // TODO(tdd): 待实现
        .assigned
    }

    public mutating func clear(_ action: LayoutAction) {
        // TODO(tdd): 待实现
    }

    public mutating func resetToDefaults() {
        // TODO(tdd): 待实现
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
        // TODO(tdd): 待实现
        .defaults
    }

    public static func save(_ map: ShortcutMap, to store: KeyValueStore) {
        // TODO(tdd): 待实现
    }
}

/// 把组合键写成「⌃⌥⇧U」这样的文字。
public enum KeyComboFormatter {
    public static func string(for combo: KeyCombo) -> String {
        // TODO(tdd): 待实现
        ""
    }
}
