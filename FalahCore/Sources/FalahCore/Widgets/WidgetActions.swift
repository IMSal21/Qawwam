import Foundation

/// What the widget's buttons do. The widget runs these in its own process, then the app reads the same file.
public enum WidgetActions {
    /// Logs `prayer` as prayed now in today's prayer day at `point`, the same way the app's "صلّيت" button
    /// does, and saves the log. A log that can't be read throws, so history is never overwritten.
    /// Returns the prayer day it was logged in, so its follow-up notifications can be withdrawn.
    @discardableResult
    public static func markPrayed(
        _ prayer: Prayer, in store: PrayerLogStore, at point: GeoPoint, now: Date,
        calculator: PrayerTimesCalculator = PrayerTimesCalculator(settings: .ummAlQura)
    ) throws -> DayKey {
        let day = try calculator.prayerDay(containing: now, at: point, in: SharedStorage.timeZone)
        var log = try store.load()
        try log.markPrayed(prayer, in: day, at: now)
        try store.save(log)
        return DayKey(day)
    }
}
