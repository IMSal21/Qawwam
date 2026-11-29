import AuthenticationServices
import Combine
import QawwamCore
import SwiftUI

@main
struct QawwamApp: App {
    /// Arabic unless the phone's first language is English.
    private let language: AppLanguage =
        Locale.preferredLanguages.first?.hasPrefix("en") == true ? .english : .arabic
    @State private var store: TodayStore
    @Environment(\.scenePhase) private var scenePhase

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
    /// the in-memory cloud; `-QawwamApple YES` in a debug build tries Apple's real sheet with it.
    @MainActor private static func accountService(_ arguments: UserDefaults) -> AccountService? {
        func apple(_ backend: CloudBackend) -> AccountService {
            AppleAccountService(authorizer: SystemAppleAuthorizer(), backend: backend, defaults: .standard)
        }
        #if DEBUG
            if arguments.string(forKey: "QawwamScene") != nil { return InMemoryAccountService(account: DemoScene.account) }
            if arguments.bool(forKey: "QawwamApple") { return apple(InMemoryCloudBackend()) }
        #endif
        if FirebaseCloudBackend.configure() { return apple(FirebaseCloudBackend()) }
        #if DEBUG
            return InMemoryAccountService(account: DemoScene.account)
        #else
            return nil
        #endif
    }

    /// The real store, or for UI tests a fixed time (`-QawwamNow`) and a seeded scene (`-QawwamScene mockup`)
    /// or a fresh install that shows onboarding (`-QawwamScene fresh`, cleared by `-QawwamReset YES`).
    /// `-QawwamSignedIn YES` starts the mockup scene signed in, saved two minutes ago.
    @MainActor
    private static func makeStore(words: Words) -> TodayStore {
        let arguments = UserDefaults.standard
        let fixedNow = arguments.string(forKey: "QawwamNow").flatMap { ISO8601DateFormatter().date(from: $0) }
        let clock: @MainActor () -> Date = { fixedNow ?? Date() }
        let service = accountService(arguments)

        if arguments.string(forKey: "QawwamScene") == "mockup", let fixedNow {
            let (store, defaults) = DemoScene.mockup(now: fixedNow)
            if arguments.bool(forKey: "QawwamSignedIn") { DemoScene.signIn(defaults, savedAt: fixedNow) }
            return TodayStore(
                store: store, defaults: defaults, words: words, clock: clock, accountService: service)
        }
        if arguments.string(forKey: "QawwamScene") == "fresh" {
            let (store, defaults) = DemoScene.fresh(reset: arguments.bool(forKey: "QawwamReset"))
            return TodayStore(
                store: store, defaults: defaults, words: words, clock: clock, accountService: service)
        }

        let folder =
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: TodayStore.appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent("prayer-log.json"))
        let defaults = UserDefaults(suiteName: TodayStore.appGroup) ?? .standard
        return TodayStore(
            store: file, defaults: defaults, words: words, clock: clock, accountService: service)
    }
}
