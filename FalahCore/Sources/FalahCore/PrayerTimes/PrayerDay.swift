import Foundation

/// The prayer times for one prayer day, which runs from Fajr to the next day's Fajr.
public struct PrayerDay: Equatable, Sendable {
    /// The Gregorian day this prayer day starts on.
    public let date: DateComponents
    public let sunrise: Date
    public let nextFajr: Date
    /// When the sun yellows and Asr's chosen time ends (Ibn Baz: "إلى أن تصفر الشمس").
    public let asrEnd: Date
    private let times: [Prayer: Date]

    init(date: DateComponents, times: [Prayer: Date], asrEnd: Date, sunrise: Date, nextFajr: Date) {
        precondition(Set(times.keys) == Set(Prayer.allCases), "A prayer day needs all five times")
        self.date = date
        self.times = times
        self.asrEnd = asrEnd
        self.sunrise = sunrise
        self.nextFajr = nextFajr
    }

    /// The middle of the night, halfway from Maghrib to the next Fajr, rounded down to the minute.
    /// Isha's time ends here ("فلا يجوز التأخير إلى بعد نصف الليل").
    public var midnight: Date {
        let start = time(of: .maghrib).timeIntervalSince1970
        let middle = start + (nextFajr.timeIntervalSince1970 - start) / 2
        return Date(timeIntervalSince1970: (middle / 60).rounded(.down) * 60)
    }

    public func time(of prayer: Prayer) -> Date {
        times[prayer]!
    }

    /// When `prayer` counts as on time: from its start until its time ends (Ibn Baz): Fajr until sunrise,
    /// Dhuhr until Asr, Asr until the sun yellows, Maghrib until Isha, Isha until the middle of the night.
    /// The end is exclusive. After it the prayer is late until the prayer day closes at the next Fajr.
    public func window(for prayer: Prayer) -> DateInterval {
        let end: Date =
            switch prayer {
            case .fajr: sunrise
            case .dhuhr: time(of: .asr)
            case .asr: asrEnd
            case .maghrib: time(of: .isha)
            case .isha: midnight
            }
        return DateInterval(start: time(of: prayer), end: end)
    }

    public func timing(of prayer: Prayer, loggedAt: Date) -> PrayerTiming {
        let window = window(for: prayer)
        return window.start <= loggedAt && loggedAt < window.end ? .onTime : .late
    }
}
