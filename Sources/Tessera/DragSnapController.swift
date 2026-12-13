import AppKit
import TesseraCore

/// 拖拽贴靠：全局监听鼠标，确认是在挪窗口后，按鼠标位置显示预览，松手时把窗口贴过去。
@MainActor
final class DragSnapController {
    private let engine: WindowEngine
    private let settings: AppSettings
    private let overlay = SnapOverlay()
    private var monitors: [Any] = []

    /// 一次拖动的状态。
    private enum Phase {
        case idle
        /// 鼠标按下了，还不知道是在挪窗口、改大小，还是在窗口里选文字。
        case pending(window: AXWindow, startFrame: CGRect, lastCheck: Date)
        /// 确认在挪窗口。
        case moving(window: AXWindow, target: DragTarget?)
        /// 不是挪窗口（改大小、选文字……），这次拖动不管了。
        case ignored
    }
    private var phase: Phase = .idle

    init(engine: WindowEngine, settings: AppSettings) {
        self.engine = engine
        self.settings = settings
    }

    var isRunning: Bool { !monitors.isEmpty }

    func start() {
        guard monitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .flagsChanged]
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
        }) {
            monitors.append(monitor)
        }
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
        overlay.hide()
        phase = .idle
    }

    private func handle(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: mouseDown()
        case .leftMouseDragged: mouseDragged(event)
        case .leftMouseUp: mouseUp()
        case .flagsChanged: flagsChanged(event)
        default: break
        }
    }

    private func mouseDown() {
        overlay.hide()
        guard settings.dragSnappingEnabled,
              let window = FocusedWindow.at(ScreenCoordinates.cursorAX()),
              !window.isFullScreen,
              !settings.isExcluded(window.bundleIdentifier) else {
            phase = .idle
            return
        }
        phase = .pending(window: window, startFrame: window.frame, lastCheck: .distantPast)
    }

    private func mouseDragged(_ event: NSEvent) {
        switch phase {
        case .idle, .ignored:
            return
        case let .pending(window, startFrame, lastCheck):
            // 读窗口位置有开销，没确认之前每 30 毫秒最多读一次。
            guard Date().timeIntervalSince(lastCheck) > 0.03 else { return }
            let now = window.frame
            if now.size != startFrame.size {
                phase = .ignored
            } else if now.origin != startFrame.origin {
                beginMoving(window)
                updateTarget(flags: event.modifierFlags)
            } else {
                phase = .pending(window: window, startFrame: startFrame, lastCheck: Date())
            }
        case .moving:
            updateTarget(flags: event.modifierFlags)
        }
    }

    private func flagsChanged(_ event: NSEvent) {
        guard case .moving = phase else { return }
        updateTarget(flags: event.modifierFlags)
    }

    private func mouseUp() {
        defer {
            overlay.hide()
            phase = .idle
        }
        guard case let .moving(window, target) = phase, let target else { return }
        engine.perform(target.action, on: window, displays: Displays.current(), targetDisplay: target.display)
    }

    private func beginMoving(_ window: AXWindow) {
        if settings.restoreSizeOnDragOut,
           let restored = engine.unsnapFrame(for: window, cursor: ScreenCoordinates.cursorAX()) {
            window.setFrame(restored)
        }
        phase = .moving(window: window, target: nil)
    }

    private func updateTarget(flags: NSEvent.ModifierFlags) {
        guard case let .moving(window, _) = phase else { return }
        let fineMode = flags.contains(.shift)
        guard requiredModifierHeld(flags) else {
            phase = .moving(window: window, target: nil)
            overlay.hide()
            return
        }
        let displays = Displays.current()
        let resolver = DragZoneResolver(edgeThickness: CGFloat(settings.dragEdgeThickness), cornerSize: 40)
        let target = resolver.target(at: ScreenCoordinates.cursorAX(), displays: displays, fineMode: fineMode)
        phase = .moving(window: window, target: target)

        guard let target, let frame = engine.previewFrame(for: target.action, on: target.display, displays: displays) else {
            overlay.hide()
            return
        }
        var cells: [CGRect] = []
        if fineMode {
            let family: [LayoutAction] = DragFamilies.fourths.contains(target.action) ? DragFamilies.fourths : DragFamilies.sixths
            cells = family.compactMap { engine.previewFrame(for: $0, on: target.display, displays: displays) }
                .map(ScreenCoordinates.cocoaRect(fromAX:))
        }
        overlay.show(frame: ScreenCoordinates.cocoaRect(fromAX: frame),
                     cells: cells,
                     gridBounds: fineMode ? target.display.visibleFrame : nil,
                     color: settings.previewColorHex.flatMap(NSColor.init(hex:)) ?? .controlAccentColor,
                     opacity: CGFloat(settings.previewOpacity))
    }

    /// 设置里要求按住某个键才贴靠时，检查它有没有按着。
    private func requiredModifierHeld(_ flags: NSEvent.ModifierFlags) -> Bool {
        switch settings.dragModifier {
        case .none: return true
        case .option: return flags.contains(.option)
        case .control: return flags.contains(.control)
        case .command: return flags.contains(.command)
        }
    }
}

/// 细分模式下格子线画哪一组。
private enum DragFamilies {
    static let sixths: [LayoutAction] = [.topLeftSixth, .topCenterSixth, .topRightSixth,
                                         .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth]
    static let fourths: [LayoutAction] = [.firstFourth, .secondFourth, .thirdFourth, .fourthFourth]
}
