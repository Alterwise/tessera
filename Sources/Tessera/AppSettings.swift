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
        static let gap = "layout.gap"
        static let edgeThickness = "drag.edgeThickness"
        static let previewColor = "drag.previewColor"
        static let previewOpacity = "drag.previewOpacity"
        static let dragModifier = "drag.modifier"
        static let language = "app.language"
        static let showInDock = "app.showInDock"
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored var onShortcutsChanged: (() -> Void)?
    @ObservationIgnored var onExclusionsChanged: (() -> Void)?
    @ObservationIgnored var onEngineSettingsChanged: (() -> Void)?
    @ObservationIgnored var onLanguageChanged: (() -> Void)?
    @ObservationIgnored var onShowInDockChanged: (() -> Void)?

    /// 界面语言：跟随系统、中文、英文。
    var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Key.language)
            L10n.apply(language)
            onLanguageChanged?()
        }
    }

    /// 在 Dock 显示图标（⌘Tab 里也会有），默认关。
    var showInDock: Bool {
        didSet {
            defaults.set(showInDock, forKey: Key.showInDock)
            // 导入设置时值没变就不用再切一次。
            if showInDock != oldValue { onShowInDockChanged?() }
        }
    }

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

    /// 窗口间距（点），0～40。
    var gap: Double {
        didSet {
            defaults.set(gap, forKey: Key.gap)
            onEngineSettingsChanged?()
        }
    }

    /// 拖拽时离屏幕边多近算碰到边（点），4～24。
    var dragEdgeThickness: Double {
        didSet { defaults.set(dragEdgeThickness, forKey: Key.edgeThickness) }
    }

    /// 预览框颜色，#RRGGBB；nil 表示跟系统强调色。
    var previewColorHex: String? {
        didSet { defaults.set(previewColorHex, forKey: Key.previewColor) }
    }

    /// 预览框填充的不透明度，0.1～0.6。
    var previewOpacity: Double {
        didSet { defaults.set(previewOpacity, forKey: Key.previewOpacity) }
    }

    /// 拖拽贴靠要不要按住某个键。
    var dragModifier: DragModifier {
        didSet { defaults.set(dragModifier.rawValue, forKey: Key.dragModifier) }
    }

    /// 排除的 App（Bundle ID）。它们在最前面时快捷键让出来，拖拽对它们的窗口也不生效。
    var excludedBundleIDs: [String] {
        didSet {
            defaults.set(excludedBundleIDs, forKey: Key.excluded)
            onExclusionsChanged?()
        }
    }

    /// 自定义布局。
    var customLayouts: [CustomLayout] {
        didSet {
            CustomLayoutStorage.save(customLayouts, to: defaults)
            onShortcutsChanged?()
        }
    }

    /// App 组合。
    var workspaces: [Workspace] {
        didSet {
            WorkspaceStorage.save(workspaces, to: defaults)
            onShortcutsChanged?()
        }
    }

    /// 三类快捷键放在一起：查撞键、注册全局快捷键。
    var registry: ShortcutRegistry {
        ShortcutRegistry(shortcuts: shortcuts, customLayouts: customLayouts, workspaces: workspaces)
    }

    /// 快捷键属于谁，显示给用户看的名字。
    func title(of owner: ShortcutOwner) -> String {
        switch owner {
        case let .action(action): return action.title
        case let .customLayout(id): return customLayouts.first { $0.id == id }?.name ?? "?"
        case let .workspace(id): return workspaces.first { $0.id == id }?.name ?? "?"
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
        defaults.register(defaults: [Key.dragSnapping: true, Key.restoreSize: true, Key.edgeSwitch: true,
                                     Key.gap: 0.0, Key.edgeThickness: 8.0, Key.previewOpacity: 0.22])
        dragSnappingEnabled = defaults.bool(forKey: Key.dragSnapping)
        restoreSizeOnDragOut = defaults.bool(forKey: Key.restoreSize)
        edgeSwitchEnabled = defaults.bool(forKey: Key.edgeSwitch)
        gap = min(max(defaults.double(forKey: Key.gap), 0), 40)
        dragEdgeThickness = min(max(defaults.double(forKey: Key.edgeThickness), 4), 24)
        previewColorHex = defaults.string(forKey: Key.previewColor)
        previewOpacity = min(max(defaults.double(forKey: Key.previewOpacity), 0.1), 0.6)
        dragModifier = DragModifier(rawValue: defaults.string(forKey: Key.dragModifier) ?? "") ?? .none
        let savedLanguage = AppLanguage(rawValue: defaults.string(forKey: Key.language) ?? "") ?? .system
        language = savedLanguage
        L10n.apply(savedLanguage)
        showInDock = defaults.bool(forKey: Key.showInDock)
        excludedBundleIDs = defaults.stringArray(forKey: Key.excluded) ?? []
        shortcuts = ShortcutStorage.load(from: defaults)
        customLayouts = CustomLayoutStorage.load(from: defaults)
        workspaces = WorkspaceStorage.load(from: defaults)
    }

    /// 导出用：现在的全部设置。
    var archive: SettingsArchive {
        SettingsArchive(
            preferences: Preferences(
                dragSnappingEnabled: dragSnappingEnabled, restoreSizeOnDragOut: restoreSizeOnDragOut,
                edgeSwitchEnabled: edgeSwitchEnabled, gap: gap, dragEdgeThickness: dragEdgeThickness,
                previewColorHex: previewColorHex, previewOpacity: previewOpacity, dragModifier: dragModifier,
                excludedBundleIDs: excludedBundleIDs, language: language, showInDock: showInDock),
            shortcuts: shortcuts, customLayouts: customLayouts, workspaces: workspaces)
    }

    /// 导入：用文件里的设置覆盖现在的。
    func apply(_ archive: SettingsArchive) {
        let p = archive.preferences
        dragSnappingEnabled = p.dragSnappingEnabled
        restoreSizeOnDragOut = p.restoreSizeOnDragOut
        edgeSwitchEnabled = p.edgeSwitchEnabled
        gap = min(max(p.gap, 0), 40)
        dragEdgeThickness = min(max(p.dragEdgeThickness, 4), 24)
        previewColorHex = p.previewColorHex
        previewOpacity = min(max(p.previewOpacity, 0.1), 0.6)
        dragModifier = p.dragModifier
        excludedBundleIDs = p.excludedBundleIDs
        language = p.language
        showInDock = p.showInDock
        customLayouts = archive.customLayouts
        workspaces = archive.workspaces
        shortcuts = archive.shortcuts
    }

    func isExcluded(_ bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else { return false }
        return excludedBundleIDs.contains(bundleIdentifier)
    }
}
