import AppKit
import SwiftUI
import TesseraCore
import UniformTypeIdentifiers

/// 设置窗口：通用、快捷键、排除的 App、关于。
struct SettingsView: View {
    let settings: AppSettings
    let permission: AccessibilityPermission
    let workspaceRunner: WorkspaceRunner
    let onRecordingChanged: (Bool) -> Void

    var body: some View {
        TabView {
            GeneralSettings(settings: settings, permission: permission)
                .tabItem { Label(L10n.text("settings.tab.general"), systemImage: "gearshape") }
            DragSettings(settings: settings)
                .tabItem { Label(L10n.text("settings.tab.drag"), systemImage: "hand.draw") }
            ShortcutSettings(settings: settings, onRecordingChanged: onRecordingChanged)
                .tabItem { Label(L10n.text("settings.tab.shortcuts"), systemImage: "keyboard") }
            CustomLayoutsSettings(settings: settings, onRecordingChanged: onRecordingChanged)
                .tabItem { Label(L10n.text("settings.tab.custom"), systemImage: "square.grid.3x2") }
            WorkspacesSettings(settings: settings, runner: workspaceRunner, onRecordingChanged: onRecordingChanged)
                .tabItem { Label(L10n.text("settings.tab.workspaces"), systemImage: "rectangle.3.group") }
            ExcludedAppsSettings(settings: settings)
                .tabItem { Label(L10n.text("settings.tab.excluded"), systemImage: "nosign") }
            AboutSettings()
                .tabItem { Label(L10n.text("settings.tab.about"), systemImage: "info.circle") }
        }
        .frame(width: 620, height: 560)
    }
}

// MARK: - 通用

private struct GeneralSettings: View {
    @Bindable var settings: AppSettings
    let permission: AccessibilityPermission
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                HStack {
                    if permission.isTrusted {
                        Label(L10n.text("settings.general.permissionGranted"), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label(L10n.text("settings.general.permissionMissing"), systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button(L10n.text("onboarding.openSettings")) {
                            permission.requestPrompt()
                            permission.openSystemSettings()
                        }
                    }
                }
            } header: {
                Text(L10n.text("settings.general.permission"))
            }

            Section {
                Toggle(L10n.text("settings.general.edgeSwitch"), isOn: $settings.edgeSwitchEnabled)
                Text(L10n.text("settings.general.edgeSwitchHint"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(L10n.text("settings.general.shortcutsSection"))
            }

            Section {
                LabeledContent(L10n.text("settings.general.gap")) {
                    HStack {
                        Slider(value: $settings.gap, in: 0...40, step: 1)
                        Text(L10n.format("settings.points", Int(settings.gap)))
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                }
            } header: {
                Text(L10n.text("settings.general.layoutSection"))
            }

            Section {
                Toggle(L10n.text("settings.general.launchAtLogin"), isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        // 失败后把开关拨回去也会触发这里，状态已经一致就不再调系统接口，免得盖掉真正的错误。
                        guard newValue != LoginItem.isEnabled else { return }
                        do {
                            try LoginItem.setEnabled(newValue)
                            loginError = LoginItem.needsApproval ? L10n.text("settings.general.loginNeedsApproval") : nil
                        } catch {
                            loginError = error.localizedDescription
                            launchAtLogin = LoginItem.isEnabled
                        }
                    }
                if let loginError {
                    Text(loginError).font(.callout).foregroundStyle(.orange)
                }
            } header: {
                Text(L10n.text("settings.general.startup"))
            }

            Section {
                HStack {
                    Button(L10n.text("settings.backup.export")) { SettingsBackup.export(settings) }
                    Button(L10n.text("settings.backup.import")) { SettingsBackup.importInto(settings) }
                }
                Text(L10n.text("settings.backup.hint"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(L10n.text("settings.backup.section"))
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - 拖拽

private struct DragSettings: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section {
                Toggle(L10n.text("settings.general.dragSnapping"), isOn: $settings.dragSnappingEnabled)
                Toggle(L10n.text("settings.general.restoreSize"), isOn: $settings.restoreSizeOnDragOut)
                    .disabled(!settings.dragSnappingEnabled)
                Picker(L10n.text("settings.drag.modifier"), selection: $settings.dragModifier) {
                    Text(L10n.text("settings.drag.modifier.none")).tag(DragModifier.none)
                    Text("⌥ Option").tag(DragModifier.option)
                    Text("⌃ Control").tag(DragModifier.control)
                    Text("⌘ Command").tag(DragModifier.command)
                }
                .disabled(!settings.dragSnappingEnabled)
                Text(L10n.text("settings.general.dragHint"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(L10n.text("settings.general.dragSection"))
            }

            Section {
                LabeledContent(L10n.text("settings.drag.edgeThickness")) {
                    HStack {
                        Slider(value: $settings.dragEdgeThickness, in: 4...24, step: 1)
                        Text(L10n.format("settings.points", Int(settings.dragEdgeThickness)))
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                }
                Toggle(L10n.text("settings.drag.followAccent"), isOn: Binding(
                    get: { settings.previewColorHex == nil },
                    set: { settings.previewColorHex = $0 ? nil : NSColor.controlAccentColor.hexString }))
                if settings.previewColorHex != nil {
                    ColorPicker(L10n.text("settings.drag.color"), selection: Binding(
                        get: { Color(nsColor: settings.previewColorHex.flatMap(NSColor.init(hex:)) ?? .controlAccentColor) },
                        set: { settings.previewColorHex = NSColor($0).hexString }), supportsOpacity: false)
                }
                LabeledContent(L10n.text("settings.drag.opacity")) {
                    HStack {
                        Slider(value: $settings.previewOpacity, in: 0.1...0.6, step: 0.02)
                        Text("\(Int((settings.previewOpacity * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 48, alignment: .trailing)
                    }
                }
                PreviewSwatch(colorHex: settings.previewColorHex, opacity: settings.previewOpacity)
            } header: {
                Text(L10n.text("settings.drag.lookSection"))
            }
        }
        .formStyle(.grouped)
    }
}

/// 设置里看预览框长什么样。
private struct PreviewSwatch: View {
    let colorHex: String?
    let opacity: Double

    var body: some View {
        let color = Color(nsColor: colorHex.flatMap(NSColor.init(hex:)) ?? .controlAccentColor)
        RoundedRectangle(cornerRadius: 10)
            .fill(color.opacity(opacity))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.85), lineWidth: 2))
            .frame(height: 44)
    }
}

// MARK: - 快捷键

private struct ShortcutSettings: View {
    @Bindable var settings: AppSettings
    let onRecordingChanged: (Bool) -> Void
    @State private var message: String?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                ForEach(ActionGroup.allCases) { group in
                    Section(group.title) {
                        ForEach(group.actions, id: \.self) { action in
                            LabeledContent(action.title) {
                                ShortcutRecorder(
                                    combo: settings.shortcuts[action],
                                    onRecordingChanged: onRecordingChanged,
                                    onRecord: { combo in record(combo, for: action) },
                                    onClear: { settings.shortcuts.clear(action); message = nil }
                                )
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                if let message {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                }
                Spacer()
                Button(L10n.text("settings.shortcuts.reset")) {
                    settings.shortcuts.resetToDefaults()
                    message = nil
                }
            }
            .padding(12)
        }
    }

    private func record(_ combo: KeyCombo, for action: LayoutAction) {
        if let owner = settings.registry.owner(of: combo, excluding: .action(action)) {
            message = L10n.format("settings.shortcuts.conflict", KeyComboFormatter.string(for: combo), settings.title(of: owner))
            return
        }
        var map = settings.shortcuts
        if map.assign(combo, to: action) == .assigned {
            settings.shortcuts = map
            message = nil
        }
    }
}

// MARK: - 排除的 App

private struct ExcludedAppsSettings: View {
    @Bindable var settings: AppSettings
    @State private var selection: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("settings.excluded.explain"))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            List(selection: $selection) {
                ForEach(settings.excludedBundleIDs, id: \.self) { bundleID in
                    AppRow(bundleID: bundleID).tag(bundleID)
                }
            }
            .overlay {
                if settings.excludedBundleIDs.isEmpty {
                    Text(L10n.text("settings.excluded.empty")).foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 6) {
                Button { addApp() } label: { Image(systemName: "plus") }
                Button {
                    if let selection { settings.excludedBundleIDs.removeAll { $0 == selection } }
                    selection = nil
                } label: { Image(systemName: "minus") }
                .disabled(selection == nil)
            }
        }
        .padding(20)
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let id = Bundle(url: url)?.bundleIdentifier, !settings.excludedBundleIDs.contains(id) else { continue }
            settings.excludedBundleIDs.append(id)
        }
    }
}

private struct AppRow: View {
    let bundleID: String

    var body: some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        HStack(spacing: 8) {
            Image(nsImage: url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage())
                .resizable()
                .frame(width: 20, height: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(url.map { FileManager.default.displayName(atPath: $0.path) } ?? bundleID)
                Text(bundleID).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - 关于

private struct AboutSettings: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage ?? NSImage())
                .resizable()
                .frame(width: 96, height: 96)
            Text("Tessera").font(.title.weight(.semibold))
            Text(L10n.format("settings.about.version", AppInfo.version))
                .foregroundStyle(.secondary)
            Text(L10n.text("onboarding.subtitle"))
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }
}

enum AppInfo {
    static var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        return "\(short) (\(build))"
    }
}
