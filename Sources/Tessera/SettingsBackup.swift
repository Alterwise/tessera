import AppKit
import TesseraCore
import UniformTypeIdentifiers

/// 设置导出成 JSON 文件、从文件导入。
@MainActor
enum SettingsBackup {
    static func export(_ settings: AppSettings) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Tessera Settings.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.archive.encoded().write(to: url, options: .atomic)
        } catch {
            show(L10n.text("settings.backup.exportFailed"), error.localizedDescription)
        }
    }

    static func importInto(_ settings: AppSettings) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let archive: SettingsArchive
        do {
            archive = try SettingsArchive.decode(try Data(contentsOf: url))
        } catch SettingsArchiveError.unsupportedVersion(let version) {
            show(L10n.text("settings.backup.importFailed"), L10n.format("settings.backup.unsupported", version))
            return
        } catch {
            show(L10n.text("settings.backup.importFailed"), L10n.text("settings.backup.unreadable"))
            return
        }
        let confirm = NSAlert()
        confirm.messageText = L10n.text("settings.backup.confirmTitle")
        confirm.informativeText = L10n.text("settings.backup.confirmText")
        confirm.addButton(withTitle: L10n.text("settings.backup.confirmImport"))
        confirm.addButton(withTitle: L10n.text("settings.backup.cancel"))
        guard confirm.runModal() == .alertFirstButtonReturn else { return }
        settings.apply(archive)
    }

    private static func show(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.alertStyle = .warning
        alert.runModal()
    }
}
