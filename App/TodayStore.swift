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
    /// The app's words, in the language chosen on the first onboarding step or in the settings.
    private(set) var words: Words
    private(set) var firstDay: DayKey
    /// The city the times are worked out for: the one chosen in onboarding, or Riyadh until then.
    private(set) var city: City
    private(set) var isOnboarded: Bool
    private(set) var log: PrayerLog
    private(set) var now: Date
    /// The Fajr alarm setting and what is scheduled from it.
    let fajrAlarm: FajrAlarmController
    /// Where iOS reads the app's languages (`AppleLanguages`), for its own text: permission prompts and the app's
    /// name. Only the real app sets it, so tests and demo scenes leave the simulator's languages alone.
    private let systemLanguages: UserDefaults?

    init(
        store: PrayerLogStore, defaults: UserDefaults, words: Words,
        clock: @escaping @MainActor () -> Date = { Date() },
        fajrAlarmScheduler: FajrAlarmScheduling = PreviewFajrAlarmScheduler(),
        systemLanguages: UserDefaults? = nil
    ) {
        self.store = store
        self.systemLanguages = systemLanguages
        self.fajrAlarm = FajrAlarmController(defaults: defaults, scheduler: fajrAlarmScheduler)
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

    /// Prayer days from the first day up to the one containing now. Worked out again only when the first day,
    /// the city or the clock changes, since the screens read it many times while redrawing.
    var days: [PrayerDay] {
        let key = DaysKey(firstDay: firstDay, cityID: city.id, now: now)
        if let cached = cache.days, cached.key == key { return cached.value }
        let days = calculator.days(from: firstDay, upTo: now, at: city.location, in: Self.saudi)
        cache.days = (key, days)
        return days
    }

    var state: TodayState {
        let key = stateKey
        if let cached = cache.today, cached.key == key { return cached.value }
        let state = TodayState(log: log, days: days, words: words, city: words.cityName(city), now: now)
        cache.today = (key, state)
        return state
    }

    /// What the main screen adds to `state`: the sky, the arc, the action card and this week.
    var homeState: HomeState {
        let key = stateKey
        if let cached = cache.home, cached.key == key { return cached.value }
        let state = HomeState(log: log, days: days, words: words, now: now)
        cache.home = (key, state)
        return state
    }

    /// The prayer-times card for `day`, or for the open prayer day when nil. Days before the first one come from
    /// the log's range; days ahead are worked out on the spot.
    func dayStrip(for day: DayKey?) -> DayStrip? {
        let days = days
        guard let current = days.last.map(DayKey.init) else { return nil }
        let target = day ?? current
        let prayerDay =
            days.first { DayKey($0) == target }
            ?? (try? calculator.day(
                DateComponents(year: target.year, month: target.month, day: target.day), at: city.location,
                in: Self.saudi))
        guard let prayerDay else { return nil }
        return DayStrip(day: prayerDay, current: current, firstDay: firstDay, log: log, words: words, now: now)
    }

    /// What the widgets show, or nil before onboarding, as in the widget extension.
    var widgetState: WidgetState? {
        let days = self.days
        guard isOnboarded, !days.isEmpty else { return nil }
        return WidgetState(log: log, days: days, words: words, now: now)
    }

    /// The farm screen for the current month, with `selected` (or today) on the day card.
    func farmState(selected: DayKey?) -> FarmScreenState {
        let key = FarmKey(state: stateKey, selected: selected)
        if let cached = cache.farm[selected], cached.key == key { return cached.value }
        let state = FarmScreenState(log: log, days: days, words: words, now: now, selected: selected)
        // One entry per selected day; drop them all when the log or clock moves on.
        if cache.farm.values.contains(where: { $0.key.state != key.state }) { cache.farm = [:] }
        cache.farm[selected] = (key, state)
        return state
    }

    // MARK: Cache

    /// What `days` depends on.
    private struct DaysKey: Equatable {
        let firstDay: DayKey
        let cityID: String
        let now: Date
    }

    /// What the screen states depend on.
    private var stateKey: StateKey {
        StateKey(language: words.language, days: DaysKey(firstDay: firstDay, cityID: city.id, now: now), log: log)
    }

    private struct StateKey: Equatable {
        let language: AppLanguage
        let days: DaysKey
        let log: PrayerLog
    }

    private struct FarmKey: Equatable {
        let state: StateKey
        let selected: DayKey?
    }

    /// The last results, so redrawing the main screen (for example while turning the farm) doesn't work
    /// out every prayer day and score again. Not observed: reading the states still observes what they
    /// depend on through the keys.
    private struct Cache {
        var days: (key: DaysKey, value: [PrayerDay])?
        var today: (key: StateKey, value: TodayState)?
        var home: (key: StateKey, value: HomeState)?
        var farm: [DayKey?: (key: FarmKey, value: FarmScreenState)] = [:]
    }

    @ObservationIgnored private var cache = Cache()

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

    /// Switches the app's language, from the first onboarding step or the settings. Saved in the App Group so
    /// the widgets and notifications follow it. Every screen redraws in the new language and direction at once.
    func setLanguage(_ language: AppLanguage) {
        LanguageSetting.save(language, to: defaults)
        guard language != words.language else { return }
        words = Words(language)
        // iOS's own text follows the app's languages from the next launch.
        systemLanguages?.set([language.rawValue], forKey: "AppleLanguages")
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
        let logged = change { log, day, now in
            try log.markPrayed(prayer, in: day, at: now, inCongregation: inCongregation)
        }
        // Its «صلّيت …؟» goes now; the reschedule that follows the log change keeps it gone.
        if let logged { fajrAlarm.withdrawFollowUps(for: prayer, on: DayKey(logged)) }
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

    /// Returns the prayer day that was changed, or nil when nothing was saved.
    @discardableResult
    private func change(_ edit: (inout PrayerLog, PrayerDay, Date) throws -> Void) -> PrayerDay? {
        refresh()
        guard let day = days.last else { return nil }
        var updated = log
        do {
            try edit(&updated, day, now)
            try store.save(updated)
            log = updated
            return day
        } catch {
            // The log stays as it was; nothing half-saved.
            return nil
        }
    }

    // MARK: Fajr alarm

    /// Sets the Fajr alarm for the next two weeks from the current log, city and time. Nothing before onboarding.
    func rescheduleFajrAlarm() async {
        guard isOnboarded else { return }
        await fajrAlarm.reschedule(log: log, city: city, now: clock(), words: words)
    }

    func setFajrAlarm(on: Bool) async {
        guard await fajrAlarm.setOn(on) else { return }
        await rescheduleFajrAlarm()
    }

    func setAdhanNotifications(on: Bool) async {
        guard await fajrAlarm.setAdhanOn(on) else { return }
        await rescheduleFajrAlarm()
    }

    /// A test alarm in a minute, from «جرّب المنبّه».
    func testFajrAlarm() async -> Bool {
        await fajrAlarm.test(words: words)
    }

    func setFajrAlarmMinutesBefore(_ minutes: Int) async {
        fajrAlarm.setMinutesBefore(minutes)
        await rescheduleFajrAlarm()
    }

    func setFajrAlarmSnoozeMinutes(_ minutes: Int) async {
        fajrAlarm.setSnoozeMinutes(minutes)
        await rescheduleFajrAlarm()
    }

    /// Changes whenever the alarms and reminders should be worked out again: a new city, a new day, or a prayer logged.
    var fajrAlarmSignature: String {
        guard isOnboarded, let today = try? calculator.prayerDay(containing: now, at: city.location, in: Self.saudi)
        else { return "" }
        let logged = Prayer.allCases.filter { log.entry(for: $0, in: today) != nil }.map(\.rawValue)
        return "\(city.id) \(DayKey(today)) \(logged) \(words.language.rawValue)"
    }
}
