import Foundation
import Testing

@testable import FalahCore

private typealias F = ScoringFixtures

/// Day 0 (2026-01-01) is a Thursday. The user started on day 0, and it is now day 2, a Saturday, at 3:30 PM.
private func strip(
    _ index: Int, log: PrayerLog = PrayerLog(), now: Date = F.at(2, 15, 30), current: Int = 2,
    words: Words = Words(.arabic)
) -> DayStrip {
    DayStrip(
        day: F.day(index), current: DayKey(F.day(current)), firstDay: DayKey(F.day(0)), log: log, words: words, now: now
    )
}

@Suite struct DayStripTests {
    @Test func todayIsNamedAndLive() {
        let today = strip(2)
        #expect(today.title.hasPrefix("اليوم · السبت "))
        #expect(today.isCurrent)
        #expect(today.rows.map(\.pill) == [.notLoggedLate, .notLoggedLate, .due, .upcoming, .upcoming])
        #expect(today.canGoBack && today.canGoForward)
    }

    @Test func yesterdayShowsWhatWasLogged() {
        var log = PrayerLog()
        F.pray(.fajr, on: 1, in: &log)
        F.pray(.asr, on: 1, .late, in: &log)
        let yesterday = strip(1, log: log, words: Words(.english))
        #expect(yesterday.title.hasPrefix("Yesterday · Friday "))
        #expect(!yesterday.isCurrent)
        #expect(yesterday.rows.map(\.pill) == [.onTime, .missed, .late, .missed, .missed])
    }

    @Test func tomorrowShowsItsTimesStillToCome() {
        let tomorrow = strip(3)
        #expect(tomorrow.title.hasPrefix("غدًا · الأحد "))
        #expect(tomorrow.rows.allSatisfy { $0.pill == .upcoming })
        #expect(tomorrow.rows.map(\.time) == ["5:20 ص", "12:00 م", "3:10 م", "5:30 م", "7:00 م"])
    }

    @Test func otherDaysHaveNoRelativeName() {
        #expect(strip(4).title.hasPrefix("الاثنين "))
    }

    @Test func stopsAtTheFirstDayAndAWeekAhead() {
        #expect(!strip(0).canGoBack)
        #expect(strip(0).canGoForward)
        #expect(strip(2 + DayStrip.daysAhead).canGoBack)
        #expect(!strip(2 + DayStrip.daysAhead).canGoForward)
    }

    @Test func afterMidnightTheOpenPrayerDayIsYesterday() {
        // 3 AM on Sunday: Saturday's prayer day runs until Fajr, so it is still the live one.
        let open = strip(2, now: F.at(2, 27))
        #expect(open.title.hasPrefix("أمس · السبت "))
        #expect(open.isCurrent)
        #expect(strip(3, now: F.at(2, 27)).title.hasPrefix("اليوم · الأحد "))
    }

    @Test func arrowsAreNamedForVoiceOver() {
        #expect(strip(2).backLabel == "اليوم السابق")
        #expect(strip(2).forwardLabel == "اليوم التالي")
        #expect(strip(2, words: Words(.english)).backLabel == "Previous day")
        #expect(strip(2, words: Words(.english)).forwardLabel == "Next day")
    }
}
