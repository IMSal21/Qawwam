import Foundation
import Testing

@testable import FalahCore

private let saudi = TimeZone(identifier: "Asia/Riyadh")!
private let riyadh = GeoPoint(latitude: 24.7136, longitude: 46.6753)
private let calculator = PrayerTimesCalculator(settings: .ummAlQura)

private func riyadhTime(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = saudi
    return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func logAt(_ prayer: Prayer, in day: PrayerDay, plus minutes: Int) -> Date {
    day.time(of: prayer).addingTimeInterval(TimeInterval(minutes * 60))
}

private func minutes(_ start: Date, _ end: Date) -> Int {
    Int(end.timeIntervalSince(start) / 60)
}

/// The mockup's scene: Tuesday 10 Nov 2026, 3:20 PM in Riyadh, after 12 complete days.
/// Fajr on time in congregation, Dhuhr late, Asr due, Maghrib and Isha upcoming.
private func mockupScene() -> (PrayerLog, [PrayerDay], Date) {
    let today = DayKey(year: 2026, month: 11, day: 10)
    let now = riyadhTime(11, 10, 15, 20)
    let all = calculator.days(from: today.adding(days: -12), upTo: now, at: riyadh, in: saudi)
    var log = PrayerLog()
    for day in all.dropLast() {
        for prayer in Prayer.allCases {
            try? log.markPrayed(prayer, in: day, at: logAt(prayer, in: day, plus: 5))
        }
    }
    let last = all.last!
    try? log.markPrayed(.fajr, in: last, at: logAt(.fajr, in: last, plus: 10), inCongregation: true)
    try? log.markPrayed(.dhuhr, in: last, at: riyadhTime(11, 10, 15, 0))
    return (log, all, now)
}

@Suite struct WidgetStateTests {
    @Test func daysRunFromTheFirstDayToToday() {
        let (_, days, _) = mockupScene()
        #expect(days.count == 13)
        #expect(DayKey(days.first!) == DayKey(year: 2026, month: 10, day: 29))
        #expect(DayKey(days.last!) == DayKey(year: 2026, month: 11, day: 10))
    }

    @Test func aFirstDayAfterTodayGivesJustToday() {
        let now = riyadhTime(11, 10, 15, 20)
        let days = calculator.days(from: DayKey(year: 2026, month: 12, day: 1), upTo: now, at: riyadh, in: saudi)
        #expect(days.map(DayKey.init) == [DayKey(year: 2026, month: 11, day: 10)])
    }

    @Test func mockupSceneInArabicShowsAsrDue() {
        let (log, days, now) = mockupScene()
        let words = Words(.arabic)
        let day = days.last!
        let asrEnd = day.asrEnd

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(state.isDue)
        #expect(state.headline == "حان وقت العصر")
        #expect(state.prayerName == "العصر")
        #expect(state.timeText == "حتى \(words.time(asrEnd))")
        #expect(state.countdown == "باقي \(words.duration(minutes: minutes(now, asrEnd)))")
        #expect(state.inline == "المغرب بعد \(state.untilClock)")
        #expect(state.ring == [.onTime, .late, .due, .upcoming, .upcoming])
        #expect(state.prayedCount == 2)
        #expect(state.ofFiveText == "2 من 5")
        #expect(state.ringLabel == "صُلّيت 2 من 5 صلوات اليوم")
        #expect(state.streakLabel == "السلسلة")
        #expect(state.streakText == "12 يومًا")
        #expect(state.streakDays == 12)
        #expect(state.slots.map(\.name) == ["الفجر", "الظهر", "العصر", "المغرب", "العشاء"])
        #expect(state.slots.map(\.time) == Prayer.allCases.map { words.time(day.time(of: $0)) })
        #expect(state.slots.map(\.segment) == state.ring)
    }

    @Test func mockupSceneInEnglish() {
        let (log, days, now) = mockupScene()
        let words = Words(.english)
        let asrEnd = days.last!.asrEnd

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(state.headline == "Time for Asr")
        #expect(state.timeText == "until \(words.time(asrEnd))")
        #expect(state.countdown == "\(words.duration(minutes: minutes(now, asrEnd))) left")
        #expect(state.ofFiveText == "2 of 5")
        #expect(state.streakText == "12 days")
    }

    @Test func onceAsrIsLoggedItShowsMaghribNext() {
        var (log, days, now) = mockupScene()
        let day = days.last!
        try? log.markPrayed(.asr, in: day, at: now)
        let words = Words(.arabic)
        let maghrib = day.time(of: .maghrib)

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(!state.isDue)
        #expect(state.headline == "التالي: المغرب")
        #expect(state.timeText == words.time(maghrib))
        #expect(state.countdown == "بعد \(words.duration(minutes: minutes(now, maghrib)))")
        #expect(state.inline == "المغرب بعد \(state.untilClock)")
        #expect(state.prayedCount == 3)
    }

    @Test func afterIshaIsPrayedItShowsTomorrowsFajr() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 21, 0)
        let days = calculator.days(from: today, upTo: now, at: riyadh, in: saudi)
        let day = days.last!
        var log = PrayerLog()
        for prayer in Prayer.allCases {
            try? log.markPrayed(prayer, in: day, at: logAt(prayer, in: day, plus: 5))
        }
        let words = Words(.english)

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(!state.isDue)
        #expect(state.headline == "Next: Fajr")
        #expect(state.timeText == words.time(day.nextFajr))
        #expect(state.countdown == "in \(words.duration(minutes: minutes(now, day.nextFajr)))")
        #expect(state.ofFiveText == "5 of 5")
        #expect(state.ring == Array(repeating: .onTime, count: 5))
        #expect(state.streakText == "1 day")
    }

    @Test func fridaysDhuhrIsJumuah() {
        let friday = DayKey(year: 2026, month: 11, day: 13)
        let days = calculator.days(from: friday, upTo: riyadhTime(11, 13, 8, 0), at: riyadh, in: saudi)
        let day = days.last!
        var log = PrayerLog()
        try? log.markPrayed(.fajr, in: day, at: logAt(.fajr, in: day, plus: 5))

        let state = WidgetState(log: log, days: days, words: Words(.arabic), now: riyadhTime(11, 13, 8, 0))

        #expect(state.headline == "التالي: الجمعة")
        #expect(state.slots[1].name == "الجمعة")
    }

    @Test func everyWidgetGetsTheHijriAndGregorianDate() {
        let (log, days, now) = mockupScene()

        let arabic = WidgetState(log: log, days: days, words: Words(.arabic), now: now)
        let english = WidgetState(log: log, days: days, words: Words(.english), now: now)

        #expect(arabic.weekday == "الثلاثاء")
        #expect(arabic.hijriDay == "30")
        #expect(arabic.hijriMonth == "جمادى الأولى")
        #expect(arabic.hijriMonthShort == "جمادى 1")
        #expect(arabic.hijriYear == "1448 هـ")
        #expect(arabic.hijriDate == "30 جمادى الأولى")
        #expect(arabic.dateLine == "الثلاثاء 30 جمادى الأولى")
        #expect(arabic.fullDateLine == "الثلاثاء 30 جمادى الأولى 1448 هـ")
        #expect(arabic.gregorianDate == "10 نوفمبر 2026م")
        #expect(arabic.gregorianShort == "10 نوفمبر")
        #expect(english.dateLine == "Tuesday 30 Jumada al-Ula")
        #expect(english.hijriMonthShort == "Jumada I")
        #expect(english.gregorianShort == "10 Nov")
        #expect(english.gregorianDate == "10 November 2026")
    }

    @Test func nextAdhanAndHowFarTheDayHasGone() {
        let (log, days, now) = mockupScene()
        let day = days.last!
        let words = Words(.arabic)
        let asr = day.time(of: .asr)
        let maghrib = day.time(of: .maghrib)
        let gone = now.timeIntervalSince(asr) / maghrib.timeIntervalSince(asr)

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(state.nextAdhanName == "المغرب")
        #expect(state.nextAdhanTime == words.time(maghrib))
        #expect(state.previousAdhanName == "العصر")
        #expect(state.previousAdhanTime == words.time(asr))
        #expect(state.sinceAdhan == "قبل \(words.short(minutes: minutes(asr, now)))")
        #expect(state.untilAdhan == "بعد \(words.short(minutes: minutes(now, maghrib)))")
        #expect(state.previousAdhanAt == asr)
        #expect(state.nextAdhanAt == maghrib)
        #expect(state.sinceCaption == "مضى على العصر")
        #expect(state.untilCaption == "باقي على المغرب")
        #expect(state.sinceDuration == words.short(minutes: minutes(asr, now)))
        #expect(state.untilDuration == words.short(minutes: minutes(now, maghrib)))
        #expect(state.untilClock == words.clock(minutes: minutes(now, maghrib)))
        #expect(
            state.sinceUntilClock
                == "مضى \(words.clock(minutes: minutes(asr, now))) · باقي \(state.untilClock)")
        #expect(abs(state.adhanProgress - gone) < 0.0001)
        #expect(abs(state.dayProgress - (2 + gone + 0.5) / 5) < 0.0001)
    }

    @Test func shortDurations() {
        let arabic = Words(.arabic)
        let english = Words(.english)
        #expect(arabic.short(minutes: 34) == "34 د")
        #expect(arabic.short(minutes: 109) == "1 س 49 د")
        #expect(arabic.short(minutes: 120) == "2 س")
        #expect(arabic.ago(minutes: 34) == "قبل 34 د")
        #expect(arabic.after(minutes: 109) == "بعد 1 س 49 د")
        #expect(english.ago(minutes: 34) == "34m ago")
        #expect(english.after(minutes: 109) == "in 1h 49m")
        #expect(arabic.clock(minutes: 109) == "1:49")
        #expect(arabic.clock(minutes: 7) == "0:07")
        #expect(english.sinceUntil(since: "0:34", until: "1:49") == "0:34 ago · 1:49 left")
        #expect(english.untilCaption("Fajr") == "Until Fajr")
    }

    @Test func afterIshaTheNextAdhanIsTomorrowsFajr() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 21, 0)
        let days = calculator.days(from: today, upTo: now, at: riyadh, in: saudi)

        let state = WidgetState(log: PrayerLog(), days: days, words: Words(.english), now: now)

        #expect(state.nextAdhanName == "Fajr")
        #expect(state.nextAdhanTime == Words(.english).time(days.last!.nextFajr))
        #expect(state.dayProgress > 0.9 && state.dayProgress <= 1)
    }

    @Test func theWeekShowsTheLastSevenDaysWithTodayLast() {
        let (log, days, now) = mockupScene()

        let state = WidgetState(log: log, days: days, words: Words(.arabic), now: now)

        #expect(state.week.count == 7)
        #expect(state.week.map(\.letter) == ["ر", "خ", "ج", "س", "ح", "ن", "ث"])
        #expect(state.week.last?.isToday == true)
        #expect(state.week.last?.segments == state.ring)
        #expect(state.week.dropLast().allSatisfy { $0.segments == Array(repeating: .onTime, count: 5) })
        #expect(state.streakHint == "كل صلاة مسجّلة")
    }

    @Test func daysBeforeTheFirstDayHaveNoDots() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 15, 20)
        let days = calculator.days(from: today.adding(days: -2), upTo: now, at: riyadh, in: saudi)

        let state = WidgetState(log: PrayerLog(), days: days, words: Words(.english), now: now)

        #expect(state.week.prefix(4).allSatisfy { $0.segments == nil })
        #expect(state.week.suffix(3).allSatisfy { $0.segments != nil })
        #expect(state.week.map(\.letter) == ["W", "T", "F", "S", "S", "M", "T"])
    }

    @Test func todaysPalmGrowsWithEachPrayer() {
        var (log, days, now) = mockupScene()

        let state = WidgetState(log: log, days: days, words: Words(.arabic), now: now)
        #expect(state.palmStage == 2)
        #expect(state.palmStageName == "نبتة تنمو")
        #expect(state.palmStageText == "المرحلة 2 من 5")
        #expect(state.palmNudge == "صلِّ العصر لتكبر نخلتك")

        try? log.markPrayed(.asr, in: days.last!, at: now)
        let after = WidgetState(log: log, days: days, words: Words(.english), now: now)
        #expect(after.palmStage == 3)
        #expect(after.palmStageName == "A young palm")
        #expect(after.palmStageText == "Stage 3 of 5")
        #expect(after.palmNudge == "Grows again at Maghrib")
    }

    @Test func aFullDayCompletesThePalm() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 21, 0)
        let days = calculator.days(from: today, upTo: now, at: riyadh, in: saudi)
        var log = PrayerLog()
        for prayer in Prayer.allCases {
            try? log.markPrayed(prayer, in: days.last!, at: logAt(prayer, in: days.last!, plus: 5))
        }

        let state = WidgetState(log: log, days: days, words: Words(.arabic), now: now)

        #expect(state.palmStage == 5)
        #expect(state.palmStageName == "نخلة كاملة")
        #expect(state.palmNudge == "اكتملت نخلة اليوم")
    }

    @Test func timelineTicksEveryMinuteForAnHour() {
        let (_, days, _) = mockupScene()
        let now = riyadhTime(11, 10, 15, 20).addingTimeInterval(25)

        let dates = WidgetState.timelineDates(from: now, in: days.last!)

        #expect(dates.first == now)
        #expect(dates[1] == riyadhTime(11, 10, 15, 21))
        #expect(dates.count == 62)
        #expect(dates.last == now.addingTimeInterval(3600))
        #expect(zip(dates, dates.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func timelineStopsAtTheNextFajr() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let day = calculator.days(from: today, upTo: riyadhTime(11, 10, 21, 0), at: riyadh, in: saudi).last!
        let now = day.nextFajr.addingTimeInterval(-10 * 60 - 30)

        let dates = WidgetState.timelineDates(from: now, in: day)

        #expect(dates.last == day.nextFajr)
        #expect(dates.count <= 13)
        #expect(dates.allSatisfy { $0 <= day.nextFajr })
    }
}

@Suite struct WidgetPrayButtonTests {
    @Test func theButtonLogsTheDuePrayer() {
        let (log, days, now) = mockupScene()

        let state = WidgetState(log: log, days: days, words: Words(.arabic), now: now)

        #expect(state.prayer == .asr)
        #expect(state.prayButtonText == "صلّيت العصر")
    }

    @Test func noButtonWhenNothingIsDue() {
        var (log, days, now) = mockupScene()
        try? log.markPrayed(.asr, in: days.last!, at: now)

        let state = WidgetState(log: log, days: days, words: Words(.english), now: now)

        #expect(state.prayer == nil)
        #expect(state.prayButtonText == nil)
    }

    @Test func anUnloggedPrayerWhoseTimePassedCanStillBeLogged() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 13, 0)
        let days = calculator.days(from: today, upTo: now, at: riyadh, in: saudi)

        let state = WidgetState(log: PrayerLog(), days: days, words: Words(.arabic), now: now)

        #expect(state.headline == "حان وقت الظهر")
        #expect(state.prayer == .dhuhr)
        let afterSunrise = WidgetState(
            log: PrayerLog(), days: days, words: Words(.arabic), now: days.last!.sunrise.addingTimeInterval(60))
        #expect(afterSunrise.prayer == .fajr)
        #expect(afterSunrise.headline == "التالي: الظهر")
    }

    @Test func markingFromTheWidgetSavesOnTime() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = FilePrayerLogStore(fileURL: folder.appendingPathComponent(SharedStorage.logFileName))
        let (log, days, now) = mockupScene()
        try store.save(log)

        let loggedIn = try WidgetActions.markPrayed(.asr, in: store, at: riyadh, now: now)

        #expect(loggedIn == DayKey(days.last!))
        let saved = try store.load()
        #expect(saved.status(of: .asr, in: days.last!, at: now) == .prayed(.onTime))
        #expect(saved.status(of: .dhuhr, in: days.last!, at: now) == .prayed(.late))
    }

    /// The widget works the score and farm out once per phase; that is only right if nothing they show moves
    /// inside a phase. Checked minute by minute over a whole prayer day, around every moment too.
    @Test func theScoreAndFarmOnlyChangeWhenThePhaseDoes() {
        let (log, days, _) = mockupScene()
        let day = days.last!
        let words = Words(.arabic)
        var minutes: [Date] = []
        var next = day.time(of: .fajr)
        while next < day.nextFajr {
            minutes.append(next)
            next = next.addingTimeInterval(60)
        }
        let prayerMoments = Prayer.allCases.flatMap { [day.time(of: $0), day.window(for: $0).end] }
        let moments = prayerMoments + [day.sunrise, day.midnight]
        let times = (minutes + moments.flatMap { [$0.addingTimeInterval(-1), $0] }).sorted()

        var seen: [Int: (Score, FarmScreenState)] = [:]
        for now in times {
            let phase = WidgetState.phase(of: now, in: day)
            let score = Scoring.score(log, days: days, at: now)
            let farm = FarmScreenState(log: log, days: days, words: words, now: now, selected: nil)
            if let first = seen[phase] {
                #expect(first.0 == score, "score moved inside phase \(phase) at \(now)")
                #expect(first.1 == farm, "farm moved inside phase \(phase) at \(now)")
            } else {
                seen[phase] = (score, farm)
            }
        }
        #expect(seen.count > 5)
    }

    @Test func aGivenScoreGivesTheSameWidget() {
        let (log, days, now) = mockupScene()
        let words = Words(.arabic)
        let score = Scoring.score(log, days: days, at: now)

        #expect(
            WidgetState(log: log, days: days, words: words, now: now, score: score)
                == WidgetState(log: log, days: days, words: words, now: now))
    }

    @Test func aBrokenLogIsNeverOverwritten() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(SharedStorage.logFileName)
        try Data("not json".utf8).write(to: file)

        #expect(throws: (any Error).self) {
            try WidgetActions.markPrayed(
                .asr, in: FilePrayerLogStore(fileURL: file), at: riyadh, now: riyadhTime(11, 10, 15, 20))
        }
        #expect(try Data(contentsOf: file) == Data("not json".utf8))
    }
}

@Suite struct WidgetAdhanTests {
    @Test func showsThePreviousAndNextAdhan() {
        let (log, days, now) = mockupScene()
        let words = Words(.arabic)
        let day = days.last!

        let state = WidgetState(log: log, days: days, words: words, now: now)

        #expect(state.previousAdhan == "السابق: العصر \(words.time(day.time(of: .asr)))")
        #expect(state.nextAdhan == "التالي: المغرب \(words.time(day.time(of: .maghrib)))")
    }

    @Test func afterIshaTheNextAdhanIsTomorrowsFajr() {
        let today = DayKey(year: 2026, month: 11, day: 10)
        let now = riyadhTime(11, 10, 23, 0)
        let days = calculator.days(from: today, upTo: now, at: riyadh, in: saudi)
        let words = Words(.english)

        let state = WidgetState(log: PrayerLog(), days: days, words: words, now: now)

        #expect(state.previousAdhan == "Previous: Isha \(words.time(days.last!.time(of: .isha)))")
        #expect(state.nextAdhan == "Next: Fajr \(words.time(days.last!.nextFajr))")
    }

    @Test func onFridayAfterSunriseThePreviousIsFajrAndNextIsJumuah() {
        let friday = DayKey(year: 2026, month: 11, day: 13)
        let now = riyadhTime(11, 13, 8, 0)
        let days = calculator.days(from: friday, upTo: now, at: riyadh, in: saudi)

        let state = WidgetState(log: PrayerLog(), days: days, words: Words(.arabic), now: now)

        #expect(state.previousAdhan.hasPrefix("السابق: الفجر "))
        #expect(state.nextAdhan.hasPrefix("التالي: الجمعة "))
    }
}

@Suite struct WidgetDateAfterMidnightTests {
    @Test func theDateTurnsAtMidnight() {
        // 2 AM on Friday 2 January 2026, still in Thursday's prayer day.
        let state = WidgetState(
            log: PrayerLog(), days: ScoringFixtures.days(1), words: Words(.arabic), now: ScoringFixtures.at(0, 26))
        let friday = DayKey(year: 2026, month: 1, day: 2)
        #expect(state.weekday == "الجمعة")
        #expect(state.gregorianDate == "2 يناير 2026م")
        #expect(state.fullDateLine == "الجمعة \(Words(.arabic).hijri(HijriDate(friday)))")
    }
}
