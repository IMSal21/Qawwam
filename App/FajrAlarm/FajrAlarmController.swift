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
    private(set) var adhanSettings: AdhanNotificationSettings
    /// What was last handed to the scheduler.
    private(set) var plan: FajrAlarmPlan = .empty
    private(set) var adhans: [AdhanNotice] = []
    /// The user refused alarms (or notifications on older iOS), so the screen points to Settings.
    private(set) var isDenied = false

    init(defaults: UserDefaults, scheduler: FajrAlarmScheduling) {
        self.defaults = defaults
        self.scheduler = scheduler
        self.settings = FajrAlarmSettings(defaults: defaults)
        self.adhanSettings = AdhanNotificationSettings(defaults: defaults)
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

    /// Turning on asks for notifications first; if they are refused it stays off. Returns whether it changed.
    @discardableResult
    func setAdhanOn(_ on: Bool) async -> Bool {
        if on {
            guard await scheduler.requestNotificationAuthorization() else {
                isDenied = true
                return false
            }
            isDenied = false
        }
        adhanSettings.isOn = on
        adhanSettings.save(to: defaults)
        return true
    }

    /// Sets a test alarm a minute from now. Asks for permission first if needed. Returns whether it was set.
    func test(words: Words) async -> Bool {
        if await scheduler.authorization() != .authorized {
            guard await scheduler.requestAuthorization() else {
                isDenied = true
                return false
            }
        }
        isDenied = false
        await scheduler.scheduleTest(snoozeMinutes: settings.snoozeMinutes, words: words)
        return true
    }

    func setMinutesBefore(_ minutes: Int) {
        settings.setMinutesBefore(minutes)
        settings.save(to: defaults)
    }

    func setSnoozeMinutes(_ minutes: Int) {
        settings.setSnoozeMinutes(minutes)
        settings.save(to: defaults)
    }

    /// Removes the «صلّيت …؟» notifications about a prayer the moment it is logged, before any reschedule.
    func withdrawFollowUps(for prayer: Prayer, on day: DayKey) {
        scheduler.withdrawFollowUps(for: prayer, on: day)
    }

    /// The reschedule running now, and how many have been asked for.
    private var running: Task<Void, Never>?
    private var requests = 0

    /// Works out the next two weeks from the log and city and makes the phone match. One runs at a time, and
    /// only the latest: two at once (the app opening, then a prayer logged) could each clear the pending
    /// notifications and the older one put back a reminder for a prayer just logged.
    func reschedule(log: PrayerLog, city: City, now: Date, words: Words) async {
        requests += 1
        let request = requests
        let previous = running
        let task = Task { @MainActor in
            await previous?.value
            guard request == self.requests else { return }
            await self.apply(log: log, city: city, now: now, words: words)
        }
        running = task
        await task.value
    }

    private func apply(log: PrayerLog, city: City, now: Date, words: Words) async {
        let plan = FajrAlarmPlan(
            settings: settings, log: log, at: city.location, now: now, calculator: calculator)
        self.plan = plan
        let adhans = AdhanNotice.plan(
            settings: adhanSettings, log: log, fajrCoveredDays: Set(plan.checkIns.map(\.day)), at: city.location,
            now: now, calculator: calculator)
        self.adhans = adhans
        if settings.isOn { isDenied = await scheduler.authorization() == .denied }
        await scheduler.apply(plan, adhans: adhans, words: words)
    }
}
