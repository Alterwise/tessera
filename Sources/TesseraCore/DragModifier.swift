/// 拖拽贴靠要不要按住某个修饰键才生效。⇧ 留给细分模式，不在这里。
public enum DragModifier: String, Codable, CaseIterable, Sendable {
    case none, option, control, command
}
