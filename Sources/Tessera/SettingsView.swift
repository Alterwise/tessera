import AppKit
import AppUpdater
import SwiftUI
import TesseraCore
import UniformTypeIdentifiers

/// 设置窗口的各页。窗口顶上的工具栏里一页一个图标，跟系统自带 App 的设置窗口一样。
enum SettingsTab: String, CaseIterable {
    case general, drag, shortcuts, custom, workspaces, excluded, about

    var title: String { L10n.text("settings.tab.\(rawValue)") }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .drag: return "cursorarrow.motionlines"
        case .shortcuts: return "keyboard"
        case .custom: return "rectangle.split.3x3"
        case .workspaces: return "rectangle.3.group"
        case .excluded: return "nosign"
        case .about: return "info.circle"
        }
    }

    /// 这一页的内容大小（不含工具栏）。切换页面时窗口跟着变高变矮。
    var contentSize: NSSize {
        switch self {
        case .general: return NSSize(width: 680, height: L10n.isChinese ? 560 : 590)
        case .drag: return NSSize(width: 680, height: 560)
        case .shortcuts: return NSSize(width: 680, height: 600)
        case .custom: return NSSize(width: 680, height: 520)
        case .workspaces: return NSSize(width: 680, height: 760)
        case .excluded: return NSSize(width: 680, height: 420)
        // 中文界面放微信二维码，英文界面只有一行 X 链接，高度不一样。
        case .about: return NSSize(width: 680, height: L10n.isChinese ? 600 : 470)
        }
    }
}

/// 各页共用的东西。
struct SettingsContext {
    let settings: AppSettings
    let permission: AccessibilityPermission
    let workspaceRunner: WorkspaceRunner
    let updates: UpdateController
    let onRecordingChanged: (Bool) -> Void
}

/// 一页设置的内容。
struct SettingsPane: View {
    let tab: SettingsTab
    let context: SettingsContext

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private var content: some View {
        let settings = context.settings
        switch tab {
        case .general:
            GeneralSettings(settings: settings, permission: context.permission, updates: context.updates)
        case .drag:
            DragSettings(settings: settings)
        case .shortcuts:
            ShortcutSettings(settings: settings, onRecordingChanged: context.onRecordingChanged)
        case .custom:
            CustomLayoutsSettings(settings: settings, onRecordingChanged: context.onRecordingChanged,
                                  initialSelection: settings.customLayouts.first?.id)
        case .workspaces:
            WorkspacesSettings(settings: settings, runner: context.workspaceRunner,
                               onRecordingChanged: context.onRecordingChanged,
                               initialSelection: settings.workspaces.first?.id)
        case .excluded:
            ExcludedAppsSettings(settings: settings)
        case .about:
            AboutSettings()
        }
    }
}

// MARK: - 通用

private struct GeneralSettings: View {
    @Bindable var settings: AppSettings
    let permission: AccessibilityPermission
    @Bindable var updates: UpdateController
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    if permission.isTrusted {
                        StatusBadge(text: L10n.text("settings.general.permissionOn"), color: .green)
                    } else {
                        Button(L10n.text("onboarding.openSettings")) {
                            permission.requestPrompt()
                            permission.openSystemSettings()
                        }
                    }
                } label: {
                    SettingLabel(title: L10n.text("settings.general.permission"),
                                 detail: L10n.text(permission.isTrusted ? "settings.general.permissionGranted"
                                                                         : "settings.general.permissionMissing"))
                }
            }

            Section(L10n.text("settings.general.windowsSection")) {
                Toggle(isOn: $settings.edgeSwitchEnabled) {
                    SettingLabel(title: L10n.text("settings.general.edgeSwitch"),
                                 detail: L10n.text("settings.general.edgeSwitchHint"))
                }
                LabeledContent {
                    ValueSlider(value: $settings.gap, range: 0...40) { L10n.format("settings.points", Int($0)) }
                } label: {
                    SettingLabel(title: L10n.text("settings.general.gap"), detail: L10n.text("settings.general.gapHint"))
                }
            }

            Section {
                Toggle(isOn: $settings.showInDock) {
                    SettingLabel(title: L10n.text("settings.general.showInDock"),
                                 detail: L10n.text("settings.general.showInDockHint"))
                }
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
                    Label(loginError, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
                Picker(L10n.text("settings.general.language"), selection: $settings.language) {
                    Text(L10n.text("settings.general.language.system")).tag(AppLanguage.system)
                    Divider()
                    Text("中文").tag(AppLanguage.chinese)
                    Text("English").tag(AppLanguage.english)
                }
            }

            Section {
                Toggle(isOn: $updates.checksAutomatically) {
                    SettingLabel(title: L10n.text("settings.general.updates"), detail: L10n.text("settings.general.updatesHint"))
                }
                LabeledContent(L10n.format("settings.about.version", AppInfo.version)) {
                    Button(L10n.text("settings.general.checkNow")) { updates.checkNow() }
                }
            }

            Section {
                LabeledContent {
                    HStack(spacing: 8) {
                        Button(L10n.text("settings.backup.import")) { SettingsBackup.importInto(settings) }
                        Button(L10n.text("settings.backup.export")) { SettingsBackup.export(settings) }
                    }
                } label: {
                    SettingLabel(title: L10n.text("settings.backup.title"), detail: L10n.text("settings.backup.hint"))
                }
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
                Toggle(isOn: $settings.dragSnappingEnabled) {
                    SettingLabel(title: L10n.text("settings.general.dragSnapping"),
                                 detail: L10n.text("settings.general.dragSnappingHint"))
                }
                Picker(selection: $settings.dragModifier) {
                    Text(L10n.text("settings.drag.modifier.none")).tag(DragModifier.none)
                    Divider()
                    Text("⌥ Option").tag(DragModifier.option)
                    Text("⌃ Control").tag(DragModifier.control)
                    Text("⌘ Command").tag(DragModifier.command)
                } label: {
                    SettingLabel(title: L10n.text("settings.drag.modifier"), detail: L10n.text("settings.drag.modifierHint"))
                }
                .disabled(!settings.dragSnappingEnabled)
                Toggle(isOn: $settings.restoreSizeOnDragOut) {
                    SettingLabel(title: L10n.text("settings.general.restoreSize"),
                                 detail: L10n.text("settings.general.restoreSizeHint"))
                }
                .disabled(!settings.dragSnappingEnabled)
            } footer: {
                SettingFooter(text: L10n.text("settings.general.dragHint"))
            }

            Section(L10n.text("settings.drag.lookSection")) {
                PreviewSwatch(colorHex: settings.previewColorHex, opacity: settings.previewOpacity)
                LabeledContent {
                    ValueSlider(value: $settings.dragEdgeThickness, range: 4...24) { L10n.format("settings.points", Int($0)) }
                } label: {
                    SettingLabel(title: L10n.text("settings.drag.edgeThickness"),
                                 detail: L10n.text("settings.drag.edgeThicknessHint"))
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
                    ValueSlider(value: $settings.previewOpacity, range: 0.1...0.6, step: 0.02) { "\(Int(($0 * 100).rounded()))%" }
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// 设置里看预览框长什么样：一块缩小的桌面，左半边是贴靠预览。
private struct PreviewSwatch: View {
    let colorHex: String?
    let opacity: Double

    var body: some View {
        let color = Color(nsColor: colorHex.flatMap(NSColor.init(hex:)) ?? .controlAccentColor)
        HStack {
            Spacer()
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Color(red: 0.36, green: 0.55, blue: 0.85), Color(red: 0.62, green: 0.45, blue: 0.80),
                                        Color(red: 0.95, green: 0.62, blue: 0.55)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                // 菜单栏
                Rectangle().fill(.white.opacity(0.35)).frame(height: 7)
                // 被拖着的窗口
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color(nsColor: .windowBackgroundColor))
                    .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                    .frame(width: 92, height: 62)
                    .offset(x: 98, y: 34)
                // 贴靠预览
                RoundedRectangle(cornerRadius: 7)
                    .fill(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 7).fill(color.opacity(opacity)))
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(.white.opacity(0.55), lineWidth: 1))
                    .frame(width: 104, height: 101)
                    .offset(x: 6, y: 13)
            }
            .frame(width: 220, height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.black.opacity(0.12)))
            Spacer()
        }
        .padding(.vertical, 4)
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
                            LabeledContent {
                                ShortcutRecorder(
                                    combo: settings.shortcuts[action],
                                    onRecordingChanged: onRecordingChanged,
                                    onRecord: { combo in record(combo, for: action) },
                                    onClear: { settings.shortcuts.clear(action); message = nil }
                                )
                            } label: {
                                Label { Text(action.title) } icon: { LayoutGlyphView(action) }
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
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
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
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
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("settings.excluded.explain"))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ListBox(canRemove: selection != nil, onRemove: {
                if let selection { settings.excludedBundleIDs.removeAll { $0 == selection } }
                selection = nil
            }) {
                ListAddButton(action: addApp)
            } content: {
                List(selection: $selection) {
                    ForEach(settings.excludedBundleIDs, id: \.self) { bundleID in
                        AppRow(bundleID: bundleID).tag(bundleID)
                    }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .overlay {
                    if settings.excludedBundleIDs.isEmpty {
                        EmptyListHint(text: L10n.text("settings.excluded.empty"))
                    }
                }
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
        HStack(spacing: 10) {
            AppIcon(bundleID: bundleID, size: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(url.map { FileManager.default.displayName(atPath: $0.path) } ?? bundleID)
                Text(bundleID).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - 关于

/// 关于：图标、版本，作者的联系方式（X 主页、微信二维码），源代码和许可证。
private struct AboutSettings: View {
    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    Image(nsImage: NSApp.applicationIconImage ?? NSImage())
                        .resizable()
                        .frame(width: 88, height: 88)
                    Text("Tessera")
                        .font(.title2.weight(.semibold))
                    Text(L10n.format("settings.about.version", AppInfo.version))
                        .foregroundStyle(.secondary)
                    Text(L10n.text("onboarding.subtitle"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }

            // 中文界面给微信，英文界面给 X（跟随系统时按实际显示的语言）。
            Section(L10n.text("settings.about.contact")) {
                if L10n.isChinese {
                    wechat
                } else {
                    LabeledContent(L10n.text("settings.about.x")) {
                        Link(AuthorContact.xHandle, destination: AuthorContact.xURL)
                    }
                }
            }

            Section {
                LabeledContent(L10n.text("settings.about.source")) {
                    Link("github.com/Alterwise/tessera", destination: AuthorContact.repositoryURL)
                }
                LabeledContent(L10n.text("settings.about.license"), value: "MIT")
            } footer: {
                SettingFooter(text: AppInfo.copyright)
            }
        }
        .formStyle(.grouped)
    }

    private var wechat: some View {
        LabeledContent(L10n.text("settings.about.wechat")) {
            VStack(spacing: 6) {
                WeChatQRCode()
                Text(L10n.text("settings.about.wechatHint"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
}

/// 作者的联系方式和项目主页。
enum AuthorContact {
    static let xHandle = "@neo_yanxiao"
    static let xURL = URL(string: "https://x.com/neo_yanxiao")!
    static let repositoryURL = URL(string: "https://github.com/Alterwise/tessera")!
}

/// 微信二维码：图片打包在 App 里（Resources/wechat-qr.png），白底圆角，深色模式下也扫得出来。
private struct WeChatQRCode: View {
    var body: some View {
        if let url = Bundle.main.url(forResource: "wechat-qr", withExtension: "png"), let image = NSImage(contentsOf: url) {
            Image(nsImage: image)
                .resizable()
                .interpolation(.none)
                .aspectRatio(contentMode: .fit)
                .frame(width: 132, height: 132)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(nsColor: .separatorColor)))
        } else {
            VStack(spacing: 6) {
                Image(systemName: "qrcode")
                    .font(.system(size: 40, weight: .light))
                Text(L10n.text("settings.about.qrMissing"))
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            .frame(width: 144, height: 144)
            .background(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(nsColor: .separatorColor),
                                                                       style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
    }
}

enum AppInfo {
    static var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        return "\(short) (\(build))"
    }

    static var copyright: String {
        Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? "© Alterwise"
    }
}
