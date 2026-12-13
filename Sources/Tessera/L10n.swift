import Foundation

/// 界面文案。文案本身在 Resources/<语言>.lproj/Localizable.strings 里，跟着系统语言走。
enum L10n {
    static func text(_ key: String) -> String {
        NSLocalizedString(key, bundle: .main, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: text(key), arguments: args)
    }
}
