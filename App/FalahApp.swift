import AuthenticationServices
import Combine
import FalahCore
import SwiftUI

@main
struct FalahApp: App {
    @State private var store: TodayStore
    @Environment(\.scenePhase) private var scenePhase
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
                .alert(store.words.signInFailed, isPresented: $store.signInFailed) {
                    Button(store.words.ok, role: .cancel) {}
                }
                // Signs out on the phone if the user stopped using Sign in with Apple for the app in Settings.
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active { Task { await store.checkSignIn() } }
                }
                .onReceive(
                    NotificationCenter.default.publisher(for: ASAuthorizationAppleIDProvider.credentialRevokedNotification)
                ) { _ in
                    Task { await store.checkSignIn() }
                }
        }
    }

    /// Sign in with Apple with the backup in Firebase, once `GoogleService-Info.plist` is in the app. Until then
    /// release builds offer no sign-in, and debug builds use a cloud kept in memory. UI test scenes always use
    /// the in-memory cloud; `-FalahApple YES` in a debug build tries Apple's real sheet with it.
    @MainActor private static func accountService(_ arguments: UserDefaults) -> AccountService? {
        func apple(_ backend: CloudBackend) -> AccountService {
            AppleAccountService(authorizer: SystemAppleAuthorizer(), backend: backend)
        }
        #if DEBUG
            if arguments.string(forKey: "FalahScene") != nil { return InMemoryAccountService(account: DemoScene.account) }
            if arguments.bool(forKey: "FalahApple") { return apple(InMemoryCloudBackend()) }
        #endif
        if FirebaseCloudBackend.configure() { return apple(FirebaseCloudBackend()) }
        #if DEBUG
            return InMemoryAccountService(account: DemoScene.account)
        #else
            return nil
        #endif
    }

    /// The real store, or for UI tests a fixed time (`-FalahNow`) and a seeded scene (`-FalahScene mockup`)
    /// or a fresh install that shows onboarding (`-FalahScene fresh`, cleared by `-FalahReset YES`).
    /// `-FalahSignedIn YES` starts the mockup scene signed in, saved two minutes ago.
    @MainActor
    private static func makeStore() -> TodayStore {
        let arguments = UserDefaults.standard
        let fixedNow = arguments.string(forKey: "FalahNow").flatMap { ISO8601DateFormatter().date(from: $0) }
        let clock: @MainActor () -> Date = { fixedNow ?? Date() }
        let service = accountService(arguments)

        if arguments.string(forKey: "FalahScene") == "mockup", let fixedNow {
            let (store, defaults) = DemoScene.mockup(now: fixedNow)
            if arguments.bool(forKey: "FalahSignedIn") { DemoScene.signIn(defaults, savedAt: fixedNow) }
            let words = Words(LanguageSetting.current(in: defaults))
            return TodayStore(
                store: store, defaults: defaults, words: words, clock: clock, accountService: service)
        }
        if arguments.string(forKey: "FalahScene") == "fresh" {
            let (store, defaults) = DemoScene.fresh(reset: arguments.bool(forKey: "FalahReset"))
            let words = Words(LanguageSetting.current(in: defaults))
            return TodayStore(
                store: store, defaults: defaults, words: words, clock: clock, accountService: service)
        }

        let folder =
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: TodayStore.appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent(SharedStorage.logFileName))
        let defaults = UserDefaults(suiteName: TodayStore.appGroup) ?? .standard
        let words = Words(LanguageSetting.current(in: defaults))
        return TodayStore(
            store: file, defaults: defaults, words: words, clock: clock, accountService: service,
            fajrAlarmScheduler: FajrAlarmSchedulers.system(), systemLanguages: .standard)
    }
}
