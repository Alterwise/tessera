import CoreGraphics

/// 窗口引擎：把「对这扇窗口执行某动作」变成窗口最后的位置和大小。
/// 记住每扇窗口被贴靠之前的框（只在内存里），供「还原」和「拖走恢复原尺寸」用。
public final class WindowEngine {
    /// 一扇窗口被 Tessera 贴靠的记录：贴靠前的框，和 Tessera 最后一次把它摆成的框。
    private struct SnapRecord {
        var original: CGRect
        var snapped: CGRect
    }
    private var records: [AnyHashable: SnapRecord] = [:]

    /// 边缘换屏：窗口已经在贴边的布局上时，往边缘方向再按同一个动作，挪到相邻的屏并换成镜像布局。
    public var edgeSwitchEnabled = true

    /// 窗口间距（点）：窗口和屏幕边缘之间、相邻窗口之间都留这么宽。居中不受影响。
    public var gap: CGFloat = 0

    public init() {}

    /// 对窗口执行动作。targetDisplay 为 nil 时用窗口当前所在的屏（面积占得多的那块）。
    public func perform(_ action: LayoutAction, on window: WindowHandle, displays: [Display], targetDisplay: Display? = nil) {
        let space = CoordinateSpace(displays: displays)
        guard let display = targetDisplay ?? space.display(containing: window.frame, among: displays) else { return }
        let visible = space.axRect(fromCocoa: display.visibleFrame)
        let before = window.frame
        switch action {
        case .restore:
            guard let record = records.removeValue(forKey: window.identity) else { return }
            window.setFrame(record.original)
            return
        case .center:
            window.setFrame(centered(before.size, in: visible))
        case .nextDisplay, .previousDisplay:
            let ordered = displays.sorted { ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY) }
            guard ordered.count > 1, let index = ordered.firstIndex(of: display) else { return }
            let step = action == .nextDisplay ? 1 : -1
            let destination = ordered[(index + step + ordered.count) % ordered.count]
            let target = space.axRect(fromCocoa: destination.visibleFrame)
            place(window, at: mapped(before, from: visible, to: target), within: target)
        default:
            guard let cell = action.gridCell(portrait: display.isPortrait) else { return }
            let target = withGap(cell.rect(in: visible), in: visible)
            if edgeSwitchEnabled, targetDisplay == nil, before.isClose(to: target, tolerance: 3) {
                // 已经在这个布局上：往贴着的边的方向找相邻的屏，换成镜像布局；找不到就不动。
                for direction in action.edgeDirections {
                    guard let next = space.neighbor(of: display, toward: direction, among: displays) else { continue }
                    let mirrored = action.mirrored(for: direction)
                    guard let nextCell = mirrored.gridCell(portrait: next.isPortrait) else { continue }
                    let nextVisible = space.axRect(fromCocoa: next.visibleFrame)
                    place(window, at: withGap(nextCell.rect(in: nextVisible), in: nextVisible), within: nextVisible)
                    remember(window, before: before)
                    return
                }
            }
            place(window, at: target, within: visible)
        }
        remember(window, before: before)
    }

    /// 记下贴靠前的框。窗口还停在 Tessera 上次摆的位置时，说明是连着贴靠，保留最早的那个框；
    /// 否则（没记录，或者贴靠后被别的方式挪过）从现在的框重新记。
    private func remember(_ window: WindowHandle, before: CGRect) {
        let after = window.frame
        if var record = records[window.identity], record.snapped == before {
            record.snapped = after
            records[window.identity] = record
        } else {
            records[window.identity] = SnapRecord(original: before, snapped: after)
        }
    }

    /// 把窗口设成 target。App 不肯缩到那么小时（有最小尺寸），按实际大小重新对齐：
    /// 目标贴着屏幕哪一侧，就贴着哪一侧；两侧都不贴，就以目标中心为中心；最后保证不伸出可用区域。
    private func place(_ window: WindowHandle, at target: CGRect, within visible: CGRect) {
        window.setFrame(target)
        let actual = window.frame
        guard actual.size != target.size else { return }

        func align(_ length: CGFloat, targetMin: CGFloat, targetMax: CGFloat, areaMin: CGFloat, areaMax: CGFloat) -> CGFloat {
            var start: CGFloat
            if targetMin <= areaMin {
                start = targetMin
            } else if targetMax >= areaMax {
                start = targetMax - length
            } else {
                start = ((targetMin + targetMax) / 2 - length / 2).rounded()
            }
            start = min(start, areaMax - length)
            return max(start, areaMin)
        }

        let x = align(actual.width, targetMin: target.minX, targetMax: target.maxX, areaMin: visible.minX, areaMax: visible.maxX)
        let y = align(actual.height, targetMin: target.minY, targetMax: target.maxY, areaMin: visible.minY, areaMax: visible.maxY)
        let corrected = CGRect(x: x, y: y, width: actual.width, height: actual.height)
        if corrected != actual {
            window.setFrame(corrected)
        }
    }

    /// 按比例把 frame 从一块区域换算到另一块区域：相对位置和相对大小不变。
    private func mapped(_ frame: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        let sx = target.width / source.width, sy = target.height / source.height
        let x0 = target.minX + ((frame.minX - source.minX) * sx).rounded()
        let y0 = target.minY + ((frame.minY - source.minY) * sy).rounded()
        let width = min((frame.width * sx).rounded(), target.width)
        let height = min((frame.height * sy).rounded(), target.height)
        return CGRect(x: x0, y: y0, width: width, height: height)
    }

    /// 留出间距：贴着可用区域边缘的那一侧缩进一整个间距，挨着别的格子的那一侧缩进半个，
    /// 这样相邻两块之间正好隔一个间距。
    func withGap(_ rect: CGRect, in area: CGRect) -> CGRect {
        guard gap > 0 else { return rect }
        func inset(_ edge: CGFloat, _ areaEdge: CGFloat) -> CGFloat {
            abs(edge - areaEdge) < 0.5 ? gap : gap / 2
        }
        let left = inset(rect.minX, area.minX), right = inset(rect.maxX, area.maxX)
        let top = inset(rect.minY, area.minY), bottom = inset(rect.maxY, area.maxY)
        return CGRect(x: rect.minX + left, y: rect.minY + top,
                      width: rect.width - left - right, height: rect.height - top - bottom)
    }

    /// 大小不变放到 area 正中；比 area 大的边缩到 area 那么大。
    private func centered(_ size: CGSize, in area: CGRect) -> CGRect {
        let width = min(size.width, area.width)
        let height = min(size.height, area.height)
        return CGRect(x: (area.midX - width / 2).rounded(), y: (area.midY - height / 2).rounded(),
                      width: width, height: height)
    }

    /// 按百分比把窗口摆到某块屏的可用区域上（自定义布局、App 组合用）。targetDisplay 为 nil 时用窗口所在的屏。
    public func perform(region: LayoutRegion, on window: WindowHandle, displays: [Display], targetDisplay: Display? = nil) {
        let space = CoordinateSpace(displays: displays)
        guard let display = targetDisplay ?? space.display(containing: window.frame, among: displays) else { return }
        let visible = space.axRect(fromCocoa: display.visibleFrame)
        let before = window.frame
        place(window, at: withGap(region.clamped.rect(in: visible), in: visible), within: visible)
        remember(window, before: before)
    }

    /// 某个布局动作在某块屏上的目标框（辅助功能坐标），给拖拽预览用。居中、还原、换屏没有固定目标，返回 nil。
    public func previewFrame(for action: LayoutAction, on display: Display, displays: [Display]) -> CGRect? {
        guard let cell = action.gridCell(portrait: display.isPortrait) else { return nil }
        let visible = CoordinateSpace(displays: displays).axRect(fromCocoa: display.visibleFrame)
        return withGap(cell.rect(in: visible), in: visible)
    }

    /// 把已贴靠的窗口拖走时，它应该恢复成的框（辅助功能坐标），鼠标仍在标题栏里同样的相对位置。
    /// 窗口没被 Tessera 贴靠过、或者贴靠后已经被别的方式改过，返回 nil。
    public func unsnapFrame(for window: WindowHandle, cursor: CGPoint) -> CGRect? {
        let frame = window.frame
        // 拖动一开始窗口已经跟着鼠标挪了，所以只比大小：大小还是 Tessera 摆的那样，才算贴靠状态。
        guard let record = records[window.identity], record.snapped.size == frame.size, frame.width > 0 else {
            return nil
        }
        records[window.identity] = nil
        let ratio = (cursor.x - frame.minX) / frame.width
        let x = (cursor.x - ratio * record.original.width).rounded()
        return CGRect(x: x, y: frame.minY, width: record.original.width, height: record.original.height)
    }
}
