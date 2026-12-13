import CoreGraphics

/// AppKit 坐标（主屏左下原点、y 向上）和辅助功能坐标（主屏左上原点、y 向下）之间的换算。
/// 主屏是 displays 里的第一块（有菜单栏、frame 原点在 (0, 0) 的那块）。
struct CoordinateSpace {
    let primaryHeight: CGFloat

    init(displays: [Display]) {
        primaryHeight = displays.first?.frame.height ?? 0
    }

    func axRect(fromCocoa rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }
}

/// 把一块区域切成 columns × rows 的格子，取从 (column, row) 开始、跨 columnSpan × rowSpan 的那一块。
/// row 从上往下数。格子边界取整，相邻两块正好接上，没有缝也不重叠。
struct GridCell: Equatable {
    var columns: Int
    var rows: Int
    var column: Int
    var row: Int
    var columnSpan: Int = 1
    var rowSpan: Int = 1

    /// area 用辅助功能坐标（y 向下）。
    func rect(in area: CGRect) -> CGRect {
        func edge(_ start: CGFloat, _ length: CGFloat, _ index: Int, _ count: Int) -> CGFloat {
            start + (length * CGFloat(index) / CGFloat(count)).rounded()
        }
        let x0 = edge(area.minX, area.width, column, columns)
        let x1 = edge(area.minX, area.width, column + columnSpan, columns)
        let y0 = edge(area.minY, area.height, row, rows)
        let y1 = edge(area.minY, area.height, row + rowSpan, rows)
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }
}

extension LayoutAction {
    /// 横屏上这个动作对应的格子；居中、还原、换屏没有固定格子。
    var gridCell: GridCell? {
        switch self {
        case .leftHalf: return GridCell(columns: 2, rows: 1, column: 0, row: 0)
        case .rightHalf: return GridCell(columns: 2, rows: 1, column: 1, row: 0)
        default: return nil
        }
    }
}
