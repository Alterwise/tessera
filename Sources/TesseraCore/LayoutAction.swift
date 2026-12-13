/// Tessera 能对窗口做的 29 个动作。
public enum LayoutAction: String, CaseIterable, Codable, Sendable {
    // 半屏
    case leftHalf, rightHalf, topHalf, bottomHalf
    // 四分之一
    case topLeftQuarter, topRightQuarter, bottomLeftQuarter, bottomRightQuarter
    // 三分之一
    case leftThird, centerThird, rightThird
    // 三分之二
    case leftTwoThirds, centerTwoThirds, rightTwoThirds
    // 四等分竖条（从左到右）
    case firstFourth, secondFourth, thirdFourth, fourthFourth
    // 六分之一（3 列 × 2 行）
    case topLeftSixth, topCenterSixth, topRightSixth
    case bottomLeftSixth, bottomCenterSixth, bottomRightSixth
    // 其他
    case maximize, center, restore
    // 换屏
    case nextDisplay, previousDisplay
}
