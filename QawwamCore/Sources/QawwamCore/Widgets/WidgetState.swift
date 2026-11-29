import Foundation

/// Everything the widgets show, worked out from the log and the time. No UI.
public struct WidgetState: Equatable, Sendable {
    /// One of today's five prayers, for the medium widget's list.
    public struct Slot: Equatable, Sendable, Identifiable {
        public let prayer: Prayer
        public let name: String
        public let time: String
        public let segment: RingSegment

        public var id: Prayer { prayer }
    }

    /// True while a prayer's time is in and it isn't logged yet.
    public let isDue: Bool
    /// The prayer the widget's "صلّيت" button logs: the one due now, else one whose time passed unlogged.
    public let prayer: Prayer?
    /// "صلّيت العصر", while there is a prayer to log.
    public let prayButtonText: String?
    /// "حان وقت العصر" or "التالي: المغرب".
    public let headline: String
    /// The prayer the headline is about: "العصر".
    public let prayerName: String
    /// "حتى 5:09 م" while due, else the next prayer's start: "5:09 م".
    public let timeText: String
    /// "باقي ساعة و49 دقيقة" while due, else "بعد ساعة و49 دقيقة".
    public let countdown: String
    /// For the inline lock screen widget: "العصر · باقي 49 دقيقة" or "المغرب 5:09 م".
    public let inline: String
    /// The last adhan that has been called: "السابق: العصر 2:58 م".
    public let previousAdhan: String
    /// The next adhan, tomorrow's Fajr after Isha: "التالي: المغرب 5:09 م".
    public let nextAdhan: String
    public let ring: [RingSegment]
    public let prayedCount: Int
    /// "2 من 5".
    public let ofFiveText: String
    /// "صُلّيت 2 من 5 صلوات اليوم", for VoiceOver.
    public let ringLabel: String
    public let streakLabel: String
    /// "12 يومًا".
    public let streakText: String
    public let slots: [Slot]

    /// `days` runs from the user's first day up to the prayer day containing `now`, which is the last one.
    public init(log: PrayerLog, days: [PrayerDay], words: Words, now: Date) {
        let day = days.last!
        let key = DayKey(day)
        let score = Scoring.score(log, days: days, at: now)
        let prayed = score.days.last { $0.day == key }?.prayedCount ?? 0

        ring = FarmBuilder.ring(log, for: day, at: now)
        prayedCount = prayed
        ofFiveText = words.ofFive(prayed)
        ringLabel = words.prayedOutOfFive(prayed)
        streakLabel = words.streak
        streakText = words.days(score.currentStreak)
        slots = zip(Prayer.allCases, ring).map { prayer, segment in
            Slot(
                prayer: prayer, name: words.name(of: prayer, in: day, log: log, at: now),
                time: words.time(day.time(of: prayer)), segment: segment)
        }

        let started = Prayer.allCases.last { day.time(of: $0) <= now } ?? .fajr
        previousAdhan = words.previousAdhan(
            words.name(of: started, in: day, log: log, at: now), at: words.time(day.time(of: started)))
        if let coming = Prayer.allCases.first(where: { day.time(of: $0) > now }) {
            nextAdhan = words.nextAdhan(words.name(of: coming, on: key), at: words.time(day.time(of: coming)))
        } else {
            nextAdhan = words.nextAdhan(words.name(of: .fajr, on: key.adding(days: 1)), at: words.time(day.nextFajr))
        }

        let current = Prayer.allCases.first { prayer in
            log.status(of: prayer, in: day, at: now) == .due && now < day.window(for: prayer).end
        }
        let upcoming = Prayer.allCases.first { log.status(of: $0, in: day, at: now) == .upcoming }
        let loggable = current ?? Prayer.allCases.first { log.status(of: $0, in: day, at: now) == .due }
        prayer = loggable
        prayButtonText = loggable.map { words.prayed(words.name(of: $0, in: day, log: log, at: now)) }
        if let current {
            let end = day.window(for: current).end
            let minutes = Self.minutes(from: now, to: end)
            isDue = true
            prayerName = words.name(of: current, in: day, log: log, at: now)
            headline = words.timeFor(prayerName)
            timeText = words.until(words.time(end))
            countdown = words.left(minutes: minutes)
            inline = "\(prayerName) · \(countdown)"
        } else {
            // The next prayer today, or tomorrow's Fajr once today's are all in.
            let start = upcoming.map { day.time(of: $0) } ?? day.nextFajr
            isDue = false
            prayerName = upcoming.map { words.name(of: $0, on: key) } ?? words.name(of: .fajr, on: key.adding(days: 1))
            headline = words.next(prayerName)
            timeText = words.time(start)
            countdown = words.inTime(minutes: Self.minutes(from: now, to: start))
            inline = "\(prayerName) \(timeText)"
        }
    }

    /// When the widget's text changes: `now`, then every minute for an hour, stopping at the next Fajr, where
    /// a new prayer day starts. The last date is when the widget should reload.
    public static func timelineDates(from now: Date, in day: PrayerDay) -> [Date] {
        let end = min(now.addingTimeInterval(3600), day.nextFajr)
        var dates = [now]
        var next = (now.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60 + 60
        while next <= end.timeIntervalSinceReferenceDate {
            dates.append(Date(timeIntervalSinceReferenceDate: next))
            next += 60
        }
        if let last = dates.last, last < end { dates.append(end) }
        return dates
    }

    private static func minutes(from start: Date, to end: Date) -> Int {
        max(Int(end.timeIntervalSince(start) / 60), 0)
    }
}
