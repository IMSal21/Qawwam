import FalahCore
import SwiftUI

@main
struct FalahApp: App {
    @State private var store: TodayStore
    /// Handles the «صلّيت» button on the Fajr follow-up notification.
    @UIApplicationDelegateAdaptor(FajrNotificationDelegate.self) private var notificationDelegate

    init() {
        Theme.registerFonts()
        _store = State(initialValue: Self.makeStore())
    }

    var body: some Scene {
        WindowGroup {
            // The language chosen in the app (Arabic unless the phone is in English, until one is chosen). Switching
            // it in the settings flips the direction and words of every screen at once.
            RootView(store: store)
                .environment(\.layoutDirection, store.words.language == .arabic ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: store.words.language.rawValue))
        }
    }

    /// The real store, or for UI tests a fixed time (`-FalahNow`) and a seeded scene (`-FalahScene mockup`)
    /// or a fresh install that shows onboarding (`-FalahScene fresh`, cleared by `-FalahReset YES`).
    @MainActor
    private static func makeStore() -> TodayStore {
        let arguments = UserDefaults.standard
        let fixedNow = arguments.string(forKey: "FalahNow").flatMap { ISO8601DateFormatter().date(from: $0) }
        let clock: @MainActor () -> Date = { fixedNow ?? Date() }

        if arguments.string(forKey: "FalahScene") == "mockup", let fixedNow {
            let (store, defaults) = DemoScene.mockup(now: fixedNow)
            let words = Words(LanguageSetting.current(in: defaults))
            return TodayStore(store: store, defaults: defaults, words: words, clock: clock)
        }
        if arguments.string(forKey: "FalahScene") == "fresh" {
            let (store, defaults) = DemoScene.fresh(reset: arguments.bool(forKey: "FalahReset"))
            let words = Words(LanguageSetting.current(in: defaults))
            return TodayStore(store: store, defaults: defaults, words: words, clock: clock)
        }

        let folder =
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: TodayStore.appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent(SharedStorage.logFileName))
        let defaults = UserDefaults(suiteName: TodayStore.appGroup) ?? .standard
        let words = Words(LanguageSetting.current(in: defaults))
        return TodayStore(
            store: file, defaults: defaults, words: words, clock: clock,
            fajrAlarmScheduler: FajrAlarmSchedulers.system(), systemLanguages: .standard)
    }
}
