import Foundation
import Testing
import TesseraCore

@Suite("设置导入导出")
struct SettingsArchiveTests {
    var sample: SettingsArchive {
        var shortcuts = ShortcutMap.defaults
        shortcuts.clear(.restore)
        let layout = CustomLayout(id: UUID(), name: "中间一半", region: LayoutRegion(x: 0.25, y: 0, width: 0.5, height: 1),
                                  shortcut: KeyCombo(keyCode: Key.c, modifiers: ctrlOptShift))
        var preferences = Preferences.defaults
        preferences.gap = 8
        preferences.dragModifier = .option
        preferences.previewColorHex = "#FF6B5B"
        preferences.excludedBundleIDs = ["com.example.game"]
        return SettingsArchive(
            preferences: preferences, shortcuts: shortcuts, customLayouts: [layout],
            workspaces: [Workspace(id: UUID(), name: "写代码", rules: [
                WorkspaceRule(bundleID: "com.google.Chrome", appName: "Chrome", displayName: "4K Display",
                              placement: .customLayout(layout.id)),
            ], shortcut: nil)])
    }

    @Test("导出再导入，得到一样的设置")
    func roundTrip() throws {
        let archive = sample
        #expect(try SettingsArchive.decode(try archive.encoded()) == archive)
    }

    @Test("文件不是 Tessera 的设置：报「读不出来」")
    func unreadable() {
        #expect(throws: SettingsArchiveError.unreadable) {
            try SettingsArchive.decode(Data("hello".utf8))
        }
    }

    @Test("版本号不认识：报出版本号")
    func unsupportedVersion() throws {
        var json = try JSONSerialization.jsonObject(with: try sample.encoded()) as! [String: Any]
        json["version"] = 99
        let data = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: SettingsArchiveError.unsupportedVersion(99)) {
            try SettingsArchive.decode(data)
        }
    }

    @Test("缺了自定义布局和 App 组合两项：当作没有")
    func missingOptionalSections() throws {
        let archive = sample
        var json = try JSONSerialization.jsonObject(with: try archive.encoded()) as! [String: Any]
        json.removeValue(forKey: "customLayouts")
        json.removeValue(forKey: "workspaces")
        let decoded = try SettingsArchive.decode(try JSONSerialization.data(withJSONObject: json))
        #expect(decoded.customLayouts.isEmpty)
        #expect(decoded.workspaces.isEmpty)
        #expect(decoded.preferences == archive.preferences)
    }

    @Test("默认偏好和 v1 的行为一致")
    func defaultPreferences() {
        let defaults = Preferences.defaults
        #expect(defaults.dragSnappingEnabled && defaults.restoreSizeOnDragOut && defaults.edgeSwitchEnabled)
        #expect(defaults.gap == 0 && defaults.dragEdgeThickness == 8 && defaults.previewColorHex == nil)
        #expect(defaults.dragModifier == .none && defaults.excludedBundleIDs.isEmpty)
    }

    @Test("界面语言跟着导出导入；旧文件里没有这一项时当作跟随系统")
    func languagePreference() throws {
        var archive = sample
        archive.preferences.language = .chinese
        #expect(try SettingsArchive.decode(try archive.encoded()).preferences.language == .chinese)

        var json = try JSONSerialization.jsonObject(with: try archive.encoded()) as! [String: Any]
        var preferences = json["preferences"] as! [String: Any]
        preferences.removeValue(forKey: "language")
        json["preferences"] = preferences
        let decoded = try SettingsArchive.decode(try JSONSerialization.data(withJSONObject: json))
        #expect(decoded.preferences.language == .system)
        #expect(Preferences.defaults.language == .system)
    }

    @Test("「在 Dock 显示图标」跟着导出导入，默认关；旧文件里没有这一项时当作关")
    func showInDockPreference() throws {
        #expect(!Preferences.defaults.showInDock)
        var archive = sample
        archive.preferences.showInDock = true
        #expect(try SettingsArchive.decode(try archive.encoded()).preferences.showInDock)

        var json = try JSONSerialization.jsonObject(with: try archive.encoded()) as! [String: Any]
        var preferences = json["preferences"] as! [String: Any]
        preferences.removeValue(forKey: "showInDock")
        json["preferences"] = preferences
        let decoded = try SettingsArchive.decode(try JSONSerialization.data(withJSONObject: json))
        #expect(!decoded.preferences.showInDock)
    }

    @Test("界面语言对应的语言代码：跟随系统没有固定代码")
    func languageCodes() {
        #expect(AppLanguage.system.localizationCode == nil)
        #expect(AppLanguage.english.localizationCode == "en")
        #expect(AppLanguage.chinese.localizationCode == "zh-Hans")
    }
}
