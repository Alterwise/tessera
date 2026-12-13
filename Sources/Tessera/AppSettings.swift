import Foundation
import Observation
import TesseraCore

/// 用户设置，存在 App 自己的 UserDefaults 里。
@MainActor
@Observable
final class AppSettings {
    private enum Key {
        static let dragSnapping = "dragSnapping.enabled"
        static let restoreSize = "dragSnapping.restoreSizeOnDragOut"
        static let excluded = "excludedApps.bundleIDs"
        static let edgeSwitch = "edgeSwitch.enabled"
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored var onShortcutsChanged: (() -> Void)?
    @ObservationIgnored var onExclusionsChanged: (() -> Void)?
    @ObservationIgnored var onEngineSettingsChanged: (() -> Void)?

    /// 拖拽贴靠总开关。
    var dragSnappingEnabled: Bool {
        didSet { defaults.set(dragSnappingEnabled, forKey: Key.dragSnapping) }
    }

    /// 把贴靠过的窗口拖走时，恢复成贴靠前的大小。
    var restoreSizeOnDragOut: Bool {
        didSet { defaults.set(restoreSizeOnDragOut, forKey: Key.restoreSize) }
    }

    /// 边缘换屏：贴边的窗口再按同一个快捷键时挪到相邻的屏。
    var edgeSwitchEnabled: Bool {
        didSet {
            defaults.set(edgeSwitchEnabled, forKey: Key.edgeSwitch)
            onEngineSettingsChanged?()
        }
    }

    /// 排除的 App（Bundle ID）。它们在最前面时快捷键让出来，拖拽对它们的窗口也不生效。
    var excludedBundleIDs: [String] {
        didSet {
            defaults.set(excludedBundleIDs, forKey: Key.excluded)
            onExclusionsChanged?()
        }
    }

    var shortcuts: ShortcutMap {
        didSet {
            ShortcutStorage.save(shortcuts, to: defaults)
            onShortcutsChanged?()
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Key.dragSnapping: true, Key.restoreSize: true, Key.edgeSwitch: true])
        dragSnappingEnabled = defaults.bool(forKey: Key.dragSnapping)
        restoreSizeOnDragOut = defaults.bool(forKey: Key.restoreSize)
        edgeSwitchEnabled = defaults.bool(forKey: Key.edgeSwitch)
        excludedBundleIDs = defaults.stringArray(forKey: Key.excluded) ?? []
        shortcuts = ShortcutStorage.load(from: defaults)
    }

    func isExcluded(_ bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else { return false }
        return excludedBundleIDs.contains(bundleIdentifier)
    }
}
