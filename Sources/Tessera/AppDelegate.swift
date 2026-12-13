import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let permission = AccessibilityPermission()
    private var statusItem: StatusItemController?
    private lazy var onboarding = OnboardingWindowController(permission: permission)

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusItem = StatusItemController(permission: permission)
        statusItem.onShowOnboarding = { [weak self] in self?.onboarding.show() }
        self.statusItem = statusItem

        permission.startMonitoring()
        if !permission.isTrusted {
            onboarding.show()
        }
    }
}
