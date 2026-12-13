import AppKit
import SwiftUI
import TesseraCore
import UniformTypeIdentifiers

/// 设置里的「App 组合」：左边列表，右边编辑名字、快捷键和每条规则（App、屏幕、位置）。
struct WorkspacesSettings: View {
    @Bindable var settings: AppSettings
    let runner: WorkspaceRunner
    let onRecordingChanged: (Bool) -> Void
    @State private var selection: UUID?

    init(settings: AppSettings, runner: WorkspaceRunner, onRecordingChanged: @escaping (Bool) -> Void,
         initialSelection: UUID? = nil) {
        self.settings = settings
        self.runner = runner
        self.onRecordingChanged = onRecordingChanged
        _selection = State(initialValue: initialSelection)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(settings.workspaces) { workspace in
                        Text(workspace.name).tag(workspace.id)
                    }
                }
                .overlay {
                    if settings.workspaces.isEmpty {
                        Text(L10n.text("settings.workspaces.empty"))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Button(L10n.text("settings.workspaces.capture")) { captureNew() }
                    HStack(spacing: 6) {
                        Button { addEmpty() } label: { Image(systemName: "plus") }
                        Button { settings.workspaces.removeAll { $0.id == selection }; selection = nil } label: {
                            Image(systemName: "minus")
                        }
                        .disabled(selection == nil)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(width: 200)

            Divider()

            if let index = settings.workspaces.firstIndex(where: { $0.id == selection }) {
                WorkspaceEditor(workspace: $settings.workspaces[index], settings: settings, runner: runner,
                                onRecordingChanged: onRecordingChanged)
                    .id(settings.workspaces[index].id)
            } else {
                Text(L10n.text("settings.workspaces.pick"))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func captureNew() {
        let workspace = Workspace(id: UUID(), name: L10n.format("settings.workspaces.newName", settings.workspaces.count + 1),
                                  rules: runner.captureCurrentArrangement(), shortcut: nil)
        settings.workspaces.append(workspace)
        selection = workspace.id
    }

    private func addEmpty() {
        let workspace = Workspace(id: UUID(), name: L10n.format("settings.workspaces.newName", settings.workspaces.count + 1),
                                  rules: [], shortcut: nil)
        settings.workspaces.append(workspace)
        selection = workspace.id
    }
}

private struct WorkspaceEditor: View {
    @Binding var workspace: Workspace
    let settings: AppSettings
    let runner: WorkspaceRunner
    let onRecordingChanged: (Bool) -> Void
    @State private var message: String?

    var body: some View {
        Form {
            TextField(L10n.text("settings.custom.name"), text: $workspace.name)
            LabeledContent(L10n.text("settings.custom.shortcut")) {
                ShortcutRecorder(combo: workspace.shortcut, onRecordingChanged: onRecordingChanged,
                                 onRecord: record, onClear: { workspace.shortcut = nil; message = nil })
            }
            if let message {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.callout)
            }

            Section {
                if workspace.rules.isEmpty {
                    Text(L10n.text("settings.workspaces.noRules")).foregroundStyle(.secondary)
                }
                ForEach($workspace.rules) { $rule in
                    RuleRow(rule: $rule, settings: settings) {
                        workspace.rules.removeAll { $0.id == rule.id }
                    }
                }
                HStack {
                    Button(L10n.text("settings.workspaces.addApp")) { addApp() }
                    Button(L10n.text("settings.workspaces.replace")) { workspace.rules = runner.captureCurrentArrangement() }
                    Spacer()
                    Button(L10n.text("settings.workspaces.apply")) { runner.apply(workspace.id) }
                        .keyboardShortcut(.defaultAction)
                }
            } header: {
                Text(L10n.text("settings.workspaces.rules"))
            } footer: {
                Text(L10n.text("settings.workspaces.footer"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func record(_ combo: KeyCombo) {
        if let owner = settings.registry.owner(of: combo, excluding: .workspace(workspace.id)) {
            message = L10n.format("settings.shortcuts.conflict", KeyComboFormatter.string(for: combo), settings.title(of: owner))
            return
        }
        workspace.shortcut = combo
        message = nil
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier else { continue }
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            workspace.rules.append(WorkspaceRule(bundleID: id, appName: name, displayName: nil, placement: .action(.maximize)))
        }
    }
}

/// 一条规则：App 图标和名字、放哪块屏、什么位置、删除。
private struct RuleRow: View {
    @Binding var rule: WorkspaceRule
    let settings: AppSettings
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: rule.bundleID)
            Image(nsImage: url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage())
                .resizable()
                .frame(width: 20, height: 20)
            Text(rule.appName).frame(width: 110, alignment: .leading).lineLimit(1)

            Picker("", selection: $rule.displayName) {
                Text(L10n.text("settings.workspaces.mainDisplay")).tag(String?.none)
                ForEach(displayNames, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
            }
            .labelsHidden()
            .frame(width: 130)

            Menu(placementTitle) {
                ForEach(ActionGroup.allCases.filter { $0 != .other && $0 != .displays }) { group in
                    Section(group.title) {
                        ForEach(group.actions, id: \.self) { action in
                            Button(action.title) { rule.placement = .action(action) }
                        }
                    }
                }
                Button(LayoutAction.maximize.title) { rule.placement = .action(.maximize) }
                if !settings.customLayouts.isEmpty {
                    Section(L10n.text("group.custom")) {
                        ForEach(settings.customLayouts) { layout in
                            Button(layout.name) { rule.placement = .customLayout(layout.id) }
                        }
                    }
                }
            }
            .frame(width: 150)

            Button(action: onDelete) { Image(systemName: "trash") }
                .buttonStyle(.borderless)
        }
    }

    /// 现在接着的显示器，加上规则里记的那块（没接时也显示出来，免得选项里找不到）。
    private var displayNames: [String] {
        var names = NSScreen.screens.map(\.localizedName)
        if let saved = rule.displayName, !names.contains(saved) { names.append(saved) }
        return names
    }

    private var placementTitle: String {
        switch rule.placement {
        case let .action(action): return action.title
        case let .customLayout(id):
            return settings.customLayouts.first { $0.id == id }?.name ?? L10n.text("settings.workspaces.missingLayout")
        case let .region(region):
            return L10n.format("settings.workspaces.region", Int((region.x * 100).rounded()), Int((region.y * 100).rounded()),
                               Int((region.width * 100).rounded()), Int((region.height * 100).rounded()))
        }
    }
}
