import CoreGraphics

/// 往哪个方向推出屏幕边缘。
enum EdgeDirection {
    case left, right, up, down

    var isHorizontal: Bool { self == .left || self == .right }
}

extension LayoutAction {
    /// 这个布局贴着哪些边，按先左右、后上下的顺序。中间的布局不贴边。
    var edgeDirections: [EdgeDirection] {
        switch self {
        case .leftHalf, .leftThird, .leftTwoThirds, .firstFourth: return [.left]
        case .rightHalf, .rightThird, .rightTwoThirds, .fourthFourth: return [.right]
        case .topHalf: return [.up]
        case .bottomHalf: return [.down]
        case .topLeftQuarter, .topLeftSixth: return [.left, .up]
        case .topRightQuarter, .topRightSixth: return [.right, .up]
        case .bottomLeftQuarter, .bottomLeftSixth: return [.left, .down]
        case .bottomRightQuarter, .bottomRightSixth: return [.right, .down]
        default: return []
        }
    }

    /// 换到相邻的屏后用的镜像布局：左右推就左右镜像，上下推就上下镜像。
    func mirrored(for direction: EdgeDirection) -> LayoutAction {
        let horizontal: [LayoutAction: LayoutAction] = [
            .leftHalf: .rightHalf, .leftThird: .rightThird, .leftTwoThirds: .rightTwoThirds,
            .firstFourth: .fourthFourth, .topLeftQuarter: .topRightQuarter,
            .bottomLeftQuarter: .bottomRightQuarter, .topLeftSixth: .topRightSixth,
            .bottomLeftSixth: .bottomRightSixth,
        ]
        let vertical: [LayoutAction: LayoutAction] = [
            .topHalf: .bottomHalf, .topLeftQuarter: .bottomLeftQuarter, .topRightQuarter: .bottomRightQuarter,
            .topLeftSixth: .bottomLeftSixth, .topCenterSixth: .bottomCenterSixth, .topRightSixth: .bottomRightSixth,
        ]
        func lookup(_ table: [LayoutAction: LayoutAction]) -> LayoutAction {
            table[self] ?? table.first(where: { $0.value == self })?.key ?? self
        }
        return direction.isHorizontal ? lookup(horizontal) : lookup(vertical)
    }
}

extension CoordinateSpace {
    /// direction 方向上和 current 有重叠的屏里离得最近的一块（都用辅助功能坐标比较）。没有就返回 nil。
    func neighbor(of current: Display, toward direction: EdgeDirection, among displays: [Display]) -> Display? {
        let here = axRect(fromCocoa: current.frame)
        let slack: CGFloat = 1
        let candidates = displays.filter { $0 != current }.compactMap { display -> (Display, CGFloat)? in
            let there = axRect(fromCocoa: display.frame)
            switch direction {
            case .left:
                guard there.maxX <= here.minX + slack, there.minY < here.maxY, there.maxY > here.minY else { return nil }
                return (display, here.minX - there.maxX)
            case .right:
                guard there.minX >= here.maxX - slack, there.minY < here.maxY, there.maxY > here.minY else { return nil }
                return (display, there.minX - here.maxX)
            case .up:
                guard there.maxY <= here.minY + slack, there.minX < here.maxX, there.maxX > here.minX else { return nil }
                return (display, here.minY - there.maxY)
            case .down:
                guard there.minY >= here.maxY - slack, there.minX < here.maxX, there.maxX > here.minX else { return nil }
                return (display, there.minY - here.maxY)
            }
        }
        return candidates.min(by: { $0.1 < $1.1 })?.0
    }
}

extension CGRect {
    /// 四条边都相差不超过 tolerance 点。
    func isClose(to other: CGRect, tolerance: CGFloat) -> Bool {
        abs(minX - other.minX) <= tolerance && abs(minY - other.minY) <= tolerance
            && abs(maxX - other.maxX) <= tolerance && abs(maxY - other.maxY) <= tolerance
    }
}
