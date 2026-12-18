import FalahCore
import Foundation
import Observation

/// The Fajr alarm setting and what is scheduled from it. The plan is worked out in FalahCore; this keeps the
/// setting, asks for permission, and hands the plan to the scheduler.
@MainActor
@Observable
final class FajrAlarmController {
    private let defaults: UserDefaults
    private let scheduler: FajrAlarmScheduling
    private let calculator = PrayerTimesCalculator(settings: .ummAlQura)
    private(set) var settings: FajrAlarmSettings
    /// What was last handed to the scheduler.
    private(set) var plan: FajrAlarmPlan = .empty
    /// The user refused alarms (or notifications on older iOS), so the screen points to Settings.
    private(set) var isDenied = false

    init(defaults: UserDefaults, scheduler: FajrAlarmScheduling) {
        self.defaults = defaults
        self.scheduler = scheduler
        self.settings = FajrAlarmSettings(defaults: defaults)
    }

    var usesAlarmKit: Bool { scheduler.usesAlarmKit }

    /// Turning on asks for permission first; if it is refused the alarm stays off.
    /// Returns whether the setting changed.
    @discardableResult
    func setOn(_ on: Bool) async -> Bool {
        if on {
            guard await scheduler.requestAuthorization() else {
                isDenied = true
                return false
            }
            isDenied = false
        }
        settings.isOn = on
        settings.save(to: defaults)
        return true
    }

    func setMinutesBefore(_ minutes: Int) {
        settings.setMinutesBefore(minutes)
        settings.save(to: defaults)
    }

    /// Works out the next two weeks from the log and city and makes the phone match.
    func reschedule(log: PrayerLog, city: City, now: Date, words: Words) async {
        let plan = FajrAlarmPlan(
            settings: settings, log: log, at: city.location, now: now, calculator: calculator)
        self.plan = plan
        if settings.isOn { isDenied = await scheduler.authorization() == .denied }
        await scheduler.apply(plan, words: words)
    }
}
