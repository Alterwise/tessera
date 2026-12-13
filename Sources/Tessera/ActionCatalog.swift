import TesseraCore

/// 动作在菜单和设置里的分组。
enum ActionGroup: String, CaseIterable, Identifiable {
    case halves, quarters, thirds, twoThirds, fourths, sixths, other, displays

    var id: String { rawValue }

    var title: String { L10n.text("group.\(rawValue)") }

    var actions: [LayoutAction] {
        switch self {
        case .halves: return [.leftHalf, .rightHalf, .topHalf, .bottomHalf]
        case .quarters: return [.topLeftQuarter, .topRightQuarter, .bottomLeftQuarter, .bottomRightQuarter]
        case .thirds: return [.leftThird, .centerThird, .rightThird]
        case .twoThirds: return [.leftTwoThirds, .centerTwoThirds, .rightTwoThirds]
        case .fourths: return [.firstFourth, .secondFourth, .thirdFourth, .fourthFourth]
        case .sixths: return [.topLeftSixth, .topCenterSixth, .topRightSixth,
                              .bottomLeftSixth, .bottomCenterSixth, .bottomRightSixth]
        case .other: return [.maximize, .center, .restore]
        case .displays: return [.nextDisplay, .previousDisplay]
        }
    }
}

extension LayoutAction {
    /// 界面上显示的动作名称。
    var title: String { L10n.text("action.\(rawValue)") }
}
