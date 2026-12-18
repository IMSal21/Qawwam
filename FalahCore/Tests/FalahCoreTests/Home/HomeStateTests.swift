import Foundation
import Testing

@testable import FalahCore

private typealias F = ScoringFixtures
private let arabic = Words(.arabic)
private let english = Words(.english)

private func home(_ log: PrayerLog, days count: Int, at now: Date, words: Words = arabic) -> HomeState {
    HomeState(log: log, days: F.days(count), words: words, now: now)
}

@Suite struct HomeStateTests {
    // MARK: Sky and sun

    @Test func skyFollowsThePrayerTimes() {
        let log = PrayerLog()
        #expect(home(log, days: 1, at: F.at(0, 5, 30)).sky == .dawn)
        #expect(home(log, days: 1, at: F.at(0, 9)).sky == .day)
        #expect(home(log, days: 1, at: F.at(0, 15, 30)).sky == .afternoon)
        #expect(home(log, days: 1, at: F.at(0, 18)).sky == .sunset)
        #expect(home(log, days: 1, at: F.at(0, 20)).sky == .night)
        #expect(home(log, days: 1, at: F.at(0, 26)).sky == .night)
    }

    @Test func sunMovesBetweenTheStops() {
        let log = PrayerLog()
        #expect(home(log, days: 1, at: F.at(0, 5, 20)).sunPosition == 0)
        #expect(home(log, days: 1, at: F.at(0, 12)).sunPosition == 1)
        // Halfway from Asr (15:10) to Maghrib (17:30).
        #expect(home(log, days: 1, at: F.at(0, 16, 20)).sunPosition == 2.5)
        #expect(home(log, days: 1, at: F.at(0, 21)).sunPosition == 4)
    }

    @Test func stopsAreColouredByStatus() {
        var log = PrayerLog()
        F.pray(.fajr, on: 0, in: &log)
        F.pray(.dhuhr, on: 0, .late, in: &log)
        let state = home(log, days: 1, at: F.at(0, 15, 30))
        #expect(state.stops.map(\.segment) == [.onTime, .late, .due, .upcoming, .upcoming])
        #expect(state.stops.map(\.name) == ["الفجر", "الظهر", "العصر", "المغرب", "العشاء"])
        #expect(state.todayStage == 2)
    }

    // MARK: Action card

    @Test func duePrayerShowsWhatItEarns() {
        var log = PrayerLog()
        F.pray(.fajr, on: 0, in: &log)
        F.pray(.dhuhr, on: 0, .late, in: &log)
        let action = home(log, days: 1, at: F.at(0, 15, 30)).action
        #expect(action.prayer == .asr)
        #expect(action.title == "حان وقت العصر")
        #expect(action.subtitle == "باقي ساعة و10 دقائق قبل اصفرار الشمس")
        #expect(action.stake == "تكبر نخلتك للمرحلة 3 · +10")
        #expect(action.points == 10)
        #expect(action.tone == .grow)
    }

    @Test func aPrayerPastItsTimeEarnsLatePoints() {
        var log = PrayerLog()
        F.pray(.fajr, on: 0, in: &log)
        F.pray(.dhuhr, on: 0, in: &log)
        let action = home(log, days: 1, at: F.at(0, 16, 50)).action
        #expect(action.prayer == .asr)
        #expect(action.title == "لم تُسجَّل العصر · تُحسب متأخرة")
        #expect(action.subtitle == "التالي: المغرب")
        #expect(action.stake == "تكبر نخلتك للمرحلة 3 · +5")
        #expect(action.points == 5)
    }

    @Test func betweenPrayersCountsWhatIsLeft() {
        var log = PrayerLog()
        for prayer in [Prayer.fajr, .dhuhr, .asr] { F.pray(prayer, on: 0, in: &log) }
        let action = home(log, days: 1, at: F.at(0, 16)).action
        #expect(action.prayer == nil)
        #expect(action.title == "التالي: المغرب")
        #expect(action.stake == "صلاتان وتكتمل نخلة اليوم")
    }

    @Test func allFiveOnTimeIsAFruitingDay() {
        var log = PrayerLog()
        F.prayAll(on: [0], in: &log)
        let action = home(log, days: 1, at: F.at(0, 20)).action
        #expect(action.prayer == nil)
        #expect(action.title == "أتممت صلوات اليوم")
        #expect(action.subtitle == "+75 نقطة اليوم")
        #expect(action.stake == "نخلة مثمرة اليوم")
        #expect(action.tone == .gold)
    }

    @Test func allFiveWithOneLateIsACompletePalm() {
        var log = PrayerLog()
        F.prayAll(on: [0], in: &log)
        F.pray(.isha, on: 0, .late, in: &log)
        let action = home(log, days: 1, at: F.at(0, 20), words: english).action
        #expect(action.stake == "Today's palm is complete")
        #expect(action.subtitle == "+45 points today")
    }

    @Test func jumuahEarnsFiveTimesAsMuch() {
        var log = PrayerLog()
        F.prayAll(on: [0], in: &log)
        F.pray(.fajr, on: 1, in: &log)
        // Day 1 is Friday 2 January 2026.
        let action = home(log, days: 2, at: F.at(1, 12, 30)).action
        #expect(action.title == "حان وقت الجمعة")
        #expect(action.stake == "تكبر نخلتك للمرحلة 2 · +50")
    }

    // MARK: Week and goal

    @Test func weekShowsTheLastSevenDays() {
        var log = PrayerLog()
        F.prayAll(on: 0..<9, in: &log)
        try! log.unmark(.isha, in: F.day(4), at: F.at(4, 19, 5))
        F.pray(.dhuhr, on: 7, .late, in: &log)
        F.pray(.fajr, on: 9, in: &log)
        let state = home(log, days: 10, at: F.at(9, 9))
        // Days 3 to 9: Sunday 4 January to Saturday 10 January 2026.
        #expect(state.week.map(\.label) == ["أحد", "إثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "اليوم"])
        #expect(state.week.map(\.state) == [.fruiting, .wilted, .fruiting, .fruiting, .grown, .fruiting, .growing])
        #expect(state.week.map(\.plot.stage) == [5, 4, 5, 5, 5, 5, 1])
        #expect(state.week.map(\.isToday) == [false, false, false, false, false, false, true])
        #expect(state.week[1].spoken == "الاثنين: ذابلة · فاتت صلاة واحدة")
        #expect(state.week[6].spoken == "السبت: نبتة تنمو · المرحلة 1 من 5")
    }

    @Test func daysBeforeTheFirstDayAreBareSoil() {
        let state = home(PrayerLog(), days: 2, at: F.at(1, 9), words: english)
        #expect(state.week.map(\.state) == [.unused, .unused, .unused, .unused, .unused, .wilted, .growing])
        #expect(state.week.last?.label == "Today")
        #expect(state.week.first?.label == "Sat")
    }

    @Test func goalCountsTowardTheNextBuilding() {
        var log = PrayerLog()
        F.prayAll(on: 0..<12, in: &log)
        let state = home(log, days: 13, at: F.at(12, 9))
        #expect(state.streakText == "12 يومًا متتالية")
        #expect(state.goalText == "الفناء بعد 18 يومًا")
        #expect(abs(state.goalProgress - 5.0 / 23.0) < 0.0001)
    }

    @Test func noGoalOnceTheMosqueIsBuilt() {
        var log = PrayerLog()
        F.prayAll(on: 0..<100, in: &log)
        let state = home(log, days: 101, at: F.at(100, 9))
        #expect(state.goalText == nil)
        #expect(state.goalProgress == 1)
    }

    // MARK: After midnight

    @Test func afterMidnightTheHeaderAndWeekShowTheCalendarDay() {
        var log = PrayerLog()
        F.pray(.fajr, on: 0, .late, in: &log)
        // 2 AM on Friday 2 January 2026: Thursday's prayer day runs until Fajr.
        let now = F.at(0, 26)
        let today = TodayState(log: log, days: F.days(1), words: arabic, city: "الرياض", now: now)
        let friday = DayKey(year: 2026, month: 1, day: 2)
        #expect(today.dateLine == "الجمعة \(arabic.hijri(HijriDate(friday)))")
        #expect(today.gregorianLine == "2 يناير 2026م · الرياض")

        let state = home(log, days: 1, at: now)
        #expect(state.week.last?.day == friday)
        #expect(state.week.last?.label == "اليوم")
        #expect(state.week[5].label == "خميس")
        #expect(state.week[5].state == .growing)
        #expect(state.week[5].plot.stage == 1)
    }

    @Test func afterMidnightTheCardSaysWhichDaysPrayersAreLeft() {
        var log = PrayerLog()
        F.pray(.fajr, on: 0, .late, in: &log)
        let action = home(log, days: 1, at: F.at(0, 26)).action
        #expect(action.prayer == .dhuhr)
        #expect(action.title == "لم تُسجَّل الظهر · تُحسب متأخرة")
        #expect(action.subtitle == "من صلوات الخميس · حتى الفجر 5:20 ص")
        #expect(action.stake == "تكبر نخلتك للمرحلة 2 · +5")

        let english = home(log, days: 1, at: F.at(0, 26), words: english).action
        #expect(english.subtitle == "From Thursday's prayers · until Fajr at 5:20 AM")
    }

    @Test func beforeMidnightTheDayIsUnchanged() {
        let today = TodayState(log: PrayerLog(), days: F.days(1), words: arabic, city: "الرياض", now: F.at(0, 23))
        #expect(today.dateLine.hasPrefix("الخميس"))
    }
}

@Suite struct HomeAdhanClockTests {
    @Test func showsTimeSinceTheLastAdhanAndUntilTheNext() {
        let clock = home(PrayerLog(), days: 1, at: F.at(0, 15, 30)).adhanClock
        #expect(clock.sinceCaption == "مضى على العصر")
        #expect(clock.since == "20 د")
        #expect(clock.untilCaption == "باقي على المغرب")
        #expect(clock.until == "2 س")
        // 20 minutes of the 140 from Asr to Maghrib.
        #expect(abs(clock.progress - 20.0 / 140.0) < 0.0001)
        #expect(clock.spoken == "مضى على العصر 20 د، باقي على المغرب 2 س")
    }

    @Test func afterIshaCountsDownToTomorrowsFajr() {
        var log = PrayerLog()
        for prayer in Prayer.allCases { F.pray(prayer, on: 0, in: &log) }
        // 3:08 AM, after every prayer was logged: the card used to say only that the day is done.
        let clock = home(log, days: 1, at: F.at(0, 27, 8), words: english).adhanClock
        #expect(clock.sinceCaption == "Since Isha")
        #expect(clock.since == "8h 8m")
        #expect(clock.untilCaption == "Until Fajr")
        #expect(clock.until == "2h 12m")
    }

    @Test func atTheAdhanTheNewPrayerStarts() {
        let clock = home(PrayerLog(), days: 1, at: F.at(0, 17, 30), words: english).adhanClock
        #expect(clock.sinceCaption == "Since Maghrib")
        #expect(clock.since == "0m")
        #expect(clock.untilCaption == "Until Isha")
        #expect(clock.until == "1h 30m")
    }
}
