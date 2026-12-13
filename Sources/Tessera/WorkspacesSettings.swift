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
        HStack(alignment: .top, spacing: 0) {
            ListBox(canRemove: selection != nil, onRemove: {
                settings.workspaces.removeAll { $0.id == selection }
                selection = nil
            }) {
                Menu {
                    Button(L10n.text("settings.workspaces.capture")) { captureNew() }
                    Button(L10n.text("settings.workspaces.newEmpty")) { addEmpty() }
                } label: {
                    Image(systemName: "plus")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            } content: {
                List(selection: $selection) {
                    ForEach(settings.workspaces) { workspace in
                        WorkspaceRow(workspace: workspace).tag(workspace.id)
                    }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .overlay {
                    if settings.workspaces.isEmpty {
                        EmptyListHint(text: L10n.text("settings.workspaces.empty"))
                    }
                }
            }
            .frame(width: 200)
            .padding([.leading, .vertical], 20)

            if let index = settings.workspaces.firstIndex(where: { $0.id == selection }) {
                WorkspaceEditor(workspace: $settings.workspaces[index], settings: settings, runner: runner,
                                onRecordingChanged: onRecordingChanged)
                    .id(settings.workspaces[index].id)
            } else {
                EmptyListHint(text: L10n.text("settings.workspaces.pick"))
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
            Section {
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
            } header: {
                Text(L10n.text("settings.workspaces.rules"))
            } footer: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Button(L10n.text("settings.workspaces.addApp")) { addApp() }
                        Button(L10n.text("settings.workspaces.replace")) { workspace.rules = runner.captureCurrentArrangement() }
                        Spacer()
                        Button(L10n.text("settings.workspaces.apply")) { runner.apply(workspace.id) }
                            .keyboardShortcut(.defaultAction)
                    }
                    SettingFooter(text: L10n.text("settings.workspaces.footer"))
                }
                .padding(.top, 4)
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

/// 左边列表里的一个组合：名字，下面一行是有几个 App。
private struct WorkspaceRow: View {
    let workspace: Workspace

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                ForEach(Array(workspace.rules.prefix(3).enumerated().reversed()), id: \.offset) { index, rule in
                    AppIcon(bundleID: rule.bundleID, size: 20)
                        .offset(x: CGFloat(index) * 6)
                }
            }
            .frame(width: 32, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(workspace.name).lineLimit(1)
                Text(L10n.format(workspace.rules.count == 1 ? "settings.workspaces.appCountOne" : "settings.workspaces.appCount",
                                 workspace.rules.count))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

/// 一条规则的位置在菜单里怎么选。区域是旧数据或手工改出来的，只显示、不能从菜单里选。
private enum PlacementChoice: Hashable {
    case action(LayoutAction)
    case customLayout(UUID)
    case region
}

/// 一条规则：App 图标和名字，右边选放哪块屏、什么位置，最右边移除。
private struct RuleRow: View {
    @Binding var rule: WorkspaceRule
    let settings: AppSettings
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            AppIcon(bundleID: rule.bundleID, size: 22)
            Text(rule.appName)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 4)

            Picker("", selection: $rule.displayName) {
                Text(L10n.text("settings.workspaces.mainDisplay")).tag(String?.none)
                ForEach(displayNames, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
            }
            .labelsHidden()
            .fixedSize()

            Picker("", selection: choice) {
                ForEach(ActionGroup.allCases.filter { $0 != .other && $0 != .displays }) { group in
                    Section(group.title) {
                        ForEach(group.actions, id: \.self) { action in
                            Text(action.title).tag(PlacementChoice.action(action))
                        }
                    }
                }
                Divider()
                Text(LayoutAction.maximize.title).tag(PlacementChoice.action(.maximize))
                if !settings.customLayouts.isEmpty {
                    Section(L10n.text("group.custom")) {
                        ForEach(settings.customLayouts) { layout in
                            Text(layout.name).tag(PlacementChoice.customLayout(layout.id))
                        }
                    }
                }
                if case .region = rule.placement {
                    Text(placementTitle).tag(PlacementChoice.region)
                }
                if case let .customLayout(id) = rule.placement, !settings.customLayouts.contains(where: { $0.id == id }) {
                    Text(placementTitle).tag(PlacementChoice.customLayout(id))
                }
            }
            .labelsHidden()
            .fixedSize()

            Button(action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help(L10n.text("settings.workspaces.remove"))
        }
    }

    private var choice: Binding<PlacementChoice> {
        Binding(
            get: {
                switch rule.placement {
                case let .action(action): return .action(action)
                case let .customLayout(id): return .customLayout(id)
                case .region: return .region
                }
            },
            set: { newValue in
                switch newValue {
                case let .action(action): rule.placement = .action(action)
                case let .customLayout(id): rule.placement = .customLayout(id)
                case .region: break
                }
            })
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
