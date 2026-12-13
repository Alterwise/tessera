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
        // TODO(tdd): 待实现
        nil
    }
}
