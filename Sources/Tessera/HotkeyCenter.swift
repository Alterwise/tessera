import AppKit
import Carbon.HIToolbox
import TesseraCore

/// 用 Carbon 的 RegisterEventHotKey 注册全局快捷键。这个接口不需要额外权限，按下时不会把按键传给前台 App。
@MainActor
final class HotkeyCenter {
    private var refs: [EventHotKeyRef] = []
    private var actionsByID: [UInt32: LayoutAction] = [:]
    private var handlerInstalled = false
    private var bindings: [LayoutAction: KeyCombo] = [:]
    /// 暂停快捷键的原因。有任何一个原因就暂停。
    enum SuspendReason: Hashable {
        /// 在设置里录新快捷键。
        case recording
        /// 排除的 App 在最前面，把快捷键让给它。
        case excludedAppActive
    }
    private var suspendReasons: Set<SuspendReason> = []
    var isSuspended: Bool { !suspendReasons.isEmpty }

    var onAction: ((LayoutAction) -> Void)?

    /// 注册的组合键里，有哪些被系统拒绝了（一般是被别的 App 用 Carbon 独占了）。
    private(set) var failed: [LayoutAction] = []

    func register(_ bindings: [LayoutAction: KeyCombo]) {
        self.bindings = bindings
        guard !isSuspended else { return }
        apply()
    }

    /// 因为某个原因暂停或恢复全部快捷键。
    func setSuspended(_ suspended: Bool, for reason: SuspendReason) {
        let wasSuspended = isSuspended
        if suspended { suspendReasons.insert(reason) } else { suspendReasons.remove(reason) }
        guard wasSuspended != isSuspended else { return }
        if isSuspended { unregisterAll() } else { apply() }
    }

    private func apply() {
        installHandlerIfNeeded()
        unregisterAll()
        failed = []
        for (index, action) in LayoutAction.allCases.enumerated() {
            guard let combo = bindings[action] else { continue }
            let id = UInt32(index + 1)
            var ref: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: OSType(0x5453_5241), id: id) // 'TSRA'
            let status = RegisterEventHotKey(UInt32(combo.keyCode), carbonModifiers(combo.modifiers),
                                             hotKeyID, GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                refs.append(ref)
                actionsByID[id] = action
            } else {
                failed.append(action)
            }
        }
    }

    private func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        actionsByID = [:]
    }

    private func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            let center = Unmanaged<HotkeyCenter>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated {
                if let action = center.actionsByID[hotKeyID.id] {
                    center.onAction?(action)
                }
            }
            return noErr
        }, 1, &spec, context, nil)
    }

    private func carbonModifiers(_ modifiers: KeyModifiers) -> UInt32 {
        var result: UInt32 = 0
        if modifiers.contains(.control) { result |= UInt32(controlKey) }
        if modifiers.contains(.option) { result |= UInt32(optionKey) }
        if modifiers.contains(.shift) { result |= UInt32(shiftKey) }
        if modifiers.contains(.command) { result |= UInt32(cmdKey) }
        return result
    }
}
