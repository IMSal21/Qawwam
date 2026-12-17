import Foundation
import Testing

@testable import FalahCore

private let midnight = Date(timeIntervalSince1970: 1_767_214_800)  // 2026-01-01 00:00 Asia/Riyadh
private func at(_ hour: Int, _ minute: Int) -> Date {
    midnight.addingTimeInterval(TimeInterval(hour * 3600 + minute * 60))
}

private let day = PrayerDay(
    date: DateComponents(year: 2026, month: 1, day: 1),
    times: [
        .fajr: at(5, 20), .dhuhr: at(12, 0), .asr: at(15, 10),
        .maghrib: at(17, 30), .isha: at(19, 0),
    ],
    asrEnd: at(16, 40),
    sunrise: at(6, 40),
    nextFajr: at(29, 20)
)

@Suite struct PrayerLogMergeTests {
    @Test func mergingWithAnEmptyLogChangesNothing() throws {
        var phone = PrayerLog()
        try phone.markPrayed(.fajr, in: day, at: at(5, 30))

        #expect(phone.merged(with: PrayerLog()) == phone)
        #expect(PrayerLog().merged(with: phone) == phone)
    }

    @Test func prayersFromBothSidesAreKept() throws {
        var phone = PrayerLog()
        try phone.markPrayed(.fajr, in: day, at: at(5, 30))
        var cloud = PrayerLog()
        try cloud.markPrayed(.dhuhr, in: day, at: at(12, 10), inCongregation: true)

        let merged = phone.merged(with: cloud)

        #expect(merged.entry(for: .fajr, in: day) == phone.entry(for: .fajr, in: day))
        #expect(merged.entry(for: .dhuhr, in: day) == cloud.entry(for: .dhuhr, in: day))
        #expect(merged.status(of: .asr, in: day, at: at(15, 20)) == .due)
    }

    @Test func theSamePrayerInBothKeepsTheOneLoggedFirst() throws {
        var phone = PrayerLog()
        try phone.markPrayed(.fajr, in: day, at: at(8, 0))  // late
        var cloud = PrayerLog()
        try cloud.markPrayed(.fajr, in: day, at: at(5, 30))  // on time, logged first

        #expect(phone.merged(with: cloud).status(of: .fajr, in: day, at: at(9, 0)) == .prayed(.onTime))
        #expect(cloud.merged(with: phone).status(of: .fajr, in: day, at: at(9, 0)) == .prayed(.onTime))
    }

    @Test func aTieKeepsThePhonesEntry() throws {
        var phone = PrayerLog()
        try phone.markPrayed(.asr, in: day, at: at(15, 20), inCongregation: true)
        var cloud = PrayerLog()
        try cloud.markPrayed(.asr, in: day, at: at(15, 20))

        #expect(phone.merged(with: cloud).entry(for: .asr, in: day)?.inCongregation == true)
    }
}

@Suite struct PrayerLogFirstDayTests {
    @Test func anEmptyLogHasNoFirstDay() {
        #expect(PrayerLog().firstDay == nil)
    }

    @Test func theFirstDayIsTheEarliestLoggedDay() throws {
        let later = PrayerDay(
            date: DateComponents(year: 2026, month: 1, day: 3),
            times: [
                .fajr: at(53, 20), .dhuhr: at(60, 0), .asr: at(63, 10),
                .maghrib: at(65, 30), .isha: at(67, 0),
            ],
            asrEnd: at(64, 40),
            sunrise: at(54, 40),
            nextFajr: at(77, 20))
        var log = PrayerLog()
        try log.markPrayed(.fajr, in: later, at: at(53, 30))
        try log.markPrayed(.isha, in: day, at: at(19, 10))

        #expect(log.firstDay == DayKey(year: 2026, month: 1, day: 1))
    }
}
