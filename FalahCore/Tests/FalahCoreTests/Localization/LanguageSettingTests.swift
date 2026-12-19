import Foundation
import Testing

@testable import FalahCore

@Suite struct LanguageSettingTests {
    static func freshDefaults() -> UserDefaults {
        let name = "language-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func nothingIsSavedOnAFreshInstall() {
        #expect(LanguageSetting.saved(in: Self.freshDefaults()) == nil)
    }

    @Test func savesAndLoads() {
        let defaults = Self.freshDefaults()
        LanguageSetting.save(.english, to: defaults)
        #expect(LanguageSetting.saved(in: defaults) == .english)
        LanguageSetting.save(.arabic, to: defaults)
        #expect(LanguageSetting.saved(in: defaults) == .arabic)
    }

    @Test func anUnknownValueReadsAsNotChosen() {
        let defaults = Self.freshDefaults()
        defaults.set("fr", forKey: LanguageSetting.key)
        #expect(LanguageSetting.saved(in: defaults) == nil)
    }

    @Test func theSavedChoiceWinsOverThePhone() {
        #expect(LanguageSetting.resolve(saved: .arabic, preferred: ["en-US"]) == .arabic)
        #expect(LanguageSetting.resolve(saved: .english, preferred: ["ar-SA"]) == .english)
    }

    @Test func withoutAChoiceArabicUnlessThePhoneIsInEnglish() {
        #expect(LanguageSetting.resolve(saved: nil, preferred: ["ar-SA", "en-US"]) == .arabic)
        #expect(LanguageSetting.resolve(saved: nil, preferred: ["en-GB"]) == .english)
        #expect(LanguageSetting.resolve(saved: nil, preferred: ["fr-FR", "en-US"]) == .arabic)
        #expect(LanguageSetting.resolve(saved: nil, preferred: []) == .arabic)
    }

    @Test func currentReadsTheDefaults() {
        let defaults = Self.freshDefaults()
        #expect(LanguageSetting.current(in: defaults, preferred: ["en-US"]) == .english)
        LanguageSetting.save(.arabic, to: defaults)
        #expect(LanguageSetting.current(in: defaults, preferred: ["en-US"]) == .arabic)
    }

    @Test func eachLanguageIsNamedInItself() {
        #expect(AppLanguage.arabic.nativeName == "العربية")
        #expect(AppLanguage.english.nativeName == "English")
        #expect(AppLanguage.arabic.other == .english)
        #expect(AppLanguage.english.other == .arabic)
    }

    @Test func words() {
        let arabic = Words(.arabic)
        let english = Words(.english)
        #expect(arabic.languageTitle == "اختر لغة التطبيق")
        #expect(english.languageTitle == "Choose the app language")
        #expect(arabic.languageSubtitle == "يمكنك تغييرها في أي وقت من الإعدادات.")
        #expect(english.languageSubtitle == "You can change it any time in Settings.")
        #expect(arabic.continueButton == "متابعة")
        #expect(english.continueButton == "Continue")
        #expect(arabic.languageRow == "اللغة")
        #expect(english.languageRow == "Language")
    }
}
