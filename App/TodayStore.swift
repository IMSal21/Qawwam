import Foundation
import Observation
import FalahCore

/// Holds the prayer log for the today screen: loads it, saves every change, and re-reads the clock.
@MainActor
@Observable
final class TodayStore {
    static let saudi = SharedStorage.timeZone
    static let appGroup = SharedStorage.appGroup
    private static let firstDayKey = SharedStorage.firstDayKey

    private let store: PrayerLogStore
    private let defaults: UserDefaults
    private let clock: @MainActor () -> Date
    private let calculator = PrayerTimesCalculator(settings: .ummAlQura)
    let words: Words
    private(set) var firstDay: DayKey
    /// The city the times are worked out for: the one chosen in onboarding, or Riyadh until then.
    private(set) var city: City
    private(set) var isOnboarded: Bool
    private(set) var log: PrayerLog
    private(set) var now: Date

    init(
        store: PrayerLogStore, defaults: UserDefaults, words: Words,
        clock: @escaping @MainActor () -> Date = { Date() }
    ) {
        self.store = store
        self.defaults = defaults
        self.clock = clock
        self.words = words
        let now = clock()
        self.now = now
        self.log = (try? store.load()) ?? PrayerLog()
        let settings = OnboardingSettings(defaults: defaults)
        let city = settings.city ?? SaudiCities.riyadh
        self.city = city
        self.isOnboarded = settings.isDone
        let today = (try? calculator.prayerDay(containing: now, at: city.location, in: Self.saudi)).map(DayKey.init)
        if let saved = defaults.string(forKey: Self.firstDayKey).flatMap(DayKey.init) {
            firstDay = saved
        } else {
            firstDay = today ?? DayKey(year: 2026, month: 1, day: 1)
            defaults.set(firstDay.description, forKey: Self.firstDayKey)
        }
    }

    /// Prayer days from the first day up to the one containing now.
    var days: [PrayerDay] {
        calculator.days(from: firstDay, upTo: now, at: city.location, in: Self.saudi)
    }

    var state: TodayState {
        TodayState(log: log, days: days, words: words, city: words.cityName(city), now: now)
    }

    /// What the main screen adds to `state`: the sky, the arc, the action card and this week.
    var homeState: HomeState {
        HomeState(log: log, days: days, words: words, now: now)
    }

    /// What the widgets show, or nil before onboarding, as in the widget extension.
    var widgetState: WidgetState? {
        let days = self.days
        guard isOnboarded, !days.isEmpty else { return nil }
        return WidgetState(log: log, days: days, words: words, now: now)
    }

    /// The farm screen for the current month, with `selected` (or today) on the day card.
    func farmState(selected: DayKey?) -> FarmScreenState {
        FarmScreenState(log: log, days: days, words: words, now: now, selected: selected)
    }

    /// Saves the city and answers from onboarding. The farm and streak start today.
    func finishOnboarding(city: City, reasons: Set<OnboardingReason>) {
        OnboardingSettings(isDone: true, city: city, reasons: reasons).save(to: defaults)
        self.city = city
        refresh()
        if let today = try? calculator.prayerDay(containing: now, at: city.location, in: Self.saudi) {
            firstDay = DayKey(today)
            defaults.set(firstDay.description, forKey: Self.firstDayKey)
        }
        isOnboarded = true
    }

    /// Switches the city from the profile. The answers, first day and log stay as they are.
    func changeCity(_ city: City) {
        var settings = OnboardingSettings(defaults: defaults)
        settings.city = city
        settings.save(to: defaults)
        self.city = city
        refresh()
    }

    /// The profile screen.
    var profileState: ProfileState {
        ProfileState(log: log, days: days, words: words, city: city, now: now)
    }

    /// Today's prayer day in `city`, for the onboarding preview.
    func previewDay(in city: City) -> PrayerDay? {
        try? calculator.prayerDay(containing: clock(), at: city.location, in: Self.saudi)
    }

    func refresh() {
        now = clock()
    }

    /// Reads the log again, for prayers logged from a widget while the app was in the background.
    func reloadLog() {
        guard let saved = try? store.load(), saved != log else { return }
        log = saved
    }

    func markPrayed(_ prayer: Prayer, inCongregation: Bool) {
        change { log, day, now in try log.markPrayed(prayer, in: day, at: now, inCongregation: inCongregation) }
    }

    func undo(_ prayer: Prayer) {
        change { log, day, now in try log.unmark(prayer, in: day, at: now) }
    }

    func setTiming(_ timing: PrayerTiming, for prayer: Prayer) {
        change { log, day, now in try log.setTiming(timing, for: prayer, in: day, at: now) }
    }

    func toggleCongregation(for prayer: Prayer) {
        change { log, day, now in
            let on = log.entry(for: prayer, in: day)?.inCongregation ?? false
            try log.setCongregation(!on, for: prayer, in: day, at: now)
        }
    }

    private func change(_ edit: (inout PrayerLog, PrayerDay, Date) throws -> Void) {
        refresh()
        guard let day = days.last else { return }
        var updated = log
        do {
            try edit(&updated, day, now)
            try store.save(updated)
            log = updated
        } catch {
            // The log stays as it was; nothing half-saved.
        }
    }
}
