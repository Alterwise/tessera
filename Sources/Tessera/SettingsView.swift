import AppKit
import SwiftUI
import TesseraCore
import UniformTypeIdentifiers

/// 设置窗口：通用、快捷键、排除的 App、关于。
struct SettingsView: View {
    let settings: AppSettings
    let permission: AccessibilityPermission
    let onRecordingChanged: (Bool) -> Void

    var body: some View {
        TabView {
            GeneralSettings(settings: settings, permission: permission)
                .tabItem { Label(L10n.text("settings.tab.general"), systemImage: "gearshape") }
            ShortcutSettings(settings: settings, onRecordingChanged: onRecordingChanged)
                .tabItem { Label(L10n.text("settings.tab.shortcuts"), systemImage: "keyboard") }
            ExcludedAppsSettings(settings: settings)
                .tabItem { Label(L10n.text("settings.tab.excluded"), systemImage: "nosign") }
            AboutSettings()
                .tabItem { Label(L10n.text("settings.tab.about"), systemImage: "info.circle") }
        }
        .frame(width: 560, height: 520)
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
                Toggle(L10n.text("settings.general.dragSnapping"), isOn: $settings.dragSnappingEnabled)
                Toggle(L10n.text("settings.general.restoreSize"), isOn: $settings.restoreSizeOnDragOut)
                    .disabled(!settings.dragSnappingEnabled)
                Text(L10n.text("settings.general.dragHint"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(L10n.text("settings.general.dragSection"))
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
        }
        .formStyle(.grouped)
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
        var map = settings.shortcuts
        switch map.assign(combo, to: action) {
        case .assigned:
            settings.shortcuts = map
            message = nil
        case let .conflict(other):
            message = L10n.format("settings.shortcuts.conflict", KeyComboFormatter.string(for: combo), other.title)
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
