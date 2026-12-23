import Foundation

/// 界面语言。
public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    case system
    case english = "en"
    case chinese = "zh-Hans"

    /// 对应的 .lproj 语言代码；跟随系统时为 nil。
    public var localizationCode: String? {
        self == .system ? nil : rawValue
    }
}

/// 除快捷键、自定义布局、App 组合以外的偏好设置。
public struct Preferences: Codable, Equatable, Sendable {
    public var dragSnappingEnabled: Bool
    public var restoreSizeOnDragOut: Bool
    public var edgeSwitchEnabled: Bool
    public var gap: Double
    public var dragEdgeThickness: Double
    /// #RRGGBB；nil 表示跟系统强调色。
    public var previewColorHex: String?
    public var previewOpacity: Double
    public var dragModifier: DragModifier
    public var excludedBundleIDs: [String]
    public var language: AppLanguage
    /// 在 Dock 显示图标。
    public var showInDock: Bool

    public static var defaults: Preferences {
        Preferences(dragSnappingEnabled: true, restoreSizeOnDragOut: true, edgeSwitchEnabled: true, gap: 0,
                    dragEdgeThickness: 8, previewColorHex: nil, previewOpacity: 0.22, dragModifier: .none, excludedBundleIDs: [])
    }

    public init(dragSnappingEnabled: Bool, restoreSizeOnDragOut: Bool, edgeSwitchEnabled: Bool, gap: Double,
                dragEdgeThickness: Double, previewColorHex: String?, previewOpacity: Double,
                dragModifier: DragModifier, excludedBundleIDs: [String], language: AppLanguage = .system,
                showInDock: Bool = false) {
        self.dragSnappingEnabled = dragSnappingEnabled
        self.restoreSizeOnDragOut = restoreSizeOnDragOut
        self.edgeSwitchEnabled = edgeSwitchEnabled
        self.gap = gap
        self.dragEdgeThickness = dragEdgeThickness
        self.previewColorHex = previewColorHex
        self.previewOpacity = previewOpacity
        self.dragModifier = dragModifier
        self.excludedBundleIDs = excludedBundleIDs
        self.language = language
        self.showInDock = showInDock
    }

    private enum CodingKeys: String, CodingKey {
        case dragSnappingEnabled, restoreSizeOnDragOut, edgeSwitchEnabled, gap, dragEdgeThickness
        case previewColorHex, previewOpacity, dragModifier, excludedBundleIDs, language, showInDock
    }

    /// 旧文件里没有界面语言这一项时当作跟随系统，没有「在 Dock 显示图标」时当作关。
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dragSnappingEnabled = try c.decode(Bool.self, forKey: .dragSnappingEnabled)
        restoreSizeOnDragOut = try c.decode(Bool.self, forKey: .restoreSizeOnDragOut)
        edgeSwitchEnabled = try c.decode(Bool.self, forKey: .edgeSwitchEnabled)
        gap = try c.decode(Double.self, forKey: .gap)
        dragEdgeThickness = try c.decode(Double.self, forKey: .dragEdgeThickness)
        previewColorHex = try c.decodeIfPresent(String.self, forKey: .previewColorHex)
        previewOpacity = try c.decode(Double.self, forKey: .previewOpacity)
        dragModifier = try c.decode(DragModifier.self, forKey: .dragModifier)
        excludedBundleIDs = try c.decode([String].self, forKey: .excludedBundleIDs)
        language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        showInDock = try c.decodeIfPresent(Bool.self, forKey: .showInDock) ?? false
    }
}

public enum SettingsArchiveError: Error, Equatable {
    /// 文件不是 Tessera 的设置，或者坏了。
    case unreadable
    /// 文件的版本号这个 Tessera 不认识（多半是更新的版本导出的）。
    case unsupportedVersion(Int)
}

/// 导出 / 导入用的全部设置。
public struct SettingsArchive: Codable, Equatable, Sendable {
    public static let currentVersion = 1

    public var version: Int
    public var preferences: Preferences
    public var shortcuts: ShortcutMap
    public var customLayouts: [CustomLayout]
    public var workspaces: [Workspace]

    public init(preferences: Preferences, shortcuts: ShortcutMap, customLayouts: [CustomLayout], workspaces: [Workspace]) {
        self.version = Self.currentVersion
        self.preferences = preferences
        self.shortcuts = shortcuts
        self.customLayouts = customLayouts
        self.workspaces = workspaces
    }

    private enum CodingKeys: String, CodingKey {
        case version, preferences, shortcuts, customLayouts, workspaces
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        guard version == Self.currentVersion else { throw SettingsArchiveError.unsupportedVersion(version) }
        preferences = try container.decode(Preferences.self, forKey: .preferences)
        shortcuts = try container.decode(ShortcutMap.self, forKey: .shortcuts)
        customLayouts = try container.decodeIfPresent([CustomLayout].self, forKey: .customLayouts) ?? []
        workspaces = try container.decodeIfPresent([Workspace].self, forKey: .workspaces) ?? []
    }

    /// 写成排好版的 JSON，方便人看。
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> SettingsArchive {
        do {
            return try JSONDecoder().decode(SettingsArchive.self, from: data)
        } catch let error as SettingsArchiveError {
            throw error
        } catch {
            throw SettingsArchiveError.unreadable
        }
    }
}
