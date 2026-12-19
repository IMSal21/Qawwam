import Foundation
import Testing

@testable import FalahCore

private let riyadh = SaudiCities.riyadh.location
private let jeddah = SaudiCities.city(id: "jeddah")!.location
private let saudi = TimeZone(identifier: "Asia/Riyadh")!

@Suite struct FajrAlarmSettingsTests {
    static func freshDefaults() -> UserDefaults {
        let name = "fajr-alarm-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func aFreshInstallIsOffAtFifteenMinutesBefore() {
        let settings = FajrAlarmSettings(defaults: Self.freshDefaults())
        #expect(!settings.isOn)
        #expect(settings.minutesBefore == 15)
    }

    @Test func savesAndLoads() {
        let defaults = Self.freshDefaults()
        let saved = FajrAlarmSettings(isOn: true, minutesBefore: 0)
        saved.save(to: defaults)
        #expect(FajrAlarmSettings(defaults: defaults) == saved)
    }

    @Test func aNumberThatIsNotAChoiceReadsAsTheDefault() {
        let defaults = Self.freshDefaults()
        defaults.set(true, forKey: "fajrAlarmOn")
        defaults.set(7, forKey: "fajrAlarmMinutesBefore")
        #expect(FajrAlarmSettings(defaults: defaults).minutesBefore == 15)
        #expect(FajrAlarmSettings(minutesBefore: -7).minutesBefore == 15)
    }

    @Test func settingTheMinutesIgnoresAnythingElse() {
        var settings = FajrAlarmSettings(isOn: true, minutesBefore: 30)
        settings.setMinutesBefore(45)
        #expect(settings.minutesBefore == 45)
        settings.setMinutesBefore(25)
        #expect(settings.minutesBefore == 45)
        settings.setMinutesBefore(-5)
        #expect(settings.minutesBefore == -5)
        settings.setMinutesBefore(-15)
        #expect(settings.minutesBefore == -5)
    }

    @Test func snoozeIsTenMinutesUntilChosenAndOnlyTakesAChoice() {
        let defaults = Self.freshDefaults()
        var settings = FajrAlarmSettings(defaults: defaults)
        #expect(settings.snoozeMinutes == 10)
        settings.setSnoozeMinutes(15)
        settings.setSnoozeMinutes(7)
        #expect(settings.snoozeMinutes == 15)
        settings.save(to: defaults)
        #expect(FajrAlarmSettings(defaults: defaults).snoozeMinutes == 15)
        #expect(FajrAlarmSettings(snoozeMinutes: 3).snoozeMinutes == 10)
    }
}

@Suite struct FajrAlarmPlanTests {
    let calculator = PrayerTimesCalculator(settings: .ummAlQura)

    /// 2026-12-18 at `hour`:`minute`, Riyadh time.
    func at(_ hour: Int, _ minute: Int = 0, day: Int = 18) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = saudi
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func fajr(day: Int, at point: GeoPoint = riyadh) throws -> PrayerDay {
        try calculator.day(DateComponents(year: 2026, month: 12, day: day), at: point, in: saudi)
    }

    func plan(
        _ settings: FajrAlarmSettings, now: Date, log: PrayerLog = PrayerLog(), at point: GeoPoint = riyadh
    ) -> FajrAlarmPlan {
        FajrAlarmPlan(settings: settings, log: log, at: point, now: now, calculator: calculator)
    }

    @Test func offPlansNothing() {
        let result = plan(FajrAlarmSettings(isOn: false), now: at(1))
        #expect(result == .empty)
    }

    @Test func plansFourteenDaysStartingWithTonightsFajr() throws {
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15), now: at(1))

        #expect(result.alarms.count == 14)
        #expect(result.alarms.first?.day == DayKey(year: 2026, month: 12, day: 18))
        #expect(result.alarms.last?.day == DayKey(year: 2026, month: 12, day: 31))
        for (index, alarm) in result.alarms.enumerated() {
            let day = try fajr(day: 18 + index)
            #expect(alarm.fajr == day.time(of: .fajr))
            #expect(alarm.fireDate == day.time(of: .fajr).addingTimeInterval(-15 * 60))
            #expect(alarm.minutesBefore == 15)
        }
    }

    @Test func afterTodaysFajrTheFirstAlarmIsTomorrow() {
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 0), now: at(9))
        #expect(result.alarms.first?.day == DayKey(year: 2026, month: 12, day: 19))
        #expect(result.alarms.count == 14)
    }

    @Test func anAlarmWhoseTimeHasPassedIsSkippedEvenBeforeTheAdhan() throws {
        let today = try fajr(day: 18)
        // Ten minutes before the adhan, with the alarm set for thirty minutes before.
        let now = today.time(of: .fajr).addingTimeInterval(-10 * 60)
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 30), now: now)
        #expect(result.alarms.first?.day == DayKey(year: 2026, month: 12, day: 19))
    }

    @Test func atTheAdhanTheAlarmIsAtFajr() throws {
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 0), now: at(1))
        let today = try fajr(day: 18)
        #expect(result.alarms.first?.fireDate == today.time(of: .fajr))
    }

    @Test func afterTheAdhanForALateIqamah() throws {
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: -10), now: at(1))
        let today = try fajr(day: 18)
        #expect(result.alarms.first?.fireDate == today.time(of: .fajr).addingTimeInterval(10 * 60))
        #expect(result.alarms.first?.minutesBefore == -10)
        // Five minutes after the adhan, today's alarm ten minutes after it is still ahead.
        let soon = plan(
            FajrAlarmSettings(isOn: true, minutesBefore: -10), now: today.time(of: .fajr).addingTimeInterval(5 * 60))
        #expect(soon.alarms.first?.day == DayKey(today))
    }

    @Test func timesFollowTheCity() throws {
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 0), now: at(1), at: jeddah)
        let inJeddah = try fajr(day: 18, at: jeddah)
        let inRiyadh = try fajr(day: 18)
        #expect(result.alarms.first?.fireDate == inJeddah.time(of: .fajr))
        #expect(result.alarms.first?.fireDate != inRiyadh.time(of: .fajr))
    }

    @Test func eachDayGetsAFollowUpTwentyMinutesAfterTheAdhan() throws {
        let result = plan(FajrAlarmSettings(isOn: true), now: at(1))
        #expect(result.checkIns.count == 14)
        let first = try #require(result.checkIns.first)
        let today = try fajr(day: 18)
        #expect(first.date == today.time(of: .fajr).addingTimeInterval(20 * 60))
        #expect(first.identifier == "fajr-check-2026-12-18")
    }

    @Test func theFollowUpStaysAfterTheAlarmHasRung() throws {
        let today = try fajr(day: 18)
        let now = today.time(of: .fajr).addingTimeInterval(5 * 60)
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 0), now: now)
        #expect(result.alarms.first?.day == DayKey(year: 2026, month: 12, day: 19))
        #expect(result.checkIns.first?.day == DayKey(today))
    }

    @Test func aDayWhoseFajrIsLoggedGetsNoFollowUp() throws {
        let today = try fajr(day: 18)
        var log = PrayerLog()
        let prayedAt = today.time(of: .fajr).addingTimeInterval(5 * 60)
        try log.markPrayed(.fajr, in: today, at: prayedAt)
        let result = plan(FajrAlarmSettings(isOn: true, minutesBefore: 0), now: prayedAt, log: log)
        #expect(result.checkIns.first?.day == DayKey(year: 2026, month: 12, day: 19))
    }

    @Test func idsAreStableForATimeAndChangeWhenItMoves() throws {
        let first = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15), now: at(1))
        let again = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15), now: at(2))
        let moved = plan(FajrAlarmSettings(isOn: true, minutesBefore: 20), now: at(1))

        #expect(first.alarms.map(\.id) == again.alarms.map(\.id))
        #expect(Set(first.alarms.map(\.id)).isDisjoint(with: moved.alarms.map(\.id)))
        #expect(Set(first.alarms.map(\.id)).count == 14)
        #expect(first.alarms.allSatisfy { FajrAlarmPlan.isFajrAlarm($0.id) })
        #expect(!FajrAlarmPlan.isFajrAlarm(UUID()))
    }

    @Test func aNewSnoozeLengthMakesNewAlarms() {
        let ten = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15, snoozeMinutes: 10), now: at(1))
        let five = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15, snoozeMinutes: 5), now: at(1))
        #expect(five.alarms.allSatisfy { $0.snoozeMinutes == 5 })
        #expect(five.alarms.map(\.fireDate) == ten.alarms.map(\.fireDate))
        #expect(Set(ten.alarms.map(\.id)).isDisjoint(with: five.alarms.map(\.id)))
        #expect(five.alarms.allSatisfy { FajrAlarmPlan.isFajrAlarm($0.id) })
    }

    @Test func changesCancelWhatIsNoLongerWantedAndAddWhatIsMissing() throws {
        let old = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15), now: at(1))
        let new = plan(FajrAlarmSettings(isOn: true, minutesBefore: 15), now: at(9))
        let stray = UUID()
        let scheduled = Set(old.alarms.map(\.id)).union([stray])

        let changes = new.changes(scheduled: scheduled)

        // Today's alarm has passed and tomorrow's onwards stay; the stray goes; one new day is added at the end.
        #expect(changes.cancel == [old.alarms[0].id, stray])
        #expect(changes.add.map(\.day) == [DayKey(year: 2027, month: 1, day: 1)])
    }

    @Test func turningOffCancelsEverything() {
        let old = plan(FajrAlarmSettings(isOn: true), now: at(1))
        let changes = FajrAlarmPlan.empty.changes(scheduled: Set(old.alarms.map(\.id)))
        #expect(changes.cancel == Set(old.alarms.map(\.id)))
        #expect(changes.add.isEmpty)
    }
}
