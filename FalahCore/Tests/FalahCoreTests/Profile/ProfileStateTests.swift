import Foundation
import Testing

@testable import FalahCore

private typealias F = ScoringFixtures

@Suite struct ProfileStateTests {
    static let arabic = Words(.arabic)

    @Test func levelCardAtTheEdges() {
        let zero = ProfileState.levelCard(points: 0, words: Self.arabic)
        #expect(zero.levelText == "المستوى 1")
        #expect(zero.progress == 0)
        #expect(zero.toNextText == "باقي 100 نقطة للمستوى 2")

        let two = ProfileState.levelCard(points: 100, words: Self.arabic)
        #expect(two.levelText == "المستوى 2")
        #expect(two.progress == 0)

        let mockup = ProfileState.levelCard(points: 1720, words: Self.arabic)
        #expect(mockup.levelText == "المستوى 6")
        #expect(mockup.pointsText == "1,720 نقطة")
        #expect(abs(mockup.progress - 220.0 / 600.0) < 0.0001)
        #expect(mockup.progressLabel == "التقدم نحو المستوى 7")
        #expect(mockup.toNextText == "باقي 380 نقطة للمستوى 7")

        let seven = ProfileState.levelCard(points: 2100, words: Self.arabic)
        #expect(seven.levelText == "المستوى 7")
        #expect(seven.progress == 0)
    }

    @Test func nextBonusAtEachMilestone() {
        #expect(ProfileState.nextBonus(streak: 0, words: Self.arabic)?.text == "مكافأة 7 أيام بعد 7 أيام")
        #expect(ProfileState.nextBonus(streak: 12, words: Self.arabic)?.text == "مكافأة 30 يومًا بعد 18 يومًا")
        #expect(ProfileState.nextBonus(streak: 12, words: Self.arabic)?.points == "+100 نقطة")
        #expect(ProfileState.nextBonus(streak: 30, words: Self.arabic)?.text == "مكافأة 40 يومًا بعد 10 أيام")
        #expect(ProfileState.nextBonus(streak: 99, words: Self.arabic)?.points == "+300 نقطة")
        #expect(ProfileState.nextBonus(streak: 100, words: Self.arabic) == nil)
    }

    @Test func badgesEarnedNextAndLater() {
        let badges = ProfileState.badges(earned: [3, 7], streak: 12, words: Self.arabic)
        let days: [String] = badges.map(\.daysText)
        #expect(days == ["3", "7", "30", "40", "100"])
        let earned: [Bool] = badges.map(\.isEarned)
        #expect(earned == [true, true, false, false, false])
        let names: [String] = badges.map(\.buildingName)
        #expect(names == ["البئر", "البيت النجدي", "الفناء", "البوابة", "المسجد"])
        #expect(badges[0].spokenText == "وسام 3 أيام: حصلت عليه، فتح البئر")
        #expect(badges[2].spokenText == "وسام 30 يومًا: بعد 18 يومًا، يفتح الفناء")
        #expect(badges[3].spokenText == "وسام 40 يومًا: يفتح البوابة")
    }

    /// Days 0 to 12 (1 to 13 Jan 2026). All five on time on days 0 to 11. Today is day 12, a Tuesday, at
    /// 3:20 PM: Fajr on time, Dhuhr late, Asr due.
    static func sceneLog() -> PrayerLog {
        var log = PrayerLog()
        F.prayAll(on: 0..<12, in: &log)
        F.pray(.fajr, on: 12, in: &log)
        F.pray(.dhuhr, on: 12, .late, in: &log)
        return log
    }

    static func scene() -> ProfileState {
        ProfileState(
            log: sceneLog(), days: F.days(13), words: Self.arabic, city: SaudiCities.riyadh, now: F.at(12, 15, 20))
    }

    @Test func headerNumbersComeFromTheScore() {
        let state = Self.scene()
        #expect(state.title == "ملفي")
        #expect(state.streakTitle == "السلسلة")
        #expect(state.streakText == "12 يومًا")
        #expect(state.bestStreakText == "الأفضل: 12 يومًا")
        let score = Scoring.score(Self.sceneLog(), days: F.days(13), at: F.at(12, 15, 20))
        #expect(state.fajrStreakText == Self.arabic.days(score.currentFajrStreak))
        #expect(state.bestFajrStreakText == Self.arabic.best(score.bestFajrStreak))
        let level = ProfileState.levelCard(points: score.totalPoints, words: Self.arabic)
        #expect(state.level == level)
        #expect(state.nextBonus?.text == "مكافأة 30 يومًا بعد 18 يومًا")
    }

    @Test func theWeekSundayToSaturday() {
        let state = Self.scene()
        let names: [String] = state.week.map(\.name)
        #expect(names == ["أحد", "إثنين", "اليوم", "أربعاء", "خميس", "جمعة", "سبت"])
        let todays: [Bool] = state.week.map(\.isToday)
        #expect(todays == [false, false, true, false, false, false, false])
        #expect(state.week[0].bars == Array(repeating: RingSegment.onTime, count: 5))
        #expect(state.week[2].bars == [.onTime, .late, .due, .upcoming, .upcoming])
        #expect(state.week[3].bars == Array(repeating: RingSegment.upcoming, count: 5))
        #expect(state.week[0].spokenText == "الأحد: الخمس في وقتها")
        #expect(state.week[2].spokenText == "اليوم: الفجر في وقتها، الظهر متأخرة، العصر حان وقتها")
        #expect(state.week[3].spokenText == "الأربعاء: لم يأت بعد")
        let first = HijriDate(DayKey(year: 2026, month: 1, day: 11))
        let last = HijriDate(DayKey(year: 2026, month: 1, day: 17))
        let range = "\(Self.arabic.hijriDayMonth(first)) – \(Self.arabic.hijriDayMonth(last))"
        #expect(state.weekRange == range)
        #expect(state.weekTitle == "هذا الأسبوع")
    }

    @Test func legendAndSettings() {
        let state = Self.scene()
        let legend: [String] = state.legend.map(\.text)
        #expect(legend == ["في وقتها", "متأخرة", "لم تُسجَّل", "لم يحن"])
        #expect(state.settingsTitle == "الإعدادات")
        #expect(state.cityTitle == "المدينة")
        #expect(state.cityText == "الرياض")
    }

    @Test func aMissedDayListsEachPrayer() {
        var log = PrayerLog()
        F.prayAll(on: 0..<3, in: &log)
        F.pray(.fajr, on: 3, in: &log)
        let state = ProfileState(
            log: log, days: F.days(5), words: Self.arabic, city: SaudiCities.riyadh, now: F.at(4, 9, 0))
        // 4 Jan 2026 (day 3) is a Sunday.
        #expect(state.week[0].bars == [.onTime, .missed, .missed, .missed, .missed])
        #expect(
            state.week[0].spokenText
                == "الأحد: الفجر في وقتها، الظهر لم تُسجَّل، العصر لم تُسجَّل، المغرب لم تُسجَّل، العشاء لم تُسجَّل")
    }
}
