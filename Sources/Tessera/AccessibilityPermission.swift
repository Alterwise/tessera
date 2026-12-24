import AppKit
import ApplicationServices
import Observation

/// 辅助功能权限的状态。权限只能由用户在系统设置里打勾，App 只能查询、弹系统提示、打开设置页。
@MainActor
@Observable
final class AccessibilityPermission {
    private(set) var isTrusted: Bool

    /// forcedTrusted 只给截图和端到端测试用：固定显示「已授权」或「未授权」，不去查系统。
    @ObservationIgnored private let forced: Bool?

    init(forcedTrusted: Bool? = nil) {
        forced = forcedTrusted
        isTrusted = forcedTrusted ?? AXIsProcessTrusted()
    }

    /// 权限变化时回调（参数是新的状态）。
    @ObservationIgnored var onChange: ((Bool) -> Void)?

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var observer: NSObjectProtocol?

    func startMonitoring() {
        // 系统在辅助功能列表变化时会发这个分布式通知，但值要过一会儿才更新；再加一个轮询兜底。
        observer = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        guard forced == nil else { return }
        let now = AXIsProcessTrusted()
        guard now != isTrusted else { return }
        isTrusted = now
        onChange?(now)
    }

    /// 弹出系统的「想要控制这台电脑」提示，并把 Tessera 加进辅助功能列表（默认不勾选）。
    func requestPrompt() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    /// 打开「系统设置 → 隐私与安全性 → 辅助功能」。
    func openSystemSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
