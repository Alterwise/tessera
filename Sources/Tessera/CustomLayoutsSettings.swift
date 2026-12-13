import AppKit
import SwiftUI
import TesseraCore

/// 设置里的「自定义布局」：左边列表，右边编辑名字、区域（12×6 格子框选或百分比）、快捷键。
struct CustomLayoutsSettings: View {
    @Bindable var settings: AppSettings
    let onRecordingChanged: (Bool) -> Void
    @State private var selection: UUID?
    @State private var message: String?

    init(settings: AppSettings, onRecordingChanged: @escaping (Bool) -> Void, initialSelection: UUID? = nil) {
        self.settings = settings
        self.onRecordingChanged = onRecordingChanged
        _selection = State(initialValue: initialSelection)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(settings.customLayouts) { layout in
                        Text(layout.name).tag(layout.id)
                    }
                }
                .overlay {
                    if settings.customLayouts.isEmpty {
                        Text(L10n.text("settings.custom.empty"))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                }
                HStack(spacing: 6) {
                    Button { addLayout() } label: { Image(systemName: "plus") }
                    Button { removeSelected() } label: { Image(systemName: "minus") }
                        .disabled(selection == nil)
                    Spacer()
                }
                .padding(8)
            }
            .frame(width: 190)

            Divider()

            if let index = settings.customLayouts.firstIndex(where: { $0.id == selection }) {
                LayoutEditor(layout: $settings.customLayouts[index], settings: settings,
                             onRecordingChanged: onRecordingChanged, message: $message)
                    .id(settings.customLayouts[index].id)
            } else {
                Text(L10n.text("settings.custom.pick"))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func addLayout() {
        let layout = CustomLayout(id: UUID(), name: L10n.format("settings.custom.newName", settings.customLayouts.count + 1),
                                  region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1), shortcut: nil)
        settings.customLayouts.append(layout)
        selection = layout.id
    }

    private func removeSelected() {
        settings.customLayouts.removeAll { $0.id == selection }
        selection = nil
    }
}

private struct LayoutEditor: View {
    @Binding var layout: CustomLayout
    let settings: AppSettings
    let onRecordingChanged: (Bool) -> Void
    @Binding var message: String?

    var body: some View {
        Form {
            TextField(L10n.text("settings.custom.name"), text: $layout.name)

            Section {
                GridPicker(region: $layout.region)
                    .frame(height: 170)
                Text(L10n.text("settings.custom.gridHint"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                HStack {
                    PercentField(title: L10n.text("settings.custom.left"), value: regionBinding(\.x))
                    PercentField(title: L10n.text("settings.custom.top"), value: regionBinding(\.y))
                    PercentField(title: L10n.text("settings.custom.width"), value: regionBinding(\.width))
                    PercentField(title: L10n.text("settings.custom.height"), value: regionBinding(\.height))
                }
            } header: {
                Text(L10n.text("settings.custom.region"))
            }

            Section {
                LabeledContent(L10n.text("settings.custom.shortcut")) {
                    ShortcutRecorder(
                        combo: layout.shortcut,
                        onRecordingChanged: onRecordingChanged,
                        onRecord: record,
                        onClear: { layout.shortcut = nil; message = nil })
                }
                if let message {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                }
            }
        }
        .formStyle(.grouped)
    }

    /// 百分比输入框改的是区域的某一项，改完收回到屏幕内。
    private func regionBinding(_ keyPath: WritableKeyPath<LayoutRegion, Double>) -> Binding<Double> {
        Binding(
            get: { layout.region[keyPath: keyPath] * 100 },
            set: { newValue in
                var region = layout.region
                region[keyPath: keyPath] = newValue / 100
                layout.region = region.clamped
            })
    }

    private func record(_ combo: KeyCombo) {
        if let owner = settings.registry.owner(of: combo, excluding: .customLayout(layout.id)) {
            message = L10n.format("settings.shortcuts.conflict", KeyComboFormatter.string(for: combo), settings.title(of: owner))
            return
        }
        layout.shortcut = combo
        message = nil
    }
}

private struct PercentField: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 2) {
                TextField("", value: $value, format: .number.precision(.fractionLength(0...1)))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 64)
                Text("%").foregroundStyle(.secondary)
            }
        }
    }
}

/// 12 列 × 6 行的格子：按住鼠标拖出一块就是选中的区域。对不齐格子的区域用虚线框画出来。
struct GridPicker: View {
    @Binding var region: LayoutRegion

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let columns = CGFloat(GridSelection.columns), rows = CGFloat(GridSelection.rows)
            let cellWidth = size.width / columns, cellHeight = size.height / rows
            let selected = CGRect(x: region.x * size.width, y: region.y * size.height,
                                  width: region.width * size.width, height: region.height * size.height)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(nsColor: .controlBackgroundColor))
                Path { path in
                    for column in 1..<GridSelection.columns {
                        let x = CGFloat(column) * cellWidth
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    for row in 1..<GridSelection.rows {
                        let y = CGFloat(row) * cellHeight
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                    }
                }
                .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.accentColor.opacity(0.35))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.accentColor,
                                    style: StrokeStyle(lineWidth: 2, dash: region.gridSelection == nil ? [5, 3] : [])))
                    .frame(width: selected.width, height: selected.height)
                    .offset(x: selected.minX, y: selected.minY)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                func cell(_ point: CGPoint) -> (Int, Int) {
                    (min(max(Int(point.x / cellWidth), 0), GridSelection.columns - 1),
                     min(max(Int(point.y / cellHeight), 0), GridSelection.rows - 1))
                }
                let start = cell(value.startLocation), current = cell(value.location)
                region = LayoutRegion(grid: GridSelection(
                    column: min(start.0, current.0), row: min(start.1, current.1),
                    columnSpan: abs(start.0 - current.0) + 1, rowSpan: abs(start.1 - current.1) + 1))
            })
        }
    }
}
