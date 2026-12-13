import Foundation
import TesseraCore

/// 界面文案。文案在 Resources/<语言>.lproj/Localizable.strings 里。
/// 默认跟着系统语言走；设置里选了中文或英文时，从对应的 .lproj 取，切换后马上生效。
enum L10n {
    private static var bundle: Bundle = .main

    /// 切换界面语言。
    static func apply(_ language: AppLanguage) {
        let code = language.localizationCode ?? Bundle.main.preferredLocalizations.first ?? "en"
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"), let lproj = Bundle(path: path) {
            bundle = lproj
        } else {
            bundle = .main
        }
    }

    static func text(_ key: String) -> String {
        NSLocalizedString(key, bundle: bundle, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: text(key), arguments: args)
    }
}
