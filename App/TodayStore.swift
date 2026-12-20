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
    static let accountKey = "account"
    static let lastSavedKey = "lastSaved"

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
    /// Sign-in and the cloud backup. Nil while sign-in isn't available, so its buttons are hidden.
    private let accountService: AccountService?
    private(set) var account: Account?
    private(set) var lastSaved: Date?
    /// Set when sign-in failed for a reason other than closing Apple's sheet, so the app shows a message.
    var signInFailed = false
    /// The last backup started, so saves run in order and a delete can wait for them.
    private var pendingBackUp: Task<Void, Never>?
    /// The Fajr alarm setting and what is scheduled from it.
    let fajrAlarm: FajrAlarmController

    init(
        store: PrayerLogStore, defaults: UserDefaults, words: Words,
        clock: @escaping @MainActor () -> Date = { Date() },
        accountService: AccountService? = nil,
        fajrAlarmScheduler: FajrAlarmScheduling = PreviewFajrAlarmScheduler()
    ) {
        self.store = store
        self.fajrAlarm = FajrAlarmController(defaults: defaults, scheduler: fajrAlarmScheduler)
        self.accountService = accountService
        self.account =
            accountService == nil
            ? nil : defaults.data(forKey: Self.accountKey).flatMap { try? JSONDecoder().decode(Account.self, from: $0) }
        self.lastSaved = defaults.object(forKey: Self.lastSavedKey) as? Date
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
        let key = StateKey(days: DaysKey(firstDay: firstDay, cityID: city.id, now: now), log: log)
        if let cached = cache.today, cached.key == key { return cached.value }
        let state = TodayState(log: log, days: days, words: words, city: words.cityName(city), now: now)
        cache.today = (key, state)
        return state
    }

    /// What the main screen adds to `state`: the sky, the arc, the action card and this week.
    var homeState: HomeState {
        let key = StateKey(days: DaysKey(firstDay: firstDay, cityID: city.id, now: now), log: log)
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
        let key = FarmKey(
            state: StateKey(days: DaysKey(firstDay: firstDay, cityID: city.id, now: now), log: log), selected: selected)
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
    private struct StateKey: Equatable {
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

    /// Switches the city from the profile. The answers, first day and log stay as they are.
    func changeCity(_ city: City) {
        var settings = OnboardingSettings(defaults: defaults)
        settings.city = city
        settings.save(to: defaults)
        self.city = city
        refresh()
        scheduleBackUp()
    }

    // MARK: Account

    var canSignIn: Bool { accountService != nil }

    var accountState: AccountState {
        AccountState(account: account, lastSaved: lastSaved, words: words, now: now)
    }

    /// Signs in, joins the phone's log with the cloud's, takes the saved city, and backs up the result.
    func signIn(with method: SignInMethod) async throws {
        guard let accountService else { return }
        let signedIn = try await accountService.signIn(with: method)
        if let backup = try await accountService.load() {
            let merged = log.merged(with: backup.log)
            try store.save(merged)
            log = merged
            if let first = merged.firstDay, first < firstDay {
                firstDay = first
                defaults.set(first.description, forKey: Self.firstDayKey)
            }
            if let city = backup.cityID.flatMap(SaudiCities.city(id:)), city != self.city {
                var settings = OnboardingSettings(defaults: defaults)
                settings.city = city
                settings.save(to: defaults)
                self.city = city
            }
        }
        account = signedIn
        defaults.set(try JSONEncoder().encode(signedIn), forKey: Self.accountKey)
        refresh()
        await backUp()
    }

    /// Signs in from a button: closing Apple's sheet is quiet, any other failure shows a message.
    func signInFromButton(with method: SignInMethod) async {
        do {
            try await signIn(with: method)
        } catch AccountError.canceled {
            // The user closed the sheet.
        } catch {
            signInFailed = true
        }
    }

    /// Signs out on the phone when the provider says the sign-in was revoked (for example from Settings).
    /// The log stays.
    func checkSignIn() async {
        guard let accountService, let signedIn = account else { return }
        guard !(await accountService.isStillSignedIn(signedIn)), account == signedIn else { return }
        try? await accountService.signOut()
        forgetAccount()
    }

    /// Stops the backup. Everything on the phone stays.
    func signOut() async throws {
        try await accountService?.signOut()
        forgetAccount()
    }

    /// Removes the account and its cloud data. The log stays on the phone. Backups stop first and any save
    /// already on its way finishes, so nothing reaches the cloud after the delete.
    func deleteAccount() async throws {
        let signedIn = account
        account = nil
        await pendingBackUp?.value
        do {
            try await accountService?.deleteAccount()
            forgetAccount()
        } catch {
            account = signedIn
            throw error
        }
    }

    /// Saves the log and city to the cloud while signed in. A failure waits for the next change.
    func backUp() async {
        guard let accountService, account != nil else { return }
        do {
            try await accountService.save(CloudBackup(log: log, cityID: city.id))
            lastSaved = clock()
            defaults.set(lastSaved, forKey: Self.lastSavedKey)
        } catch {
            // Kept on the phone; the next change tries again.
        }
    }

    private func scheduleBackUp() {
        guard account != nil else { return }
        let previous = pendingBackUp
        pendingBackUp = Task {
            await previous?.value
            await backUp()
        }
    }

    private func forgetAccount() {
        account = nil
        lastSaved = nil
        defaults.removeObject(forKey: Self.accountKey)
        defaults.removeObject(forKey: Self.lastSavedKey)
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
        scheduleBackUp()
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
            scheduleBackUp()
        } catch {
            // The log stays as it was; nothing half-saved.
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
        return "\(city.id) \(DayKey(today)) \(logged)"
    }
}
