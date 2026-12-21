import Foundation

/// Whether a small notification comes at each of the five adhans, kept in the App Group's defaults.
public struct AdhanNotificationSettings: Equatable, Sendable {
    static let onKey = "adhanNotificationsOn"

    public var isOn: Bool

    public init(isOn: Bool = false) {
        self.isOn = isOn
    }

    public init(defaults: UserDefaults) {
        isOn = defaults.bool(forKey: Self.onKey)
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(isOn, forKey: Self.onKey)
    }
}

/// One adhan's notification, or the reminder an hour after it when the prayer isn't logged yet.
public struct AdhanNotice: Equatable, Hashable, Sendable {
    public enum Kind: String, Sendable {
        /// "حان وقت العصر", with no button.
        case adhan
        /// "صلّيت العصر؟" an hour later, with a «صلّيت» button (Meshari, 2026-12-18).
        case reminder
    }

    public let kind: Kind
    public let prayer: Prayer
    public let day: DayKey
    public let date: Date

    public init(_ kind: Kind = .adhan, prayer: Prayer, day: DayKey, date: Date) {
        self.kind = kind
        self.prayer = prayer
        self.day = day
        self.date = date
    }

    /// The notification's identifier: "adhan-2026-12-18-1" for that day's Dhuhr, "adhan-reminder-2026-12-18-1"
    /// for its reminder.
    public var identifier: String {
        AdhanNotice.prefix + (kind == .reminder ? "reminder-" : "") + "\(day.description)-\(prayer.rawValue)"
    }

    public static let prefix = "adhan-"

    /// The ids of the «صلّيت …؟» notifications that ask about `prayer` on `day`: the reminder an hour after its
    /// adhan, and for Fajr also the Fajr alarm's «صلّيت الفجر؟». Logging the prayer withdraws them, wherever it is
    /// logged from, so they never ask about a prayer already logged (Meshari, 2026-12-21).
    public static func followUpIdentifiers(for prayer: Prayer, on day: DayKey) -> [String] {
        let reminder = AdhanNotice(.reminder, prayer: prayer, day: day, date: .distantPast).identifier
        guard prayer == .fajr else { return [reminder] }
        return [reminder, FajrCheckIn(day: day, date: .distantPast).identifier]
    }
    /// iOS keeps at most 64 pending notifications: three days of adhans and reminders (30) leaves room for the
    /// Fajr alarm's (28).
    public static let daysAhead = 3
    /// The reminder comes this long after the adhan…
    public static let reminderAfter: TimeInterval = 60 * 60
    /// …or earlier, so it is at least this long before the prayer's time ends (Fajr ends at sunrise).
    public static let reminderBeforeEnd: TimeInterval = 10 * 60

    /// The adhans and reminders after `now` for today and the next days, up to `daysAhead` days' worth of each.
    /// A prayer already in `log` gets no reminder, and nor does Fajr on `fajrCoveredDays` (the Fajr alarm's
    /// «صلّيت الفجر؟» covers it). Nothing when off. Sorted by time.
    public static func plan(
        settings: AdhanNotificationSettings, log: PrayerLog = PrayerLog(), fajrCoveredDays: Set<DayKey> = [],
        at point: GeoPoint, now: Date, calculator: PrayerTimesCalculator, timeZone: TimeZone = SharedStorage.timeZone
    ) -> [AdhanNotice] {
        guard settings.isOn else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var adhans: [AdhanNotice] = []
        var reminders: [AdhanNotice] = []
        for step in 0..<daysAhead + 1 {
            guard let date = calendar.date(byAdding: .day, value: step, to: now),
                let day = try? calculator.day(
                    calendar.dateComponents([.year, .month, .day], from: date), at: point, in: timeZone)
            else { continue }
            let key = DayKey(day)
            for prayer in Prayer.allCases {
                let adhan = day.time(of: prayer)
                if adhan > now { adhans.append(AdhanNotice(prayer: prayer, day: key, date: adhan)) }

                let latest = day.window(for: prayer).end.addingTimeInterval(-reminderBeforeEnd)
                let reminder = min(adhan.addingTimeInterval(reminderAfter), latest)
                guard reminder > now, reminder > adhan, log.entry(for: prayer, in: day) == nil,
                    !(prayer == .fajr && fajrCoveredDays.contains(key))
                else { continue }
                reminders.append(AdhanNotice(.reminder, prayer: prayer, day: key, date: reminder))
            }
        }
        let limit = daysAhead * Prayer.allCases.count
        return (adhans.prefix(limit) + reminders.prefix(limit)).sorted { $0.date < $1.date }
    }
}
