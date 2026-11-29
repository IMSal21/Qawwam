import Foundation

/// Everything the profile screen shows, worked out from the log and the time. No UI.
public struct ProfileState: Equatable, Sendable {
    public struct LevelCard: Equatable, Sendable {
        public let levelText: String
        public let pointsText: String
        /// How far through the current level, 0 up to (not including) 1.
        public let progress: Double
        public let progressLabel: String
        public let toNextText: String
    }

    public struct NextBonus: Equatable, Sendable {
        public let text: String
        public let points: String
    }

    public struct WeekDay: Equatable, Sendable, Identifiable {
        public let day: DayKey
        public let name: String
        public let isToday: Bool
        /// One per prayer, Fajr first.
        public let bars: [RingSegment]
        public let spokenText: String

        public var id: DayKey { day }
    }

    public struct LegendItem: Equatable, Sendable {
        public let segment: RingSegment
        public let text: String
    }

    public struct Badge: Equatable, Sendable, Identifiable {
        public let days: Int
        public let daysText: String
        public let buildingName: String
        public let isEarned: Bool
        public let spokenText: String

        public var id: Int { days }
    }

    public let title: String
    public let level: LevelCard
    public let streakTitle: String
    public let streakText: String
    public let bestStreakText: String
    public let fajrStreakTitle: String
    public let fajrStreakText: String
    public let bestFajrStreakText: String
    /// Hidden once every streak bonus is behind.
    public let nextBonus: NextBonus?
    public let weekTitle: String
    public let weekRange: String
    public let week: [WeekDay]
    public let legend: [LegendItem]
    public let badgesTitle: String
    public let badges: [Badge]
    public let settingsTitle: String
    public let cityTitle: String
    public let cityText: String

    /// `days` runs from the user's first day up to the prayer day containing `now`, which is the last one.
    public init(log: PrayerLog, days: [PrayerDay], words: Words, city: City, now: Date) {
        let score = Scoring.score(log, days: days, at: now)
        let farm = FarmBuilder.farm(log, days: days, at: now)

        title = words.profile
        level = Self.levelCard(points: score.totalPoints, words: words)
        streakTitle = words.streakTitle
        streakText = words.days(score.currentStreak)
        bestStreakText = words.best(score.bestStreak)
        fajrStreakTitle = words.fajrStreakTitle
        fajrStreakText = words.days(score.currentFajrStreak)
        bestFajrStreakText = words.best(score.bestFajrStreak)
        nextBonus = Self.nextBonus(streak: score.currentStreak, words: words)

        let plots = farm.week(containing: DayKey(days.last!))
        weekTitle = words.thisWeek
        weekRange = "\(words.hijriDayMonth(plots.first!.hijri)) – \(words.hijriDayMonth(plots.last!.hijri))"
        week = plots.map { plot in
            Self.weekDay(plot, day: days.first { DayKey($0) == plot.day }, log: log, words: words, now: now)
        }
        legend = [
            LegendItem(segment: .onTime, text: words.status(.prayed(.onTime))),
            LegendItem(segment: .late, text: words.status(.prayed(.late))),
            LegendItem(segment: .missed, text: words.status(.missed)),
            LegendItem(segment: .upcoming, text: words.notYet),
        ]

        badgesTitle = words.badgesTitle
        badges = Self.badges(earned: score.badges, streak: score.currentStreak, words: words)
        settingsTitle = words.settings
        cityTitle = words.cityRow
        cityText = words.cityName(city)
    }

    /// Level *L* starts at 50 × *L* × (*L* − 1) points.
    static func levelCard(points: Int, words: Words) -> LevelCard {
        let level = Scoring.level(forPoints: points)
        let start = 50 * level * (level - 1)
        let next = 50 * (level + 1) * level
        return LevelCard(
            levelText: words.level(level),
            pointsText: words.points(points),
            progress: Double(points - start) / Double(next - start),
            progressLabel: words.levelProgressLabel(level + 1),
            toNextText: words.pointsToLevel(next - points, level: level + 1)
        )
    }

    static func nextBonus(streak: Int, words: Words, rules: ScoringRules = .standard) -> NextBonus? {
        guard let milestone = rules.streakBonuses.keys.sorted().first(where: { $0 > streak }) else { return nil }
        return NextBonus(
            text: words.streakBonus(milestone, inDays: milestone - streak),
            points: words.bonusPoints(rules.streakBonuses[milestone]!))
    }

    static func badges(earned: [Int], streak: Int, words: Words) -> [Badge] {
        let next = Building.allCases.first { !earned.contains($0.badge) }
        return Building.allCases.map { building in
            let days = building.badge
            let isEarned = earned.contains(days)
            let spoken: String
            if isEarned {
                spoken = words.badgeEarned(days, building: building)
            } else if building == next {
                spoken = words.badgeNext(days, building: building, inDays: max(days - streak, 1))
            } else {
                spoken = words.badgeLater(days, building: building)
            }
            return Badge(
                days: days, daysText: words.number(days), buildingName: words.building(building), isEarned: isEarned,
                spokenText: spoken)
        }
    }

    private static func weekDay(_ plot: Plot, day: PrayerDay?, log: PrayerLog, words: Words, now: Date) -> WeekDay {
        let spokenName = plot.isToday ? words.today : words.weekday(plot.day)
        let bars = day.map { FarmBuilder.ring(log, for: $0, at: now) } ?? Array(repeating: .upcoming, count: 5)

        let detail: String
        if plot.state == .future {
            detail = words.notComeYet
        } else if plot.state == .unused {
            detail = words.beforeYouStarted
        } else if bars.allSatisfy({ $0 == .onTime }) {
            detail = words.allFiveOnTime
        } else if let day {
            detail = Prayer.allCases.compactMap { prayer in
                let status = log.status(of: prayer, in: day, at: now)
                guard status != .upcoming else { return nil }
                return "\(words.name(of: prayer, in: day, log: log, at: now)) \(words.status(status))"
            }.joined(separator: pickComma(words))
        } else {
            detail = words.notComeYet
        }

        return WeekDay(
            day: plot.day,
            name: plot.isToday ? words.today : words.shortWeekday(plot.day.weekdayIndex),
            isToday: plot.isToday,
            bars: bars,
            spokenText: "\(spokenName): \(detail)"
        )
    }

    private static func pickComma(_ words: Words) -> String {
        words.language == .arabic ? "، " : ", "
    }
}
