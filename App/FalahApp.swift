import FalahCore
import SwiftUI

@main
struct FalahApp: App {
    /// Arabic unless the phone's first language is English.
    private let language: AppLanguage =
        Locale.preferredLanguages.first?.hasPrefix("en") == true ? .english : .arabic
    @State private var store: TodayStore
    /// Handles the «صلّيت» button on the Fajr follow-up notification.
    @UIApplicationDelegateAdaptor(FajrNotificationDelegate.self) private var notificationDelegate

    init() {
        Theme.registerFonts()
        let words = Words(language)
        _store = State(initialValue: Self.makeStore(words: words))
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .environment(\.layoutDirection, language == .arabic ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: language.rawValue))
        }
    }

    /// The real store, or for UI tests a fixed time (`-FalahNow`) and a seeded scene (`-FalahScene mockup`)
    /// or a fresh install that shows onboarding (`-FalahScene fresh`, cleared by `-FalahReset YES`).
    @MainActor
    private static func makeStore(words: Words) -> TodayStore {
        let arguments = UserDefaults.standard
        let fixedNow = arguments.string(forKey: "FalahNow").flatMap { ISO8601DateFormatter().date(from: $0) }
        let clock: @MainActor () -> Date = { fixedNow ?? Date() }

        if arguments.string(forKey: "FalahScene") == "mockup", let fixedNow {
            let (store, defaults) = DemoScene.mockup(now: fixedNow)
            return TodayStore(store: store, defaults: defaults, words: words, clock: clock)
        }
        if arguments.string(forKey: "FalahScene") == "fresh" {
            let (store, defaults) = DemoScene.fresh(reset: arguments.bool(forKey: "FalahReset"))
            return TodayStore(store: store, defaults: defaults, words: words, clock: clock)
        }

        let folder =
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: TodayStore.appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent(SharedStorage.logFileName))
        let defaults = UserDefaults(suiteName: TodayStore.appGroup) ?? .standard
        return TodayStore(
            store: file, defaults: defaults, words: words, clock: clock,
            fajrAlarmScheduler: FajrAlarmSchedulers.system())
    }
}
