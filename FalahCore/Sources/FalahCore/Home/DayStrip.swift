import Foundation

/// The prayer-times card on the main screen for any day the arrows reach: back to the user's first day and up
/// to a week ahead. It shows that day's five times and what was logged. No UI.
public struct DayStrip: Equatable, Sendable {
    /// How far ahead the arrows go.
    public static let daysAhead = 7

    public let day: DayKey
    /// "اليوم · السبت 14 رجب", "أمس · الجمعة 13 رجب", "غدًا · الأحد 15 رجب", or "الاثنين 16 رجب" further out.
    /// Relative to the calendar day, which turns at midnight.
    public let title: String
    public let rows: [TodayState.Row]
    /// The prayer day open now, the only one whose prayers can be logged.
    public let isCurrent: Bool
    public let canGoBack: Bool
    public let canGoForward: Bool
    public let backLabel: String
    public let forwardLabel: String

    /// `current` is the prayer day containing `now`.
    public init(day: PrayerDay, current: DayKey, firstDay: DayKey, log: PrayerLog, words: Words, now: Date) {
        let key = DayKey(day)
        self.day = key
        let date = "\(words.weekday(key)) \(words.hijriDayMonth(HijriDate(key)))"
        let calendarDay = DayKey(calendarDayOf: now)
        let relative: String? =
            switch key {
            case calendarDay.adding(days: -1): words.yesterday
            case calendarDay: words.today
            case calendarDay.adding(days: 1): words.tomorrow
            default: nil
            }
        title = relative.map { "\($0) · \(date)" } ?? date
        rows = Prayer.allCases.map { TodayState.row($0, log: log, day: day, key: key, words: words, now: now) }
        isCurrent = key == current
        canGoBack = key > min(firstDay, current)
        canGoForward = key < current.adding(days: Self.daysAhead)
        backLabel = words.previousDay
        forwardLabel = words.nextDay
    }
}
