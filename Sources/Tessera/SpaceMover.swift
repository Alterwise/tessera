import AppKit
import ApplicationServices
import TesseraCore

/// 把一扇窗口搬到同一块屏上的另一个桌面：按住它的标题栏（或标签栏的空白处），按 ⌃→ / ⌃← 切桌面，窗口被带过去，再松开。
///
/// macOS 不让别的 App 直接把窗口挪到别的桌面（公开接口没有，私有接口在 macOS 27 上被系统拒绝），
/// 这是不关 SIP 时唯一可行的办法，模拟的是用户自己按住窗口切桌面。只用 Tessera 已有的辅助功能权限，
/// ⌃← / ⌃→ 是系统默认就开着的「左移 / 右移一个空间」。2026-12-16 在 macOS 27.2.1 上小测过：标准窗口和 Chrome 都能搬。
@MainActor
enum SpaceMover {
    enum Outcome: Equatable {
        case moved
        /// 窗口顶部没找到能安全按住的地方（点到的都是按钮、标签页、输入框这类），没动。
        case noGrabPoint
        /// 按了切桌面的键，桌面没切过去。已松开鼠标。
        case didNotSwitch
        /// 桌面切过去了，窗口没跟过去。
        case didNotFollow
    }

    /// offset：往右切几格为正、往左为负。target：要去的桌面 UUID，用来核对。
    static func move(_ window: AXWindow, offset: Int, displayUUID: String, target: String) async -> Outcome {
        guard offset != 0 else { return .moved }
        guard let grab = grabPoint(for: window) else { return .noGrabPoint }
        await waitForModifiersReleased()

        let savedCursor = CGEvent(source: nil)?.location
        defer { if let savedCursor { CGWarpMouseCursorPosition(savedCursor) } }

        // 时间比 12-16 小测（按键前约 0.6 秒）短，但给系统留够认出「在拖窗口」的时间：按键前约 0.35 秒。
        mouse(.mouseMoved, at: grab)
        await pause(0.04)
        mouse(.leftMouseDown, at: grab)
        await pause(0.1)
        var end = grab
        for step in 1...6 {
            end = CGPoint(x: grab.x + CGFloat(step * 5), y: grab.y)
            mouse(.leftMouseDragged, at: end)
            await pause(0.015)
        }
        await pause(0.15)

        let keyCode: CGKeyCode = offset > 0 ? 124 : 123 // → / ←
        for _ in 0..<abs(offset) {
            let before = Spaces.current(onDisplay: displayUUID)
            pressControlArrow(keyCode)
            guard await waitForSwitch(on: displayUUID, from: before) else {
                mouse(.leftMouseUp, at: end)
                return .didNotSwitch
            }
        }
        await pause(0.12)
        mouse(.leftMouseUp, at: end)
        await pause(0.1)

        if let id = Spaces.windowID(of: window), let now = Spaces.desktop(ofWindow: id) {
            return now == target ? .moved : .didNotFollow
        }
        // 查不了窗口在哪（没有只读接口）时，看这块屏是不是到了目标桌面。
        return Spaces.current(onDisplay: displayUUID) == target ? .moved : .didNotFollow
    }

    // MARK: - 抓哪里

    /// 不会点到别的东西的角色：窗口本身、空白的标题栏 / 标签栏 / 工具栏、标题文字。
    private static let safeRoles: Set<String> = ["AXWindow", "AXToolbar", "AXTabGroup", "AXGroup", "AXStaticText",
                                                 "AXUnknown", "AXSplitGroup"]

    /// 在窗口最上面一条里挑一个点：点下去碰到的必须是这扇窗口本身（往上找父元素能找到它）、而且是空白处，
    /// 不是按钮、标签页、地址栏。先试正中间（标准窗口的标题、Chrome 标签栏的空白处），再试别的位置。
    static func grabPoint(for window: AXWindow) -> CGPoint? {
        let f = window.frame
        guard f.width > 120, f.height > 60 else { return nil }
        let xs = [f.midX, f.minX + f.width * 0.4, f.minX + f.width * 0.65, f.maxX - 140, f.minX + 300]
        let ys = [f.minY + 10, f.minY + 16, f.minY + 6]
        for y in ys {
            for x in xs where x > f.minX + 80 && x < f.maxX - 40 {
                let point = CGPoint(x: x.rounded(), y: y.rounded())
                if isSafe(point, in: window) { return point }
            }
        }
        return nil
    }

    private static func isSafe(_ point: CGPoint, in window: AXWindow) -> Bool {
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success,
              let element = hit, safeRoles.contains(role(of: element)) else { return false }
        // 往上找到所属的窗口，必须就是要搬的这扇（免得点到挡在上面的别的窗口）。
        var current: AXUIElement? = element
        for _ in 0..<12 {
            guard let node = current else { return false }
            if role(of: node) == kAXWindowRole as String { return CFEqual(node, window.element) }
            var parent: CFTypeRef?
            guard AXUIElementCopyAttributeValue(node, kAXParentAttribute as CFString, &parent) == .success,
                  let next = parent, CFGetTypeID(next) == AXUIElementGetTypeID() else { return false }
            current = (next as! AXUIElement)
        }
        return false
    }

    private static func role(of element: AXUIElement) -> String {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &value)
        return value as? String ?? ""
    }

    // MARK: - 模拟操作

    private static let source = CGEventSource(stateID: .hidSystemState)

    private static func mouse(_ type: CGEventType, at point: CGPoint) {
        CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?
            .post(tap: .cghidEventTap)
    }

    /// 先按下 Control，再按方向键，再松开，和手按一样；方向键带上 Fn、小键盘标志。
    private static func pressControlArrow(_ keyCode: CGKeyCode) {
        let control: CGKeyCode = 59
        let events: [(CGKeyCode, Bool, CGEventFlags)] = [
            (control, true, .maskControl),
            (keyCode, true, [.maskControl, .maskSecondaryFn, .maskNumericPad]),
            (keyCode, false, [.maskControl, .maskSecondaryFn, .maskNumericPad]),
            (control, false, []),
        ]
        for (code, down, flags) in events {
            let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down)
            event?.flags = flags
            event?.post(tap: .cghidEventTap)
            usleep(15_000)
        }
    }

    /// 快捷键刚按下时 ⌃⌥⌘ 可能还按着，会和模拟的按键叠在一起：等它们松开，最多 2 秒。
    private static func waitForModifiersReleased() async {
        let held: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift]
        for _ in 0..<80 {
            if CGEventSource.flagsState(.hidSystemState).intersection(held).isEmpty { return }
            await pause(0.025)
        }
    }

    /// 等这块屏切到别的桌面，最多 1.2 秒。
    private static func waitForSwitch(on displayUUID: String, from before: String?) async -> Bool {
        for _ in 0..<48 {
            await pause(0.025)
            if let now = Spaces.current(onDisplay: displayUUID), now != before { return true }
        }
        return false
    }

    private static func pause(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}
