import Foundation
import Testing

@testable import FalahCore

private let midnight = Date(timeIntervalSince1970: 1_767_214_800)
private let day = PrayerDay(
    date: DateComponents(year: 2026, month: 1, day: 1),
    times: [
        .fajr: midnight.addingTimeInterval(19_200), .dhuhr: midnight.addingTimeInterval(43_200),
        .asr: midnight.addingTimeInterval(54_600), .maghrib: midnight.addingTimeInterval(63_000),
        .isha: midnight.addingTimeInterval(68_400),
    ],
    asrEnd: midnight.addingTimeInterval(60_000),
    sunrise: midnight.addingTimeInterval(24_000),
    nextFajr: midnight.addingTimeInterval(105_600)
)

@Suite struct AccountTests {
    static let account = Account(name: "عبدالله", email: "abdullah@icloud.com", method: .apple)

    @Test func aBackupSurvivesEncoding() throws {
        var log = PrayerLog()
        try log.markPrayed(.fajr, in: day, at: midnight.addingTimeInterval(19_800))
        let backup = CloudBackup(log: log, cityID: "jeddah")

        let data = try JSONEncoder().encode(backup)

        #expect(try JSONDecoder().decode(CloudBackup.self, from: data) == backup)
    }

    @Test func theInMemoryServiceSignsInAndKeepsTheBackup() async throws {
        let service = InMemoryAccountService(account: Self.account)

        #expect(try await service.signIn(with: .apple) == Self.account)
        #expect(try await service.load() == nil)
        let backup = CloudBackup(log: PrayerLog(), cityID: "riyadh")
        try await service.save(backup)
        #expect(try await service.load() == backup)
    }

    @Test func theInMemoryServiceUsesTheChosenMethod() async throws {
        let service = InMemoryAccountService(account: Self.account)

        #expect(try await service.signIn(with: .google).method == .google)
    }

    @Test func deletingTheAccountRemovesTheBackup() async throws {
        let service = InMemoryAccountService(
            account: Self.account, backup: CloudBackup(log: PrayerLog(), cityID: "riyadh"))

        _ = try await service.signIn(with: .apple)
        try await service.deleteAccount()

        #expect(try await service.load() == nil)
    }

    @Test func signingOutKeepsTheBackupInTheCloud() async throws {
        let backup = CloudBackup(log: PrayerLog(), cityID: "riyadh")
        let service = InMemoryAccountService(account: Self.account, backup: backup)

        _ = try await service.signIn(with: .apple)
        try await service.signOut()

        #expect(try await service.load() == backup)
    }
}
