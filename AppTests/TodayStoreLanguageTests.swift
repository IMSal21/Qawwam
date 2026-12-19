import Foundation
import FalahCore
import Testing

@testable import Falah

@MainActor
@Suite struct TodayStoreLanguageTests {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let defaults = UserDefaults(suiteName: UUID().uuidString)!
    let system = UserDefaults(suiteName: UUID().uuidString)!
    let now: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: 10, hour: 15, minute: 20))!
    }()

    private func makeStore() throws -> TodayStore {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent("prayer-log.json"))
        let now = now
        return TodayStore(
            store: file, defaults: defaults, words: Words(LanguageSetting.current(in: defaults, preferred: ["ar"])),
            clock: { now }, systemLanguages: system)
    }

    @Test func switchingToEnglishRedrawsTheScreensAndIsSaved() throws {
        let store = try makeStore()
        store.finishOnboarding(city: SaudiCities.riyadh, reasons: [])
        #expect(store.words.language == .arabic)
        #expect(store.state.gregorianLine.hasSuffix("الرياض"))

        store.setLanguage(.english)

        #expect(store.words.language == .english)
        #expect(store.state.gregorianLine.hasSuffix("Riyadh"))
        #expect(store.profileState.cityText == "Riyadh")
        #expect(LanguageSetting.saved(in: defaults) == .english)
        #expect(system.stringArray(forKey: "AppleLanguages") == ["en"])
        #expect(try makeStore().words.language == .english)
    }

    @Test func switchingBackToArabic() throws {
        let store = try makeStore()
        store.setLanguage(.english)
        store.setLanguage(.arabic)
        #expect(store.words.language == .arabic)
        #expect(store.state.gregorianLine.hasSuffix("الرياض"))
        #expect(LanguageSetting.saved(in: defaults) == .arabic)
    }

    @Test func confirmingTheShownLanguageSavesIt() throws {
        let store = try makeStore()
        #expect(LanguageSetting.saved(in: defaults) == nil)
        store.setLanguage(.arabic)
        #expect(LanguageSetting.saved(in: defaults) == .arabic)
    }
}
