import AppKit
import Carbon.HIToolbox
import SwiftUI
import TesseraCore

/// 录快捷键的格子：点一下进入录制，按下组合键就录进去。
/// Esc 取消；不带修饰键的删除键清空；组合键里至少要有 ⌃、⌥、⌘ 之一。
struct ShortcutRecorder: View {
    let combo: KeyCombo?
    let onRecordingChanged: (Bool) -> Void
    let onRecord: (KeyCombo) -> Void
    let onClear: () -> Void

    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 4) {
            Button(action: toggle) {
                Text(label)
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(isRecording ? Color.accentColor : (combo == nil ? .secondary : .primary))
                    .frame(minWidth: 110)
            }
            .buttonStyle(.bordered)

            Button(action: onClear) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .opacity(combo == nil ? 0 : 1)
            .disabled(combo == nil)
            .help(L10n.text("settings.shortcuts.clear"))
        }
        .onDisappear(perform: stopRecording)
    }

    private var label: String {
        if isRecording { return L10n.text("settings.shortcuts.recording") }
        guard let combo else { return L10n.text("settings.shortcuts.none") }
        return KeyComboFormatter.string(for: combo)
    }

    private func toggle() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        // 同一时间只让一个格子录：开始录这个时，先停掉正在录的那个。
        RecorderSlot.stopCurrent?()
        RecorderSlot.stopCurrent = stopRecording
        isRecording = true
        onRecordingChanged(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            RecorderSlot.stopCurrent = nil
        }
        monitor = nil
        if isRecording {
            isRecording = false
            onRecordingChanged(false)
        }
    }

    private func handle(_ event: NSEvent) {
        let modifiers = KeyEquivalents.modifiers(from: event.modifierFlags)
        let keyCode = Int(event.keyCode)
        if modifiers.isEmpty && keyCode == kVK_Escape {
            stopRecording()
            return
        }
        if modifiers.isEmpty && (keyCode == kVK_Delete || keyCode == kVK_ForwardDelete) {
            onClear()
            stopRecording()
            return
        }
        guard !modifiers.isDisjoint(with: [.control, .option, .command]) else {
            NSSound.beep()
            return
        }
        onRecord(KeyCombo(keyCode: event.keyCode, modifiers: modifiers))
        stopRecording()
    }
}

/// 记住正在录的那个格子怎么停。
@MainActor
private enum RecorderSlot {
    static var stopCurrent: (() -> Void)?
}
