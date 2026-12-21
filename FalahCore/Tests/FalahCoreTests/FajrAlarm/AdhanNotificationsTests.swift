import Foundation
import Testing

@testable import FalahCore

private let riyadh = SaudiCities.riyadh.location
private let saudi = TimeZone(identifier: "Asia/Riyadh")!

@Suite struct AdhanNotificationsTests {
    let calculator = PrayerTimesCalculator(settings: .ummAlQura)

    /// 2026-12-18 (a Friday) at `hour`, Riyadh time.
    func at(_ hour: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = saudi
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: hour))!
    }

    @Test func savesAndLoads() {
        let name = "adhan-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        #expect(!AdhanNotificationSettings(defaults: defaults).isOn)
        AdhanNotificationSettings(isOn: true).save(to: defaults)
        #expect(AdhanNotificationSettings(defaults: defaults).isOn)
    }

    @Test func offPlansNothing() {
        let plan = AdhanNotice.plan(
            settings: AdhanNotificationSettings(isOn: false), at: riyadh, now: at(1), calculator: calculator)
        #expect(plan.isEmpty)
    }

    func day(_ number: Int) throws -> PrayerDay {
        try calculator.day(DateComponents(year: 2026, month: 12, day: number), at: riyadh, in: saudi)
    }

    func plan(now: Date, log: PrayerLog = PrayerLog(), fajrCovered: Set<DayKey> = []) -> [AdhanNotice] {
        AdhanNotice.plan(
            settings: AdhanNotificationSettings(isOn: true), log: log, fajrCoveredDays: fajrCovered, at: riyadh,
            now: now, calculator: calculator)
    }

    @Test func plansThreeDaysOfAdhansAndReminders() throws {
        let result = plan(now: at(12))
        let today = try day(18)
        let adhans = result.filter { $0.kind == .adhan }
        let reminders = result.filter { $0.kind == .reminder }

        #expect(adhans.count == 15)
        #expect(reminders.count == 15)
        // At noon Fajr and Dhuhr's adhans have passed, so today's adhans start with Asr…
        #expect(adhans.first == AdhanNotice(prayer: .asr, day: DayKey(today), date: today.time(of: .asr)))
        #expect(adhans.first?.identifier == "adhan-2026-12-18-2")
        // …but Dhuhr's reminder, an hour after its adhan, is still ahead.
        let dhuhr = today.time(of: .dhuhr).addingTimeInterval(3600)
        #expect(reminders.first == AdhanNotice(.reminder, prayer: .dhuhr, day: DayKey(today), date: dhuhr))
        #expect(reminders.first?.identifier == "adhan-reminder-2026-12-18-1")
        #expect(result.allSatisfy { $0.date > at(12) })
        #expect(result == result.sorted { $0.date < $1.date })
        #expect(Set(result.map(\.identifier)).count == 30)
    }

    @Test func aLoggedPrayerGetsNoReminder() throws {
        let today = try day(18)
        var log = PrayerLog()
        try log.markPrayed(.dhuhr, in: today, at: at(12))
        let result = plan(now: at(12), log: log)
        #expect(!result.contains { $0.kind == .reminder && $0.prayer == .dhuhr && $0.day == DayKey(today) })
    }

    @Test func fajrsReminderComesBeforeSunrise() throws {
        let result = plan(now: at(1))
        let today = try day(18)
        let fajr = try #require(result.first { $0.kind == .reminder && $0.prayer == .fajr })
        #expect(fajr.date <= today.sunrise.addingTimeInterval(-10 * 60))
        #expect(fajr.date > today.time(of: .fajr))
    }

    @Test func fajrDaysCoveredByTheAlarmGetNoFajrReminder() throws {
        let today = try day(18)
        let result = plan(now: at(1), fajrCovered: [DayKey(today)])
        #expect(!result.contains { $0.kind == .reminder && $0.prayer == .fajr && $0.day == DayKey(today) })
        #expect(result.contains { $0.kind == .reminder && $0.prayer == .fajr })
    }

    @Test func words() throws {
        let today = try calculator.day(DateComponents(year: 2026, month: 12, day: 18), at: riyadh, in: saudi)
        let jumuah = AdhanNotice(prayer: .dhuhr, day: DayKey(today), date: today.time(of: .dhuhr))
        let asr = AdhanNotice(prayer: .asr, day: DayKey(today), date: today.time(of: .asr))
        let arabic = Words(.arabic)
        #expect(arabic.adhanTitle(jumuah) == "حان وقت الجمعة")
        #expect(arabic.adhanTitle(asr) == "حان وقت العصر")
        #expect(arabic.adhanBody(asr) == "\(arabic.time(asr.date)) · حيّ على الصلاة")
        #expect(Words(.english).adhanTitle(asr) == "Time for Asr")
        #expect(arabic.alarmAndAdhanTitle == "المنبّه والأذان")
        let reminder = AdhanNotice(.reminder, prayer: .asr, day: DayKey(today), date: today.time(of: .asr))
        #expect(arabic.reminderTitle(reminder) == "صلّيت العصر؟")
        #expect(Words(.english).reminderTitle(reminder) == "Did you pray Asr?")
    }

    @Test func loggingAPrayerNamesTheRemindersAskingAboutIt() throws {
        let today = try day(18)
        let key = DayKey(today)
        let asr = try #require(
            plan(now: at(12)).first { $0.kind == .reminder && $0.prayer == .asr && $0.day == key })
        #expect(AdhanNotice.askingIdentifiers(for: .asr, on: key) == [asr.identifier])
        #expect(AdhanNotice.askingIdentifiers(for: .asr, on: key) == ["adhan-reminder-2026-12-18-2"])
    }

    @Test func loggingFajrAlsoNamesTheAlarmsFollowUp() throws {
        let tomorrow = try day(19)
        let key = DayKey(tomorrow)
        let alarm = FajrAlarmPlan(
            settings: FajrAlarmSettings(isOn: true), log: PrayerLog(), at: riyadh, now: at(12),
            calculator: calculator, timeZone: saudi)
        let checkIn = try #require(alarm.checkIns.first { $0.day == key })
        let ids = AdhanNotice.askingIdentifiers(for: .fajr, on: key)
        #expect(ids.count == 2)
        #expect(ids.contains(AdhanNotice(.reminder, prayer: .fajr, day: key, date: Date()).identifier))
        #expect(ids.contains(checkIn.identifier))
    }
}
