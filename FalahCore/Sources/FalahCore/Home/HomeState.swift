import Foundation

/// What the main screen adds on top of `TodayState` and `FarmScreenState`: the sky, the prayer arc, the action
/// card, this week's palms and the next building. Worked out from the log and the time. No UI.
public struct HomeState: Equatable, Sendable {
    /// The sky behind the farm, set by the prayer times rather than the clock.
    public enum Sky: Equatable, Sendable {
        /// Fajr until sunrise.
        case dawn
        /// Sunrise until Asr.
        case day
        /// Asr until Maghrib.
        case afternoon
        /// Maghrib until Isha.
        case sunset
        /// Isha until the next Fajr.
        case night
    }

    /// One prayer on the arc across the sky.
    public struct Stop: Equatable, Sendable, Identifiable {
        public let prayer: Prayer
        public let name: String
        public let segment: RingSegment

        public var id: Prayer { prayer }
    }

    /// The card under the farm.
    public struct ActionCard: Equatable, Sendable {
        public enum Tone: Equatable, Sendable { case grow, gold }

        public let title: String
        public let subtitle: String
        /// What praying earns, or how the day's palm is doing.
        public let stake: String
        public let tone: Tone
        /// The prayer the button logs, while one is due.
        public let prayer: Prayer?
        /// What logging it earns, for the message after the button.
        public let points: Int?
    }

    /// How long since the last adhan and how long until the next, at the top of the action card. Read again
    /// every minute, with the rest of the screen.
    public struct AdhanClock: Equatable, Sendable {
        /// "مضى على العشاء" over "8 س 8 د".
        public let sinceCaption: String
        public let since: String
        /// "باقي على الفجر" over "2 س 12 د"; tomorrow's Fajr after Isha.
        public let untilCaption: String
        public let until: String
        /// How far from the last adhan to the next, 0 to 1.
        public let progress: Double
        /// Both sides in one sentence for VoiceOver.
        public let spoken: String
    }

    /// One of the last seven days.
    public struct WeekDay: Equatable, Sendable, Identifiable {
        public let day: DayKey
        public let label: String
        public let state: PlotState
        public let isToday: Bool
        public let spoken: String
        /// The plot itself, for drawing its palm.
        public let plot: Plot

        public var id: DayKey { day }
    }

    public let sky: Sky
    public let stops: [Stop]
    /// Where the sun is on the arc: 0 at Fajr, 1 at Dhuhr … 4 at Isha, moving evenly between them by time.
    public let sunPosition: Double
    public let action: ActionCard
    public let adhanClock: AdhanClock
    /// Today's palm stage: prayers logged today, 0 to 5.
    public let todayStage: Int
    public let week: [WeekDay]
    public let streakText: String
    /// The next building and the days left for it. Nil once every building is unlocked.
    public let goalText: String?
    /// How far the streak has come from the last building's badge to the next one, 0 to 1.
    public let goalProgress: Double

    /// `days` runs from the user's first day up to the prayer day containing `now`, which is the last one.
    public init(log: PrayerLog, days: [PrayerDay], words: Words, now: Date) {
        let day = days.last!
        let key = DayKey(day)
        let score = Scoring.score(log, days: days, at: now)
        let todayScore = score.days.last { $0.day == key }
        let ring = FarmBuilder.ring(log, for: day, at: now)

        sky = Self.sky(day, at: now)
        sunPosition = Self.sunPosition(day, at: now)
        stops = zip(Prayer.allCases, ring).map { prayer, segment in
            Stop(prayer: prayer, name: words.name(of: prayer, in: day, log: log, at: now), segment: segment)
        }
        todayStage = todayScore?.prayedCount ?? 0
        adhanClock = Self.adhanClock(day, log: log, words: words, now: now)
        action = Self.action(
            log: log, days: days, day: day, score: todayScore, words: words, now: now, stage: todayStage)

        let farm = FarmBuilder.farm(log, days: days, at: now)
        // The week ends on the calendar day, so after midnight "today" is the new day while the prayer day
        // before it keeps its palm until Fajr.
        let calendarDay = DayKey(calendarDayOf: now)
        week = (-6...0).map { offset in
            let date = calendarDay.adding(days: offset)
            let plot = farm.plot(for: date, position: PlotPosition(row: 0, column: offset + 6))
            return WeekDay(
                day: date,
                label: offset == 0 ? words.today : words.shortWeekday(date.weekdayIndex),
                state: offset == 0 && plot.state == .future ? .growing : plot.state,
                isToday: offset == 0,
                spoken: "\(words.weekday(date)): \(Self.statusText(plot, words: words))",
                plot: plot)
        }

        streakText = words.inARow(score.currentStreak)
        if let next = Building.allCases.first(where: { !farm.buildings.contains($0) }) {
            let previous = farm.buildings.last?.badge ?? 0
            goalText = words.goal(next, inDays: max(next.badge - score.currentStreak, 1))
            let done = Double(score.currentStreak - previous) / Double(next.badge - previous)
            goalProgress = min(max(done, 0), 1)
        } else {
            goalText = nil
            goalProgress = 1
        }
    }

    static func sky(_ day: PrayerDay, at now: Date) -> Sky {
        if now < day.sunrise { return .dawn }
        if now < day.time(of: .asr) { return .day }
        if now < day.time(of: .maghrib) { return .afternoon }
        if now < day.time(of: .isha) { return .sunset }
        return .night
    }

    static func sunPosition(_ day: PrayerDay, at now: Date) -> Double {
        let times = Prayer.allCases.map(day.time(of:))
        guard now > times[0] else { return 0 }
        for index in 0..<4 where now < times[index + 1] {
            let span = times[index + 1].timeIntervalSince(times[index])
            return Double(index) + now.timeIntervalSince(times[index]) / span
        }
        return 4
    }

    static func adhanClock(_ day: PrayerDay, log: PrayerLog, words: Words, now: Date) -> AdhanClock {
        let key = DayKey(day)
        let last = Prayer.allCases.last { day.time(of: $0) <= now } ?? .fajr
        let lastAt = day.time(of: last)
        let next = Prayer.allCases.first { day.time(of: $0) > now }
        let nextAt = next.map(day.time(of:)) ?? day.nextFajr
        let nextName = next.map { words.name(of: $0, on: key) } ?? words.name(of: .fajr, on: key.adding(days: 1))
        let sinceCaption = words.sinceAdhanOf(words.name(of: last, in: day, log: log, at: now))
        let untilCaption = words.untilAdhanOf(nextName)
        // Whole minutes, the way a clock reads: 3:08 is 8 minutes past 3:00 and 12 minutes before 3:20.
        let sinceMinutes = Int(now.timeIntervalSince(lastAt) / 60)
        let untilMinutes = Int((nextAt.timeIntervalSince(now) / 60).rounded(.up))
        let since = words.short(minutes: sinceMinutes)
        let until = words.short(minutes: untilMinutes)
        let span = nextAt.timeIntervalSince(lastAt)
        return AdhanClock(
            sinceCaption: sinceCaption,
            since: since,
            untilCaption: untilCaption,
            until: until,
            progress: span > 0 ? min(max(now.timeIntervalSince(lastAt) / span, 0), 1) : 0,
            spoken: words.pick(
                "\(sinceCaption) \(since)، \(untilCaption) \(until)",
                "\(sinceCaption) \(since), \(untilCaption) \(until)"))
    }

    private static func action(
        log: PrayerLog, days: [PrayerDay], day: PrayerDay, score: DayScore?, words: Words, now: Date, stage: Int
    ) -> ActionCard {
        let today = TodayState(log: log, days: days, words: words, city: "", now: now)
        let due = Prayer.allCases.filter { log.status(of: $0, in: day, at: now) == .due }
        let current = due.first { now < day.window(for: $0).end }
        let rules = ScoringRules.standard

        if let prayer = current ?? due.first {
            let jumuah =
                prayer == .dhuhr && DayKey(day).weekdayIndex == 5 && !Scoring.jumuahMissed(log, in: day, at: now)
            let points =
                (current != nil ? rules.onTimePoints : rules.latePoints) * (jumuah ? rules.jumuahMultiplier : 1)
            let name = words.name(of: prayer, in: day, log: log, at: now)
            let key = DayKey(day)
            let pastMidnight = DayKey(calendarDayOf: now) != key
            let lateSubtitle =
                pastMidnight
                ? words.leftFrom(words.weekday(key), untilFajr: words.time(day.nextFajr)) : today.heroTitle
            return ActionCard(
                title: current != nil ? today.heroTitle : words.notLogged(name),
                subtitle: current != nil ? today.heroSubtitle : lateSubtitle,
                stake: words.growsTo(stage: stage + 1, points: points),
                tone: .grow,
                prayer: prayer,
                points: points)
        }
        if stage == Prayer.allCases.count {
            let fruiting = (score?.onTimeCount ?? 0) == Prayer.allCases.count
            return ActionCard(
                title: words.allPrayedToday,
                subtitle: words.pointsToday(score?.points ?? 0),
                stake: fruiting ? words.fruitingToday : words.palmCompleteToday,
                tone: .gold,
                prayer: nil,
                points: nil)
        }
        return ActionCard(
            title: today.heroTitle,
            subtitle: today.heroSubtitle,
            stake: words.prayersLeft(Prayer.allCases.count - stage),
            tone: .grow,
            prayer: nil,
            points: nil)
    }

    private static func statusText(_ plot: Plot, words: Words) -> String {
        switch plot.state {
        case .unused: words.beforeYouStarted
        case .future: words.dayToCome
        case .growing: words.growing(stage: plot.stage)
        case .grown: words.fullPalm
        case .fruiting: words.fruitingPalm
        case .wilted: words.wilted(missed: Prayer.allCases.count - plot.stage)
        }
    }
}
