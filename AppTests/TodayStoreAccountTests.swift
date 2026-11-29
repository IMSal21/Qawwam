import Foundation
import QawwamCore
import Testing

@testable import Qawwam

@MainActor
@Suite struct TodayStoreAccountTests {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let defaults = UserDefaults(suiteName: UUID().uuidString)!
    let jeddah = SaudiCities.city(id: "jeddah")!
    let account = Account(name: "عبدالله", email: "abdullah@icloud.com", method: .apple)
    let calculator = PrayerTimesCalculator(settings: .ummAlQura)
    let now: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: 10, hour: 15, minute: 20))!
    }()

    private func makeStore(_ service: AccountService?) throws -> TodayStore {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent("prayer-log.json"))
        let now = now
        let store = TodayStore(
            store: file, defaults: defaults, words: Words(.arabic), clock: { now }, accountService: service)
        if !store.isOnboarded { store.finishOnboarding(city: SaudiCities.riyadh, reasons: []) }
        return store
    }

    /// A log with Fajr on time three days ago, in Jeddah.
    private func cloudLog() throws -> PrayerLog {
        let day = try calculator.day(
            DateComponents(year: 2026, month: 11, day: 7), at: jeddah.location, in: TodayStore.saudi)
        var log = PrayerLog()
        try log.markPrayed(.fajr, in: day, at: day.time(of: .fajr).addingTimeInterval(300))
        return log
    }

    @Test func withoutAServiceSignInIsNotOffered() throws {
        let store = try makeStore(nil)
        #expect(!store.canSignIn)
        #expect(store.account == nil)
    }

    @Test func signingInMergesTheLogsAndTakesTheCloudCity() async throws {
        let cloud = try cloudLog()
        let service = InMemoryAccountService(account: account, backup: CloudBackup(log: cloud, cityID: "jeddah"))
        let store = try makeStore(service)
        store.markPrayed(.dhuhr, inCongregation: false)

        try await store.signIn(with: .apple)

        #expect(store.account == account)
        #expect(store.city == jeddah)
        #expect(store.log.firstDay == DayKey(year: 2026, month: 11, day: 7))
        #expect(store.firstDay == DayKey(year: 2026, month: 11, day: 7))
        let today = try #require(store.days.last)
        #expect(store.log.entry(for: .dhuhr, in: today) != nil)
        let saved = try #require(try await service.load())
        #expect(saved.log == store.log)
        #expect(store.accountState.signedIn?.status == "محفوظ · آخر حفظ الآن")
    }

    @Test func theAccountSurvivesARestart() async throws {
        let service = InMemoryAccountService(account: account)
        let store = try makeStore(service)
        try await store.signIn(with: .google)

        let restarted = try makeStore(service)

        #expect(restarted.account?.method == .google)
        #expect(restarted.accountState.signedIn?.method == "Google")
    }

    @Test func changesAreBackedUpWhileSignedIn() async throws {
        let service = InMemoryAccountService(account: account)
        let store = try makeStore(service)
        try await store.signIn(with: .apple)

        store.markPrayed(.dhuhr, inCongregation: true)
        await store.backUp()

        #expect(try await service.load()?.log == store.log)
    }

    @Test func signingOutKeepsTheLog() async throws {
        let store = try makeStore(InMemoryAccountService(account: account))
        try await store.signIn(with: .apple)
        store.markPrayed(.dhuhr, inCongregation: false)
        let log = store.log

        try await store.signOut()

        #expect(store.account == nil)
        #expect(store.log == log)
        #expect(store.accountState.saveCard != nil)
        #expect(try makeStore(nil).account == nil)
    }

    @Test func deletingTheAccountKeepsTheLogAndClearsTheCloud() async throws {
        let service = InMemoryAccountService(account: account)
        let store = try makeStore(service)
        try await store.signIn(with: .apple)
        store.markPrayed(.dhuhr, inCongregation: false)
        let log = store.log

        try await store.deleteAccount()

        #expect(store.account == nil)
        #expect(store.log == log)
        #expect(try await service.load() == nil)
    }

    @Test func aRevokedAppleSignInSignsOutAndKeepsTheLog() async throws {
        let apple = AppleAccountService(
            authorizer: FakeAuthorizer(), backend: InMemoryCloudBackend(), defaultsSuite: UUID().uuidString)
        let store = try makeStore(apple)
        try await store.signIn(with: .apple)
        store.markPrayed(.dhuhr, inCongregation: false)
        let log = store.log
        #expect(store.account?.userID == "001.abc")

        await store.checkSignIn()

        #expect(store.account == nil)
        #expect(store.log == log)
    }

    @Test func aValidSignInStays() async throws {
        let store = try makeStore(InMemoryAccountService(account: account))
        try await store.signIn(with: .apple)

        await store.checkSignIn()

        #expect(store.account == account)
    }

    @Test func aFailedSignInShowsAMessageButACancelDoesNot() async throws {
        let canceled = AppleAccountService(
            authorizer: FakeAuthorizer(error: .canceled), backend: InMemoryCloudBackend(),
            defaultsSuite: UUID().uuidString)
        let store = try makeStore(canceled)
        await store.signInFromButton(with: .apple)
        #expect(!store.signInFailed)

        let failing = AppleAccountService(
            authorizer: FakeAuthorizer(error: .missingToken), backend: InMemoryCloudBackend(),
            defaultsSuite: UUID().uuidString)
        let other = try makeStore(failing)
        await other.signInFromButton(with: .apple)
        #expect(other.signInFailed)
        #expect(other.account == nil)
    }
}

/// Apple's sheet signing in as "001.abc", or failing; the sign-in always reads as revoked afterwards.
private struct FakeAuthorizer: AppleAuthorizing {
    var error: AccountError?

    func authorize(nonce: String) async throws -> AppleCredential {
        if let error { throw error }
        return AppleCredential(userID: "001.abc", name: "عبدالله", email: "abdullah@icloud.com", identityToken: "a.b.c")
    }

    func isAuthorized(userID: String) async -> Bool { false }
}
