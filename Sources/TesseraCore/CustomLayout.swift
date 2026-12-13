import CoreGraphics
import Foundation

/// 12 列 × 6 行格子上框出的一块。
public struct GridSelection: Codable, Equatable, Sendable {
    public static let columns = 12
    public static let rows = 6

    public var column: Int
    public var row: Int
    public var columnSpan: Int
    public var rowSpan: Int

    public init(column: Int, row: Int, columnSpan: Int, rowSpan: Int) {
        self.column = column
        self.row = row
        self.columnSpan = columnSpan
        self.rowSpan = rowSpan
    }
}

/// 一块区域，用可用区域的百分比表示（0～1，y 从上往下）。
public struct LayoutRegion: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(grid: GridSelection) {
        let columns = Double(GridSelection.columns), rows = Double(GridSelection.rows)
        self.init(x: Double(grid.column) / columns, y: Double(grid.row) / rows,
                  width: Double(grid.columnSpan) / columns, height: Double(grid.rowSpan) / rows)
    }

    /// 和 12×6 格子对齐时对应的框选；对不齐返回 nil。
    public var gridSelection: GridSelection? {
        func whole(_ value: Double, _ count: Int) -> Int? {
            let scaled = value * Double(count)
            let rounded = scaled.rounded()
            return abs(scaled - rounded) < 1e-6 ? Int(rounded) : nil
        }
        guard let column = whole(x, GridSelection.columns), let row = whole(y, GridSelection.rows),
              let columnSpan = whole(width, GridSelection.columns), let rowSpan = whole(height, GridSelection.rows),
              columnSpan > 0, rowSpan > 0 else { return nil }
        return GridSelection(column: column, row: row, columnSpan: columnSpan, rowSpan: rowSpan)
    }

    /// 收回到 0～1 以内，宽高至少一格。
    public var clamped: LayoutRegion {
        let minWidth = 1.0 / Double(GridSelection.columns), minHeight = 1.0 / Double(GridSelection.rows)
        let x = min(max(self.x, 0), 1 - minWidth)
        let y = min(max(self.y, 0), 1 - minHeight)
        return LayoutRegion(x: x, y: y,
                            width: min(max(width, minWidth), 1 - x),
                            height: min(max(height, minHeight), 1 - y))
    }

    /// 套到一块区域（辅助功能坐标）上，边界取整。
    func rect(in area: CGRect) -> CGRect {
        let x0 = area.minX + (area.width * x).rounded(), x1 = area.minX + (area.width * (x + width)).rounded()
        let y0 = area.minY + (area.height * y).rounded(), y1 = area.minY + (area.height * (y + height)).rounded()
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }
}

/// 用户自己定义的布局。
public struct CustomLayout: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var region: LayoutRegion
    public var shortcut: KeyCombo?

    public init(id: UUID, name: String, region: LayoutRegion, shortcut: KeyCombo?) {
        self.id = id
        self.name = name
        self.region = region
        self.shortcut = shortcut
    }
}

public enum CustomLayoutStorage {
    public static let key = "customLayouts.v1"

    public static func load(from store: KeyValueStore) -> [CustomLayout] {
        guard let data = store.data(forKey: key),
              let layouts = try? JSONDecoder().decode([CustomLayout].self, from: data) else { return [] }
        return layouts
    }

    public static func save(_ layouts: [CustomLayout], to store: KeyValueStore) {
        guard let data = try? JSONEncoder().encode(layouts) else { return }
        store.set(data, forKey: key)
    }
}
