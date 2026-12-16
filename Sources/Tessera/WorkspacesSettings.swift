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
    /// 点「记下现在的位置」之后的结果说明。
    @State private var recordResult: String?
    /// 现在每块屏的桌面。打开设置、切换桌面、窗口回到前台时重新读，新加的桌面马上能选。
    @State private var desktops = Spaces.layout()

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

            if !workspace.rules.isEmpty {
                Section {
                    WorkspacePreview(rules: workspace.rules, settings: settings, desktops: desktops)
                } header: {
                    Text(L10n.text("settings.workspaces.preview"))
                }
            }

            Section {
                if workspace.rules.isEmpty {
                    Text(L10n.text("settings.workspaces.noRules")).foregroundStyle(.secondary)
                }
                ForEach($workspace.rules) { $rule in
                    RuleRow(rule: $rule, settings: settings, desktops: desktops) {
                        workspace.rules.removeAll { $0.id == rule.id }
                    }
                }
            } header: {
                Text(L10n.text("settings.workspaces.rules"))
            } footer: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Button(L10n.text("settings.workspaces.addApp")) { addApp() }
                        Menu {
                            Button(L10n.text("settings.workspaces.replace")) {
                                workspace.rules = runner.captureCurrentArrangement()
                                recordResult = nil
                            }
                        } label: {
                            Text(L10n.text("settings.workspaces.record"))
                        } primaryAction: {
                            recordPositions()
                        }
                        .fixedSize()
                        .disabled(workspace.rules.isEmpty)
                        Spacer()
                        Button(L10n.text("settings.workspaces.apply")) { runner.apply(workspace.id) }
                            .keyboardShortcut(.defaultAction)
                    }
                    if let recordResult {
                        Label(recordResult, systemImage: "checkmark.circle.fill")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    if let issues = runner.lastIssues[workspace.id], !issues.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.text("settings.workspaces.lastIssues"))
                            ForEach(issues, id: \.self) { Text($0) }
                        }
                        .font(.callout)
                        .foregroundStyle(.orange)
                    }
                    SettingFooter(text: L10n.text("settings.workspaces.footer"))
                }
                .padding(.top, 4)
            }
        }
        .formStyle(.grouped)
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.activeSpaceDidChangeNotification)) { _ in
            desktops = Spaces.layout()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            desktops = Spaces.layout()
        }
    }

    private func record(_ combo: KeyCombo) {
        if let owner = settings.registry.owner(of: combo, excluding: .workspace(workspace.id)) {
            message = L10n.format("settings.shortcuts.conflict", KeyComboFormatter.string(for: combo), settings.title(of: owner))
            return
        }
        workspace.shortcut = combo
        message = nil
    }

    /// 组合里的 App 按现在摆的样子记下（屏和位置），没开的保持原样。
    private func recordPositions() {
        let result = runner.currentPositions(for: workspace.rules)
        workspace.rules = result.rules
        let recorded = workspace.rules.count - result.missing.count
        if result.missing.isEmpty {
            recordResult = L10n.format(recorded == 1 ? "settings.workspaces.recordedOne" : "settings.workspaces.recorded", recorded)
        } else {
            recordResult = L10n.format("settings.workspaces.recordedMissing", recorded,
                                       result.missing.joined(separator: L10n.text("settings.workspaces.listSeparator")))
        }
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

/// 一条规则的屏和桌面在菜单里怎么选：主屏（跟着主屏走），或者某块具体的屏（UUID + 名字），可以再指定它的某个桌面。
private enum DisplayChoice: Hashable {
    case main
    case saved(uuid: String?, name: String?, desktop: String?)

    init(_ display: Display, desktop: String? = nil) {
        self = .saved(uuid: display.uuid.isEmpty ? nil : display.uuid, name: display.name.isEmpty ? nil : display.name,
                      desktop: desktop)
    }
}

/// 菜单里的一块屏：整块屏（不指定桌面），和它的每个桌面。
private struct DisplayGroup: Identifiable {
    let id: String
    let title: String
    let whole: DisplayChoice
    let desktops: [(choice: DisplayChoice, title: String)]
}

/// 组合预览：按显示器真实的摆放画出每块屏，每个 App 落在哪一块画一个框和图标。记的屏没接、改放主屏的画成橙色。
private struct WorkspacePreview: View {
    let rules: [WorkspaceRule]
    let settings: AppSettings
    let desktops: [DisplayDesktops]

    var body: some View {
        let displays = Displays.current()
        let engine = WindowEngine()
        engine.gap = CGFloat(settings.gap)
        let items = engine.previewFrames(for: rules, displays: displays, customLayouts: settings.customLayouts,
                                         desktops: desktops)
        let fallbackCount = items.filter(\.isFallback).count
        let missingDesktopCount = items.filter { $0.isDesktopMissing && !$0.isFallback }.count
        return VStack(alignment: .leading, spacing: 8) {
            DisplayMap(displays: displays, items: items)
                .aspectRatio(aspectRatio(of: displays), contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: 120)
            if missingDesktopCount > 0 {
                Label(L10n.format(missingDesktopCount == 1 ? "settings.workspaces.previewDesktopMissingOne"
                                                           : "settings.workspaces.previewDesktopMissing", missingDesktopCount),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }
            if fallbackCount > 0 {
                Label(L10n.format(fallbackCount == 1 ? "settings.workspaces.previewFallbackOne" : "settings.workspaces.previewFallback",
                                  fallbackCount), systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }

    /// 所有屏合起来的宽高比，预览按它定高度，不留大片空白；太扁、太高的收一收。
    private func aspectRatio(of displays: [Display]) -> CGFloat {
        let bounds = displays.axFrames.reduce(CGRect.null) { $0.union($1) }
        guard !bounds.isNull, bounds.height > 0 else { return 3 }
        return min(max(bounds.width / bounds.height, 1.6), 6)
    }
}

/// 预览里的屏幕排布图。坐标都是辅助功能坐标，等比缩放到视图里居中。
private struct DisplayMap: View {
    let displays: [Display]
    let items: [WorkspacePreviewItem]

    var body: some View {
        GeometryReader { geometry in
            map(MapScale(frames: displays.axFrames, size: geometry.size))
        }
    }

    private func map(_ scale: MapScale) -> some View {
        let labels = DisplayNaming.labels(for: displays)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(displays.axFrames.enumerated()), id: \.offset) { index, frame in
                let rect = scale.place(frame).insetBy(dx: 1.5, dy: 1.5)
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.primary.opacity(0.05))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.25), lineWidth: 1))
                    .overlay(alignment: .bottomLeading) {
                        Text(labels[index])
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .padding(4)
                    }
                    .frame(width: max(rect.width, 1), height: max(rect.height, 1))
                    .offset(x: rect.minX, y: rect.minY)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                let rect = scale.place(item.frame).insetBy(dx: 2.5, dy: 2.5)
                let tint = item.isFallback || item.isDesktopMissing ? Color.orange : Color.accentColor
                RoundedRectangle(cornerRadius: 4)
                    .fill(tint.opacity(0.18))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(tint.opacity(0.8), lineWidth: 1))
                    .overlay {
                        AppIcon(bundleID: item.bundleID, size: max(10, min(24, min(rect.width, rect.height) - 6)))
                    }
                    .overlay(alignment: .topLeading) {
                        if let number = item.desktopNumber, rect.width > 26, rect.height > 26 {
                            Text(L10n.format("settings.workspaces.desktopBadge", number))
                                .font(.system(size: 9, weight: .semibold))
                                .padding(.horizontal, 3)
                                .background(Capsule().fill(tint.opacity(0.85)))
                                .foregroundStyle(.white)
                                .padding(2)
                        }
                    }
                    .frame(width: max(rect.width, 1), height: max(rect.height, 1))
                    .offset(x: rect.minX, y: rect.minY)
            }
        }
    }
}

/// 把所有屏的外框等比缩放进视图并居中。
private struct MapScale {
    let factor: CGFloat
    let offset: CGPoint

    init(frames: [CGRect], size: CGSize) {
        let bounds = frames.reduce(CGRect.null) { $0.union($1) }
        guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else {
            factor = 0
            offset = .zero
            return
        }
        factor = min(size.width / bounds.width, size.height / bounds.height)
        offset = CGPoint(x: (size.width - bounds.width * factor) / 2 - bounds.minX * factor,
                         y: (size.height - bounds.height * factor) / 2 - bounds.minY * factor)
    }

    func place(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX * factor + offset.x, y: rect.minY * factor + offset.y,
               width: rect.width * factor, height: rect.height * factor)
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
    let desktops: [DisplayDesktops]
    let onDelete: () -> Void

    /// 两行：上面 App 名字，下面「哪块屏」和「什么位置」两个菜单，显示器名字长也挤不到 App 名字。
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            AppIcon(bundleID: rule.bundleID, size: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(rule.appName)
                    .lineLimit(1)
                    .truncationMode(.tail)
                HStack(spacing: 6) {
                    Picker("", selection: display) {
                        Text(L10n.text("settings.workspaces.mainDisplay")).tag(DisplayChoice.main)
                        ForEach(displayGroups) { group in
                            if group.desktops.isEmpty {
                                Text(group.title).tag(group.whole)
                            } else {
                                Section(group.title) {
                                    Text(L10n.format("settings.workspaces.anyDesktop", group.title)).tag(group.whole)
                                    ForEach(group.desktops, id: \.choice) { option in
                                        Text(option.title).tag(option.choice)
                                    }
                                }
                            }
                        }
                        ForEach(extraOptions, id: \.choice) { option in
                            Text(option.title).tag(option.choice)
                        }
                    }
                    .labelsHidden()
                    // 显示器名字加桌面可能很长：最多这么宽，再长就截断，不把整页撑宽。
                    .frame(maxWidth: 250, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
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
                }
            }
            Spacer(minLength: 4)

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

    /// 现在接着的显示器（同型号的加编号），加上规则里记的那块（没接时标「未连接」，免得选项里找不到）。
    /// 现在接着的显示器（同型号的加编号），每块屏下面列出它的桌面（编号和调度中心里一样，按当时的排布现算）。
    private var displayGroups: [DisplayGroup] {
        let displays = Displays.current()
        return zip(displays, DisplayNaming.labels(for: displays)).map { display, label in
            let options = DesktopPlanner.desktops(on: display, layout: desktops).map { desktop in
                (choice: DisplayChoice(display, desktop: desktop.uuid),
                 title: L10n.format("settings.workspaces.desktopItem", label, desktop.number))
            }
            return DisplayGroup(id: display.uuid.isEmpty ? label : display.uuid, title: label,
                                whole: DisplayChoice(display), desktops: options)
        }
    }

    /// 规则记的屏没接（标「未连接」），或者记的桌面删了（标「记的桌面已删除」）：也列出来，免得菜单里找不到当前选项。
    private var extraOptions: [(choice: DisplayChoice, title: String)] {
        let current = currentDisplay
        guard case let .saved(_, name, desktop) = current else { return [] }
        let known = displayGroups.flatMap { [$0.whole] + $0.desktops.map(\.choice) }
        guard !known.contains(current) else { return [] }
        let connected = displayGroups.contains { group in
            if case let .saved(uuid, groupName, _) = group.whole {
                if case let .saved(ruleUUID, ruleName, _) = current { return uuid == ruleUUID && groupName == ruleName }
            }
            return false
        }
        if connected, desktop != nil {
            return [(choice: current, title: "⚠︎ " + L10n.format("settings.workspaces.desktopMissingItem", name ?? "?"))]
        }
        return [(choice: current, title: L10n.format("settings.workspaces.notConnected", name ?? "?"))]
    }

    /// 规则现在落在哪个选项上：没记屏是「主屏」；记的屏接着就是那块（再看桌面在不在）；没接就是规则自己记的那块（未连接）。
    private var currentDisplay: DisplayChoice {
        let hasUUID = !(rule.displayUUID ?? "").isEmpty, hasName = !(rule.displayName ?? "").isEmpty
        guard hasUUID || hasName else { return .main }
        let displays = Displays.current()
        if let (display, isFallback) = WorkspacePlanner.display(for: rule, among: displays), !isFallback {
            return DisplayChoice(display, desktop: rule.desktopUUID)
        }
        return .saved(uuid: rule.displayUUID, name: rule.displayName, desktop: rule.desktopUUID)
    }

    private var display: Binding<DisplayChoice> {
        Binding(
            get: { currentDisplay },
            set: { newValue in
                switch newValue {
                case .main:
                    rule.displayName = nil
                    rule.displayUUID = nil
                    rule.desktopUUID = nil
                case let .saved(uuid, name, desktop):
                    rule.displayName = name
                    rule.displayUUID = uuid
                    rule.desktopUUID = desktop
                }
            })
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
