import CoreGraphics

/// AppKit 坐标（主屏左下原点、y 向上）和辅助功能坐标（主屏左上原点、y 向下）之间的换算。
/// 主屏是 displays 里的第一块（有菜单栏、frame 原点在 (0, 0) 的那块）。
extension Display {
    var isPortrait: Bool { frame.height > frame.width }
}

struct CoordinateSpace {
    let primaryHeight: CGFloat

    init(displays: [Display]) {
        primaryHeight = displays.first?.frame.height ?? 0
    }

    func axRect(fromCocoa rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// 窗口（辅助功能坐标）属于哪块屏：和它重叠面积最大的那块；一块都不重叠时，取离窗口中心最近的那块。
    func display(containing window: CGRect, among displays: [Display]) -> Display? {
        let scored = displays.map { display -> (Display, CGFloat, CGFloat) in
            let frame = axRect(fromCocoa: display.frame)
            let overlap = frame.intersection(window)
            let area = overlap.isNull ? 0 : overlap.width * overlap.height
            let dx = frame.midX - window.midX, dy = frame.midY - window.midY
            return (display, area, dx * dx + dy * dy)
        }
        if let best = scored.max(by: { $0.1 < $1.1 }), best.1 > 0 {
            return best.0
        }
        return scored.min(by: { $0.2 < $1.2 })?.0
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
    /// 在某块屏上这个动作对应的格子。竖屏（高大于宽）上，按列切的布局改成按行切：
    /// 三分之一、三分之二、竖条转成行；六分之一变成 2 列 × 3 行，按阅读顺序排。半屏、四分之一不变。
    func gridCell(portrait: Bool) -> GridCell? {
        guard let cell = landscapeCell else { return nil }
        guard portrait else { return cell }
        switch self {
        case .leftThird, .centerThird, .rightThird,
             .leftTwoThirds, .centerTwoThirds, .rightTwoThirds,
             .firstFourth, .secondFourth, .thirdFourth, .fourthFourth:
            return GridCell(columns: cell.rows, rows: cell.columns, column: cell.row, row: cell.column,
                            columnSpan: cell.rowSpan, rowSpan: cell.columnSpan)
        case .topLeftSixth, .topCenterSixth, .topRightSixth,
             .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth:
            let index = cell.row * cell.columns + cell.column
            return GridCell(columns: 2, rows: 3, column: index % 2, row: index / 2)
        default:
            return cell
        }
    }

    /// 横屏上这个动作对应的格子；居中、还原、换屏没有固定格子。
    private var landscapeCell: GridCell? {
        switch self {
        case .leftHalf: return GridCell(columns: 2, rows: 1, column: 0, row: 0)
        case .rightHalf: return GridCell(columns: 2, rows: 1, column: 1, row: 0)
        case .topHalf: return GridCell(columns: 1, rows: 2, column: 0, row: 0)
        case .bottomHalf: return GridCell(columns: 1, rows: 2, column: 0, row: 1)
        case .topLeftQuarter: return GridCell(columns: 2, rows: 2, column: 0, row: 0)
        case .topRightQuarter: return GridCell(columns: 2, rows: 2, column: 1, row: 0)
        case .bottomLeftQuarter: return GridCell(columns: 2, rows: 2, column: 0, row: 1)
        case .bottomRightQuarter: return GridCell(columns: 2, rows: 2, column: 1, row: 1)
        case .leftThird: return GridCell(columns: 3, rows: 1, column: 0, row: 0)
        case .centerThird: return GridCell(columns: 3, rows: 1, column: 1, row: 0)
        case .rightThird: return GridCell(columns: 3, rows: 1, column: 2, row: 0)
        case .leftTwoThirds: return GridCell(columns: 3, rows: 1, column: 0, row: 0, columnSpan: 2)
        case .rightTwoThirds: return GridCell(columns: 3, rows: 1, column: 1, row: 0, columnSpan: 2)
        case .centerTwoThirds: return GridCell(columns: 6, rows: 1, column: 1, row: 0, columnSpan: 4)
        case .firstFourth: return GridCell(columns: 4, rows: 1, column: 0, row: 0)
        case .secondFourth: return GridCell(columns: 4, rows: 1, column: 1, row: 0)
        case .thirdFourth: return GridCell(columns: 4, rows: 1, column: 2, row: 0)
        case .fourthFourth: return GridCell(columns: 4, rows: 1, column: 3, row: 0)
        case .topLeftSixth: return GridCell(columns: 3, rows: 2, column: 0, row: 0)
        case .topCenterSixth: return GridCell(columns: 3, rows: 2, column: 1, row: 0)
        case .topRightSixth: return GridCell(columns: 3, rows: 2, column: 2, row: 0)
        case .bottomLeftSixth: return GridCell(columns: 3, rows: 2, column: 0, row: 1)
        case .bottomCenterSixth: return GridCell(columns: 3, rows: 2, column: 1, row: 1)
        case .bottomRightSixth: return GridCell(columns: 3, rows: 2, column: 2, row: 1)
        case .maximize: return GridCell(columns: 1, rows: 1, column: 0, row: 0)
        default: return nil
        }
    }
}
