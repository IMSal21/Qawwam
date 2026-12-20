import Foundation

/// The user's Fajr alarm setting, kept in the App Group's defaults.
public struct FajrAlarmSettings: Equatable, Sendable {
    /// How many minutes before the adhan the alarm can ring, earliest first. 0 is at the adhan, and a negative
    /// number is after it, for mosques whose iqamah is late (Meshari, 2026-12-18).
    public static let choices = [60, 45, 30, 20, 15, 10, 0, -5, -10]
    public static let defaultMinutesBefore = 15
    /// How long Snooze waits before the alarm rings again, in minutes (Meshari, 2026-12-19).
    public static let snoozeChoices = [5, 10, 15, 20]
    public static let defaultSnoozeMinutes = 10

    static let onKey = "fajrAlarmOn"
    static let minutesKey = "fajrAlarmMinutesBefore"
    static let snoozeKey = "fajrAlarmSnoozeMinutes"

    public var isOn: Bool
    /// One of `choices`; negative is after the adhan.
    public private(set) var minutesBefore: Int
    /// One of `snoozeChoices`.
    public private(set) var snoozeMinutes: Int

    public init(
        isOn: Bool = false, minutesBefore: Int = Self.defaultMinutesBefore,
        snoozeMinutes: Int = Self.defaultSnoozeMinutes
    ) {
        self.isOn = isOn
        self.minutesBefore = Self.choices.contains(minutesBefore) ? minutesBefore : Self.defaultMinutesBefore
        self.snoozeMinutes =
            Self.snoozeChoices.contains(snoozeMinutes) ? snoozeMinutes : Self.defaultSnoozeMinutes
    }

    /// Loads the saved setting. A saved number that isn't one of the choices reads as the default.
    public init(defaults: UserDefaults) {
        let saved = defaults.object(forKey: Self.minutesKey) as? Int
        let snooze = defaults.object(forKey: Self.snoozeKey) as? Int
        self.init(
            isOn: defaults.bool(forKey: Self.onKey), minutesBefore: saved ?? Self.defaultMinutesBefore,
            snoozeMinutes: snooze ?? Self.defaultSnoozeMinutes)
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(isOn, forKey: Self.onKey)
        defaults.set(minutesBefore, forKey: Self.minutesKey)
        defaults.set(snoozeMinutes, forKey: Self.snoozeKey)
    }

    /// Sets the minutes before the adhan. A number that isn't one of the choices is ignored.
    public mutating func setMinutesBefore(_ minutes: Int) {
        guard Self.choices.contains(minutes) else { return }
        minutesBefore = minutes
    }

    /// Sets the snooze length. A number that isn't one of the snooze choices is ignored.
    public mutating func setSnoozeMinutes(_ minutes: Int) {
        guard Self.snoozeChoices.contains(minutes) else { return }
        snoozeMinutes = minutes
    }
}

/// One day's Fajr alarm.
public struct FajrAlarm: Equatable, Hashable, Sendable {
    public let day: DayKey
    public let fajr: Date
    public let fireDate: Date
    public let minutesBefore: Int
    public let snoozeMinutes: Int

    public init(
        day: DayKey, fajr: Date, fireDate: Date, minutesBefore: Int,
        snoozeMinutes: Int = FajrAlarmSettings.defaultSnoozeMinutes
    ) {
        self.day = day
        self.fajr = fajr
        self.fireDate = fireDate
        self.minutesBefore = minutesBefore
        self.snoozeMinutes = snoozeMinutes
    }

    /// Stable for a fire time and snooze length and different for any other, so a changed alarm is a new one.
    public var id: UUID { FajrAlarmPlan.id(for: fireDate, snoozeMinutes: snoozeMinutes) }
}

/// "Did you pray Fajr?" with a «صلّيت» action, a while after the adhan on alarm days.
public struct FajrCheckIn: Equatable, Hashable, Sendable {
    public let day: DayKey
    public let date: Date

    /// The notification's identifier: "fajr-check-2026-12-18".
    public var identifier: String { FajrAlarmPlan.checkInPrefix + day.description }
}

/// What to schedule for the next days, worked out from Umm al-Qura times.
public struct FajrAlarmPlan: Equatable, Sendable {
    /// How many prayer days ahead alarms are set.
    public static let daysAhead = 14
    /// The follow-up comes this long after the adhan.
    public static let checkInAfter: TimeInterval = 20 * 60
    /// …but only if it is at least this long before sunrise.
    public static let checkInBeforeSunrise: TimeInterval = 10 * 60
    /// Identifiers of the fallback notifications start with these.
    public static let alarmPrefix = "fajr-alarm-"
    public static let checkInPrefix = "fajr-check-"

    public let alarms: [FajrAlarm]
    public let checkIns: [FajrCheckIn]

    public static let empty = FajrAlarmPlan(alarms: [], checkIns: [])

    init(alarms: [FajrAlarm], checkIns: [FajrCheckIn]) {
        self.alarms = alarms
        self.checkIns = checkIns
    }

    /// The alarms after `now` for the next `daysAhead` prayer days at `point`, and their follow-ups.
    /// Nothing when the alarm is off. A day whose Fajr is already logged gets no follow-up.
    public init(
        settings: FajrAlarmSettings, log: PrayerLog, at point: GeoPoint, now: Date,
        calculator: PrayerTimesCalculator, timeZone: TimeZone = SharedStorage.timeZone
    ) {
        guard settings.isOn else {
            self = .empty
            return
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var alarms: [FajrAlarm] = []
        var checkIns: [FajrCheckIn] = []
        let offset = TimeInterval(settings.minutesBefore * 60)
        // Today's Fajr may still be ahead, so start from today's date, not today's prayer day.
        for step in 0..<Self.daysAhead + 1 {
            guard let date = calendar.date(byAdding: .day, value: step, to: now),
                let day = try? calculator.day(
                    calendar.dateComponents([.year, .month, .day], from: date), at: point, in: timeZone)
            else { continue }
            let fajr = day.time(of: .fajr)
            let fire = fajr.addingTimeInterval(-offset)
            let key = DayKey(day)
            if fire > now, alarms.count < Self.daysAhead {
                alarms.append(
                    FajrAlarm(
                        day: key, fajr: fajr, fireDate: fire, minutesBefore: settings.minutesBefore,
                        snoozeMinutes: settings.snoozeMinutes))
            }
            // The follow-up stays even after the alarm has rung, until its own time passes.
            let checkIn = fajr.addingTimeInterval(Self.checkInAfter)
            if checkIn > now, checkIns.count < Self.daysAhead,
                checkIn <= day.sunrise.addingTimeInterval(-Self.checkInBeforeSunrise),
                log.entry(for: .fajr, in: day) == nil
            {
                checkIns.append(FajrCheckIn(day: key, date: checkIn))
            }
        }
        self.init(alarms: alarms, checkIns: checkIns)
    }

    /// Which scheduled alarms to cancel and which planned ones to add, given the ids already scheduled.
    public func changes(scheduled: Set<UUID>) -> (cancel: Set<UUID>, add: [FajrAlarm]) {
        let wanted = Set(alarms.map(\.id))
        return (scheduled.subtracting(wanted), alarms.filter { !scheduled.contains($0.id) })
    }

    /// The ids Falah gives its alarms: a fixed first half, so they are easy to tell apart, then the snooze
    /// length in the first byte and the fire minute in the other seven.
    public static func id(for fireDate: Date, snoozeMinutes: Int = FajrAlarmSettings.defaultSnoozeMinutes) -> UUID {
        let minute = UInt64(max(0, (fireDate.timeIntervalSince1970 / 60).rounded(.down)))
        var b = (0..<8).map { UInt8(truncatingIfNeeded: minute >> (8 * (7 - $0))) }
        b[0] = UInt8(clamping: snoozeMinutes)
        return UUID(
            uuid: (0xFA, 0x17, 0xA1, 0xA2, 0x0F, 0x41, 0x40, 0x80, b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7]))
    }

    /// Whether `id` is one of Falah's Fajr alarm ids.
    public static func isFajrAlarm(_ id: UUID) -> Bool {
        id.uuidString.hasPrefix("FA17A1A2-0F41-4080-")
    }
}
