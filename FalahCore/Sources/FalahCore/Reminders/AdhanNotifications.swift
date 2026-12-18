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

/// One adhan's notification.
public struct AdhanNotice: Equatable, Hashable, Sendable {
    public let prayer: Prayer
    public let day: DayKey
    public let date: Date

    /// The notification's identifier: "adhan-2026-12-18-1" for that day's Dhuhr.
    public var identifier: String { AdhanNotice.prefix + "\(day.description)-\(prayer.rawValue)" }

    public static let prefix = "adhan-"
    /// iOS keeps at most 64 pending notifications; six days of five leaves room for the Fajr alarm's.
    public static let daysAhead = 6

    /// The adhans after `now` for today and the next days, up to `daysAhead` days' worth. Nothing when off.
    public static func plan(
        settings: AdhanNotificationSettings, at point: GeoPoint, now: Date, calculator: PrayerTimesCalculator,
        timeZone: TimeZone = SharedStorage.timeZone
    ) -> [AdhanNotice] {
        guard settings.isOn else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var result: [AdhanNotice] = []
        for step in 0..<daysAhead + 1 {
            guard let date = calendar.date(byAdding: .day, value: step, to: now),
                let day = try? calculator.day(
                    calendar.dateComponents([.year, .month, .day], from: date), at: point, in: timeZone)
            else { continue }
            for prayer in Prayer.allCases where day.time(of: prayer) > now {
                result.append(AdhanNotice(prayer: prayer, day: DayKey(day), date: day.time(of: prayer)))
            }
        }
        return Array(result.prefix(daysAhead * Prayer.allCases.count))
    }
}
