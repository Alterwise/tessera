import CoreGraphics

/// 拖拽命中的目标：哪个动作、在哪块屏上。
public struct DragTarget: Equatable, Sendable {
    public let action: LayoutAction
    public let display: Display

    public init(action: LayoutAction, display: Display) {
        self.action = action
        self.display = display
    }
}

/// 拖拽区域判断：鼠标在哪、有没有按 ⇧（细分模式），命中哪个动作。
public struct DragZoneResolver: Sendable {
    /// 贴着屏幕边往里多宽算「碰到边」（点）。
    public var edgeThickness: CGFloat
    /// 四个角沿着边各占多长（点）。
    public var cornerSize: CGFloat

    public init(edgeThickness: CGFloat = 8, cornerSize: CGFloat = 40) {
        self.edgeThickness = edgeThickness
        self.cornerSize = cornerSize
    }

    /// cursor 用辅助功能坐标（主屏左上原点、y 向下）。
    public func target(at cursor: CGPoint, displays: [Display], fineMode: Bool) -> DragTarget? {
        let space = CoordinateSpace(displays: displays)
        guard let display = displays.first(where: { contains(space.axRect(fromCocoa: $0.frame), cursor) }) else {
            return nil
        }
        let frame = space.axRect(fromCocoa: display.frame)
        let action = fineMode ? fineAction(at: cursor, in: frame, portrait: display.isPortrait)
                              : normalAction(at: cursor, in: frame)
        guard let action else { return nil }
        return DragTarget(action: action, display: display)
    }

    /// 半开区间：左、上边算在里面，右、下边不算，相邻两块屏的交界只属于一块。
    private func contains(_ frame: CGRect, _ point: CGPoint) -> Bool {
        point.x >= frame.minX && point.x < frame.maxX && point.y >= frame.minY && point.y < frame.maxY
    }

    /// 按住 ⇧ 时：贴着底边分四段 → 四等分竖条；其余位置按格子 → 六分之一（横屏 3 列 × 2 行，竖屏 2 列 × 3 行，按阅读顺序）。
    private func fineAction(at p: CGPoint, in frame: CGRect, portrait: Bool) -> LayoutAction {
        let fx = min(max((p.x - frame.minX) / frame.width, 0), 0.999_999)
        let fy = min(max((p.y - frame.minY) / frame.height, 0), 0.999_999)
        if frame.maxY - p.y <= edgeThickness {
            let fourths: [LayoutAction] = [.firstFourth, .secondFourth, .thirdFourth, .fourthFourth]
            return fourths[Int(fx * 4)]
        }
        let sixths: [LayoutAction] = [.topLeftSixth, .topCenterSixth, .topRightSixth,
                                      .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth]
        let columns = portrait ? 2 : 3, rows = portrait ? 3 : 2
        let index = Int(fy * CGFloat(rows)) * columns + Int(fx * CGFloat(columns))
        return sixths[index]
    }

    /// 不按 ⇧ 时：角 → 四分之一；左右边 → 半屏（靠上、靠下四分之一段是上、下半屏）；顶边 → 最大化；
    /// 底边 → 三分之一，1/3 和 2/3 两处交界附近 → 左、右三分之二。
    private func normalAction(at p: CGPoint, in frame: CGRect) -> LayoutAction? {
        let nearLeft = p.x - frame.minX < edgeThickness
        let nearRight = frame.maxX - p.x <= edgeThickness
        let nearTop = p.y - frame.minY < edgeThickness
        let nearBottom = frame.maxY - p.y <= edgeThickness
        let inLeftCorner = p.x - frame.minX < cornerSize
        let inRightCorner = frame.maxX - p.x <= cornerSize
        let inTopCorner = p.y - frame.minY < cornerSize
        let inBottomCorner = frame.maxY - p.y <= cornerSize

        if (nearLeft && inTopCorner) || (nearTop && inLeftCorner) { return .topLeftQuarter }
        if (nearRight && inTopCorner) || (nearTop && inRightCorner) { return .topRightQuarter }
        if (nearLeft && inBottomCorner) || (nearBottom && inLeftCorner) { return .bottomLeftQuarter }
        if (nearRight && inBottomCorner) || (nearBottom && inRightCorner) { return .bottomRightQuarter }

        let fx = (p.x - frame.minX) / frame.width
        let fy = (p.y - frame.minY) / frame.height
        if nearLeft || nearRight {
            if fy < 0.25 { return .topHalf }
            if fy > 0.75 { return .bottomHalf }
            return nearLeft ? .leftHalf : .rightHalf
        }
        if nearTop { return .maximize }
        if nearBottom {
            let seam: CGFloat = 0.04
            if abs(fx - 1.0 / 3) <= seam { return .leftTwoThirds }
            if abs(fx - 2.0 / 3) <= seam { return .rightTwoThirds }
            if fx < 1.0 / 3 { return .leftThird }
            if fx > 2.0 / 3 { return .rightThird }
            return .centerThird
        }
        return nil
    }
}
