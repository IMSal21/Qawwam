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

    @Test func plansEveryAdhanAheadForSixDays() throws {
        let plan = AdhanNotice.plan(
            settings: AdhanNotificationSettings(isOn: true), at: riyadh, now: at(13), calculator: calculator)
        let today = try calculator.day(DateComponents(year: 2026, month: 12, day: 18), at: riyadh, in: saudi)

        #expect(plan.count == 30)
        // Fajr and Dhuhr have passed at 1 PM, so today starts with Asr.
        #expect(plan.first == AdhanNotice(prayer: .asr, day: DayKey(today), date: today.time(of: .asr)))
        #expect(plan.allSatisfy { $0.date > at(13) })
        #expect(Set(plan.map(\.identifier)).count == 30)
        #expect(plan.first?.identifier == "adhan-2026-12-18-2")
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
    }
}
