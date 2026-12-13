import CoreGraphics

/// 窗口引擎：把「对这扇窗口执行某动作」变成窗口最后的位置和大小。
/// 记住每扇窗口被贴靠之前的框（只在内存里），供「还原」和「拖走恢复原尺寸」用。
public final class WindowEngine {
    public init() {}

    /// 对窗口执行动作。targetDisplay 为 nil 时用窗口当前所在的屏（面积占得多的那块）。
    public func perform(_ action: LayoutAction, on window: WindowHandle, displays: [Display], targetDisplay: Display? = nil) {
        guard let display = targetDisplay ?? displays.first, let cell = action.gridCell else { return }
        let space = CoordinateSpace(displays: displays)
        let visible = space.axRect(fromCocoa: display.visibleFrame)
        window.setFrame(cell.rect(in: visible))
    }

    /// 某个布局动作在某块屏上的目标框（辅助功能坐标），给拖拽预览用。居中、还原、换屏没有固定目标，返回 nil。
    public func previewFrame(for action: LayoutAction, on display: Display, displays: [Display]) -> CGRect? {
        // TODO(tdd): 待实现
        nil
    }

    /// 把已贴靠的窗口拖走时，它应该恢复成的框（辅助功能坐标），鼠标仍在标题栏里同样的相对位置。
    /// 窗口没被 Tessera 贴靠过、或者贴靠后已经被别的方式改过，返回 nil。
    public func unsnapFrame(for window: WindowHandle, cursor: CGPoint) -> CGRect? {
        // TODO(tdd): 待实现
        nil
    }
}
