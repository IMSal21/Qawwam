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

    /// One of the last seven days, for the streak widget's week of dots.
    public struct WeekDay: Equatable, Sendable, Identifiable {
        public let day: DayKey
        /// "ث" / "T".
        public let letter: String
        /// Five segments, Fajr first; nil for a day before the user's first day.
        public let segments: [RingSegment]?
        public let isToday: Bool

        public var id: DayKey { day }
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
    /// For the line above the lock screen clock, short enough to fit beside the system date: "المغرب بعد 1:49".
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
    /// 12, for the lock screen circle that shows only the number.
    public let streakDays: Int
    /// "المرحلة 2 من 5" / "Stage 2 of 5".
    public let palmStageText: String
    public let slots: [Slot]

    // MARK: Date (every widget shows it)

    /// "الثلاثاء" / "Tuesday".
    public let weekday: String
    /// "30".
    public let hijriDay: String
    /// "جمادى الأولى" / "Jumada al-Ula".
    public let hijriMonth: String
    /// For the lock screen circles: "جمادى 1" / "Jumada I".
    public let hijriMonthShort: String
    /// "1448 هـ" / "1448 AH".
    public let hijriYear: String
    /// "30 جمادى الأولى".
    public let hijriDate: String
    /// "الثلاثاء 30 جمادى الأولى".
    public let dateLine: String
    /// "الثلاثاء 30 جمادى الأولى 1448 هـ".
    public let fullDateLine: String
    /// "10 نوفمبر 2026م" / "10 November 2026".
    public let gregorianDate: String
    /// "10 نوفمبر" / "10 Nov".
    public let gregorianShort: String

    // MARK: Next adhan

    /// When the last adhan was and when the next one is, for the widgets' live timers.
    public let previousAdhanAt: Date
    public let nextAdhanAt: Date
    /// The last adhan's name and time: "العصر", "2:46 م".
    public let previousAdhanName: String
    public let previousAdhanTime: String
    /// How long ago the last adhan was: "قبل 34 د" / "34m ago".
    public let sinceAdhan: String
    /// How long until the next adhan: "بعد 1 س 49 د" / "in 1h 49m".
    public let untilAdhan: String
    /// The two sides of the adhan bar, as a small caption over a large figure:
    /// "مضى على العصر" over "34 د", "باقي على المغرب" over "1 س 49 د".
    public let sinceCaption: String
    public let sinceDuration: String
    public let untilCaption: String
    public let untilDuration: String
    /// Where room is short: "مضى 0:34 · باقي 1:49" / "0:34 ago · 1:49 left".
    public let sinceUntilClock: String
    /// "1:49".
    public let untilClock: String
    /// The next adhan's name and time, tomorrow's Fajr after Isha: "المغرب", "5:09 م".
    public let nextAdhanName: String
    public let nextAdhanTime: String
    /// How far the time has gone from the last adhan to the next, 0 to 1, for the lock screen gauge.
    public let adhanProgress: Double
    /// Where "now" sits on the prayer-times widget's bar, whose five cards are evenly spaced: 0.1 at Fajr,
    /// 0.3 at Dhuhr, up to 0.9 at Isha and 1 at the next Fajr.
    public let dayProgress: Double

    // MARK: Week and today's palm

    /// The last seven days, oldest first, today last.
    public let week: [WeekDay]
    /// "كل صلاة مسجّلة" / "every prayer logged".
    public let streakHint: String
    /// Today's palm grows a stage with each prayer: 0 to 5.
    public let palmStage: Int
    /// "نبتة تنمو" / "A sprout".
    public let palmStageName: String
    /// "صلِّ العصر لتكبر نخلتك" / "Pray Asr to grow your palm".
    public let palmNudge: String

    /// `days` runs from the user's first day up to the prayer day containing `now`, which is the last one.
    public init(log: PrayerLog, days: [PrayerDay], words: Words, now: Date) {
        self.init(log: log, days: days, words: words, now: now, score: Scoring.score(log, days: days, at: now))
    }

    /// The same, with the score already worked out, so a timeline can reuse one score for every minute of a
    /// `phase` instead of scoring the whole history 60 times on each reload.
    public init(log: PrayerLog, days: [PrayerDay], words: Words, now: Date, score: Score) {
        let day = days.last!
        let key = DayKey(day)
        let prayed = score.days.last { $0.day == key }?.prayedCount ?? 0

        ring = FarmBuilder.ring(log, for: day, at: now)
        prayedCount = prayed
        ofFiveText = words.ofFive(prayed)
        ringLabel = words.prayedOutOfFive(prayed)
        streakLabel = words.streak
        streakText = words.days(score.currentStreak)
        streakDays = score.currentStreak
        slots = zip(Prayer.allCases, ring).map { prayer, segment in
            Slot(
                prayer: prayer, name: words.name(of: prayer, in: day, log: log, at: now),
                time: words.time(day.time(of: prayer)), segment: segment)
        }

        // Dates follow the calendar day, which turns at midnight; the prayers follow the prayer day.
        let calendarDay = DayKey(calendarDayOf: now)
        let hijri = HijriDate(calendarDay)
        weekday = words.weekday(calendarDay)
        hijriDay = words.number(hijri.day)
        hijriMonth = words.hijriMonthName(hijri)
        hijriMonthShort = words.hijriMonthShort(hijri)
        hijriYear = words.hijriYear(hijri)
        hijriDate = words.hijriDayMonth(hijri)
        dateLine = "\(weekday) \(hijriDate)"
        fullDateLine = "\(weekday) \(words.hijri(hijri))"
        gregorianDate = words.gregorian(calendarDay)
        gregorianShort = words.gregorianShort(calendarDay)

        let started = Prayer.allCases.last { day.time(of: $0) <= now } ?? .fajr
        let startedAt = day.time(of: started)
        previousAdhanAt = startedAt
        previousAdhanName = words.name(of: started, in: day, log: log, at: now)
        previousAdhanTime = words.time(startedAt)
        previousAdhan = words.previousAdhan(previousAdhanName, at: previousAdhanTime)
        sinceAdhan = words.ago(minutes: Self.minutes(from: startedAt, to: now))
        let coming = Prayer.allCases.first(where: { day.time(of: $0) > now })
        let comingAt = coming.map { day.time(of: $0) } ?? day.nextFajr
        nextAdhanName = coming.map { words.name(of: $0, on: key) } ?? words.name(of: .fajr, on: key.adding(days: 1))
        nextAdhanTime = words.time(comingAt)
        nextAdhanAt = comingAt
        nextAdhan = words.nextAdhan(nextAdhanName, at: nextAdhanTime)
        let sinceMinutes = Self.minutes(from: startedAt, to: now)
        let untilMinutes = Self.minutes(from: now, to: comingAt)
        untilAdhan = words.after(minutes: untilMinutes)
        sinceCaption = words.sinceCaption(previousAdhanName)
        sinceDuration = words.short(minutes: sinceMinutes)
        untilCaption = words.untilCaption(nextAdhanName)
        untilDuration = words.short(minutes: untilMinutes)
        untilClock = words.clock(minutes: untilMinutes)
        sinceUntilClock = words.sinceUntil(since: words.clock(minutes: sinceMinutes), until: untilClock)
        let gone = Self.fraction(from: startedAt, to: comingAt, at: now)
        adhanProgress = gone
        let startedIndex = Double(Prayer.allCases.firstIndex(of: started)!)
        dayProgress = now < day.time(of: .fajr) ? 0 : min((startedIndex + gone + 0.5) / 5, 1)

        let firstDay = DayKey(days.first!)
        let byKey = Dictionary(days.map { (DayKey($0), $0) }, uniquingKeysWith: { _, last in last })
        week = (-6...0).map { offset in
            let weekKey = key.adding(days: offset)
            let segments = weekKey < firstDay ? nil : byKey[weekKey].map { FarmBuilder.ring(log, for: $0, at: now) }
            return WeekDay(
                day: weekKey, letter: words.weekdayLetter(weekKey), segments: segments, isToday: offset == 0)
        }
        streakHint = words.noPrayerMissed
        palmStage = prayed
        palmStageName = words.palmStage(prayed)
        palmStageText = words.stageOfFive(prayed)

        let current = Prayer.allCases.first { prayer in
            log.status(of: prayer, in: day, at: now) == .due && now < day.window(for: prayer).end
        }
        let upcoming = Prayer.allCases.first { log.status(of: $0, in: day, at: now) == .upcoming }
        let loggable = current ?? Prayer.allCases.first { log.status(of: $0, in: day, at: now) == .due }
        prayer = loggable
        prayButtonText = loggable.map { words.prayed(words.name(of: $0, in: day, log: log, at: now)) }
        if prayed == 5 {
            palmNudge = words.palmComplete
        } else if let loggable {
            palmNudge = words.prayToGrow(words.name(of: loggable, in: day, log: log, at: now))
        } else if let upcoming {
            palmNudge = words.growsAt(words.name(of: upcoming, on: key))
        } else {
            palmNudge = words.palmStopped
        }
        if let current {
            let end = day.window(for: current).end
            let minutes = Self.minutes(from: now, to: end)
            isDue = true
            prayerName = words.name(of: current, in: day, log: log, at: now)
            headline = words.timeFor(prayerName)
            timeText = words.until(words.time(end))
            countdown = words.left(minutes: minutes)
        } else {
            // The next prayer today, or tomorrow's Fajr once today's are all in.
            let start = upcoming.map { day.time(of: $0) } ?? day.nextFajr
            isDue = false
            prayerName = upcoming.map { words.name(of: $0, on: key) } ?? words.name(of: .fajr, on: key.adding(days: 1))
            headline = words.next(prayerName)
            timeText = words.time(start)
            countdown = words.inTime(minutes: Self.minutes(from: now, to: start))
        }
        inline = "\(nextAdhanName) \(words.after(clock: untilClock))"
    }

    /// When the widget's text changes: `now`, then every minute for an hour, stopping at the next Fajr, where
    /// a new prayer day starts. The last date is when the widget should reload.
    /// How many of `day`'s moments that can change a prayer's status, the score or the farm (each adhan, the end
    /// of each prayer's time, sunrise, midnight and the next Fajr) have passed by `now`. Between two of them
    /// only the clock texts change, so a timeline works out the score and the farm once per phase.
    public static func phase(of now: Date, in day: PrayerDay) -> Int {
        let moments = Prayer.allCases.flatMap { [day.time(of: $0), day.window(for: $0).end] }
        return (moments + [day.sunrise, day.midnight, day.nextFajr]).filter { $0 <= now }.count
    }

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

    private static func fraction(from start: Date, to end: Date, at now: Date) -> Double {
        let span = end.timeIntervalSince(start)
        guard span > 0 else { return 0 }
        return min(max(now.timeIntervalSince(start) / span, 0), 1)
    }

    private static func minutes(from start: Date, to end: Date) -> Int {
        max(Int(end.timeIntervalSince(start) / 60), 0)
    }
}
