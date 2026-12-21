import AppKit
import ApplicationServices
import TesseraCore

/// 用辅助功能接口读写别的 App 的一扇窗口。
final class AXWindow: WindowHandle {
    let element: AXUIElement
    let pid: pid_t

    init(element: AXUIElement, pid: pid_t) {
        self.element = element
        self.pid = pid
    }

    var identity: AnyHashable { AXElementKey(element) }

    var frame: CGRect {
        guard let position = pointValue(kAXPositionAttribute), let size = sizeValue(kAXSizeAttribute) else {
            return .zero
        }
        return CGRect(origin: position, size: size)
    }

    var isFullScreen: Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "AXFullScreen" as CFString, &value) == .success else { return false }
        return (value as? Bool) ?? false
    }

    var bundleIdentifier: String? {
        NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
    }

    func setFrame(_ frame: CGRect) {
        // Chromium / Electron 系 App 开着「增强辅助功能」时会给窗口变化加动画，导致只挪了一半。设置期间先关掉。
        let app = AXUIElementCreateApplication(pid)
        let enhanced = "AXEnhancedUserInterface" as CFString
        var current: CFTypeRef?
        let wasEnhanced = AXUIElementCopyAttributeValue(app, enhanced, &current) == .success && (current as? Bool) == true
        if wasEnhanced {
            AXUIElementSetAttributeValue(app, enhanced, kCFBooleanFalse)
        }
        defer {
            if wasEnhanced { AXUIElementSetAttributeValue(app, enhanced, kCFBooleanTrue) }
        }

        // 先设大小再设位置再设一次大小：从大屏挪到小屏时，第一次设大小可能被当前所在屏限制住。
        setSize(frame.size)
        setPosition(frame.origin)
        setSize(frame.size)
    }

    // MARK: - 读写属性

    private func pointValue(_ attribute: String) -> CGPoint? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let axValue = value, CFGetTypeID(axValue) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(axValue as! AXValue, .cgPoint, &point) ? point : nil
    }

    private func sizeValue(_ attribute: String) -> CGSize? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let axValue = value, CFGetTypeID(axValue) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(axValue as! AXValue, .cgSize, &size) ? size : nil
    }

    private func setPosition(_ point: CGPoint) {
        var point = point
        if let value = AXValueCreate(.cgPoint, &point) {
            AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
        }
    }

    private func setSize(_ size: CGSize) {
        var size = size
        if let value = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
        }
    }
}

/// 让 AXUIElement 能当字典的键：两个元素指向同一扇窗口时 CFEqual 为真。
struct AXElementKey: Hashable {
    let element: AXUIElement
    init(_ element: AXUIElement) { self.element = element }
    static func == (lhs: AXElementKey, rhs: AXElementKey) -> Bool { CFEqual(lhs.element, rhs.element) }
    func hash(into hasher: inout Hasher) { hasher.combine(CFHash(element)) }
}

/// 找到当前最前面的那扇窗口。
enum FocusedWindow {
    static func current() -> AXWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let pid = app.processIdentifier
        guard pid != ProcessInfo.processInfo.processIdentifier else { return nil }
        let appElement = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let window = value, CFGetTypeID(window) == AXUIElementGetTypeID() else { return nil }
        return AXWindow(element: window as! AXUIElement, pid: pid)
    }

    /// 鼠标位置（辅助功能坐标）下面的那扇窗口。拖拽时用。
    static func at(_ point: CGPoint) -> AXWindow? {
        let systemWide = AXUIElementCreateSystemWide()
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &hit) == .success,
              var element = hit else { return nil }
        // 从点中的元素往上找，直到找到窗口。
        for _ in 0..<20 {
            var role: CFTypeRef?
            AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
            if (role as? String) == kAXWindowRole as String {
                var pid: pid_t = 0
                AXUIElementGetPid(element, &pid)
                guard pid != ProcessInfo.processInfo.processIdentifier else { return nil }
                return AXWindow(element: element, pid: pid)
            }
            var parent: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, kAXParentAttribute as CFString, &parent) == .success,
                  let next = parent, CFGetTypeID(next) == AXUIElementGetTypeID() else { return nil }
            element = next as! AXUIElement
        }
        return nil
    }
}

/// 当前所有显示器，主屏（有菜单栏的那块）排第一。
enum Displays {
    /// 生成 README 截图时用的示例屏幕（只有 ReadmeImages 会设），平时为 nil，读真实的显示器。
    /// 免得截图里出现作者自己的显示器名字和摆放。
    static var sample: [Display]?

    static func current() -> [Display] {
        if let sample { return sample }
        return NSScreen.screens.map {
            Display(frame: $0.frame, visibleFrame: $0.visibleFrame, name: $0.localizedName, uuid: uuid(of: $0))
        }
    }

    /// 显示器的 UUID：由厂商、型号、序列号算出来，同一块屏重新插拔、重启后不变。拿不到时为空字符串。
    private static func uuid(of screen: NSScreen) -> String {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(CGDirectDisplayID(number.uint32Value))?.takeRetainedValue(),
              let string = CFUUIDCreateString(nil, uuid) else { return "" }
        return string as String
    }
}

/// 某个 App 最前面的那扇窗口（App 组合用）。
enum AppWindows {
    static func front(of pid: pid_t) -> AXWindow? {
        let app = AXUIElementCreateApplication(pid)
        for attribute in [kAXMainWindowAttribute, kAXFocusedWindowAttribute] {
            var value: CFTypeRef?
            if AXUIElementCopyAttributeValue(app, attribute as CFString, &value) == .success,
               let element = value, CFGetTypeID(element) == AXUIElementGetTypeID() {
                let window = AXWindow(element: element as! AXUIElement, pid: pid)
                if window.isUsable { return window }
            }
        }
        var list: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &list) == .success,
              let windows = list as? [AXUIElement] else { return nil }
        return windows.lazy.map { AXWindow(element: $0, pid: pid) }.first { $0.isUsable }
    }
}

extension AXWindow {
    /// 普通窗口：不是最小化、不是全屏、有大小。
    var isUsable: Bool {
        var minimized: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXMinimizedAttribute as CFString, &minimized)
        if (minimized as? Bool) == true || isFullScreen { return false }
        let frame = self.frame
        return frame.width > 0 && frame.height > 0
    }
}
