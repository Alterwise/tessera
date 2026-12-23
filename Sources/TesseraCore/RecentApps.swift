import Foundation

/// 布局是从哪里触发的。
public enum ArrangeTrigger: Sendable {
    /// 快捷键、菜单栏菜单、tessera:// 链接：摆最前面那个 App 的窗口。
    case frontmost
    /// Dock 图标的右键菜单：Tessera 自己可能正好在最前面，这时摆用户刚才在用的那个 App 的窗口。
    case dockMenu
}

/// 记住用户最近用过哪些 App（Tessera 自己不算），决定布局摆谁的窗口、关掉 Tessera 的窗口后回到谁。
/// App 用进程号表示。
public struct RecentApps: Sendable {
    private let own: Int32
    /// 最近用的排最前。
    private var recent: [Int32] = []

    public init(own: Int32) {
        self.own = own
    }

    /// 某个 App 到了最前面。
    public mutating func activated(_ app: Int32) {
        guard app != own else { return }
        recent.removeAll { $0 == app }
        recent.insert(app, at: 0)
    }

    /// 某个 App 退出了。
    public mutating func terminated(_ app: Int32) {
        recent.removeAll { $0 == app }
    }

    /// 该摆哪个 App 的窗口；nil 表示什么都不做。
    public func target(for trigger: ArrangeTrigger, frontmost: Int32?) -> Int32? {
        if let frontmost, frontmost != own { return frontmost }
        return trigger == .dockMenu ? recent.first : nil
    }

    /// 关掉 Tessera 的一个窗口后该回到哪个 App；nil 表示留在原地。
    /// 还有别的 Tessera 窗口开着，或者用户已经切到别的 App 了，就不动。
    /// isAvailable：这个 App 现在还能不能切过去（已经退出、被隐藏的不行）。
    public func appToReturnTo(isActive: Bool, hasOpenWindow: Bool, isAvailable: (Int32) -> Bool) -> Int32? {
        guard isActive, !hasOpenWindow else { return nil }
        return recent.first(where: isAvailable)
    }
}
