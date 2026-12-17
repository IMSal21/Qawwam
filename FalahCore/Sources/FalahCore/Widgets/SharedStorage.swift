import Foundation

/// Where the app keeps what the widgets read: the App Group, the log file in it, and the shared settings keys.
public enum SharedStorage {
    public static let appGroup = "group.com.imsal21.falah"
    public static let logFileName = "prayer-log.json"
    /// The user's first prayer day, as `DayKey.description`, in the App Group's defaults.
    public static let firstDayKey = "firstDay"
    /// The 3D farm as a picture, saved by the app for the farm widgets, which can't draw 3D.
    public static let farmPictureFileName = "farm.png"
    /// Every time is Saudi time, wherever the phone is.
    public static let timeZone = TimeZone(identifier: "Asia/Riyadh")!
}

extension PrayerTimesCalculator {
    /// Prayer days from `first` up to the one containing `now`, which is the last. Empty if the times can't be
    /// worked out. A `first` after today is treated as today.
    public func days(from first: DayKey, upTo now: Date, at point: GeoPoint, in timeZone: TimeZone) -> [PrayerDay] {
        guard let today = try? prayerDay(containing: now, at: point, in: timeZone) else { return [] }
        var result: [PrayerDay] = []
        var key = min(first, DayKey(today))
        while key < DayKey(today) {
            let components = DateComponents(year: key.year, month: key.month, day: key.day)
            if let day = try? day(components, at: point, in: timeZone) { result.append(day) }
            key = key.adding(days: 1)
        }
        result.append(today)
        return result
    }
}
