import Foundation

extension AppLanguage {
    /// The language's name in itself, so anyone can find theirs: "العربية", "English".
    public var nativeName: String {
        switch self {
        case .arabic: "العربية"
        case .english: "English"
        }
    }

    /// The other language, for showing a line in both.
    public var other: AppLanguage { self == .arabic ? .english : .arabic }
}

/// The language chosen in the app, saved in the App Group's defaults so the widgets and notifications use it
/// too. Until one is chosen the app follows the phone: English if the phone's first language is English,
/// Arabic otherwise.
public enum LanguageSetting {
    static let key = "appLanguage"

    public static func saved(in defaults: UserDefaults) -> AppLanguage? {
        defaults.string(forKey: key).flatMap(AppLanguage.init(rawValue:))
    }

    public static func save(_ language: AppLanguage, to defaults: UserDefaults) {
        defaults.set(language.rawValue, forKey: key)
    }

    public static func resolve(saved: AppLanguage?, preferred: [String]) -> AppLanguage {
        if let saved { return saved }
        return preferred.first?.hasPrefix("en") == true ? .english : .arabic
    }

    /// The language to show now: the saved choice, or the phone's.
    /// `preferred` is the phone's languages unless a test gives its own.
    public static func current(in defaults: UserDefaults, preferred: [String]? = nil) -> AppLanguage {
        resolve(saved: saved(in: defaults), preferred: preferred ?? Locale.preferredLanguages)
    }
}

/// Words for choosing the language, on the first onboarding step and in the settings.
extension Words {
    public var languageTitle: String { pick("اختر لغة التطبيق", "Choose the app language") }
    public var languageSubtitle: String {
        pick(
            "يمكنك تغييرها في أي وقت من الإعدادات.", "You can change it any time in Settings.")
    }
    public var continueButton: String { pick("متابعة", "Continue") }
    public var languageRow: String { pick("اللغة", "Language") }
}
