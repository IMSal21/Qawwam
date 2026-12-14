/// Words for the profile screen.
extension Words {
    // MARK: Level and streaks

    public func levelProgressLabel(_ level: Int) -> String {
        pick("التقدم نحو المستوى \(number(level))", "Progress to level \(number(level))")
    }

    /// "باقي 380 نقطة للمستوى 7".
    public func pointsToLevel(_ count: Int, level: Int) -> String {
        pick("باقي \(points(count)) للمستوى \(number(level))", "\(points(count)) to level \(number(level))")
    }

    public var streakTitle: String { pick("السلسلة", "Streak") }
    public var fajrStreakTitle: String { pick("سلسلة الفجر في وقته", "On-time Fajr streak") }

    public func best(_ count: Int) -> String {
        pick("الأفضل: \(days(count))", "Best: \(days(count))")
    }

    // MARK: Next bonus

    /// "مكافأة 30 يومًا بعد 18 يومًا".
    public func streakBonus(_ milestone: Int, inDays count: Int) -> String {
        switch language {
        case .arabic:
            return "مكافأة \(days(milestone)) بعد \(ArabicCountedNoun.dayAfter.counted(count, digits: number(count)))"
        case .english:
            return "\(number(milestone))-day bonus in \(days(count))"
        }
    }

    /// "+100 نقطة".
    public func bonusPoints(_ count: Int) -> String {
        switch language {
        case .arabic: "+\(number(count)) \(ArabicPlural(count) == .few ? "نقاط" : "نقطة")"
        case .english: "+\(number(count)) \(count == 1 ? "point" : "points")"
        }
    }

    // MARK: Week

    public var thisWeek: String { pick("هذا الأسبوع", "This week") }

    /// Short weekday names, Sunday is 0.
    public func shortWeekday(_ index: Int) -> String {
        pick(Self.arabicShortWeekdays[index], Self.englishShortWeekdays[index])
    }

    public var allFiveOnTime: String { pick("الخمس في وقتها", "All five on time") }
    public var notComeYet: String { pick("لم يأت بعد", "Not here yet") }
    public var notYet: String { pick("لم يحن", "Not yet") }

    // MARK: Badges

    public var badgesTitle: String { pick("الأوسمة", "Badges") }

    /// "وسام 3 أيام: حصلت عليه، فتح البئر".
    public func badgeEarned(_ days: Int, building: Building) -> String {
        pick(
            "وسام \(self.days(days)): حصلت عليه، فتح \(self.building(building))",
            "\(number(days))-day badge: earned, unlocked the \(self.building(building))")
    }

    /// "وسام 30 يومًا: بعد 18 يومًا، يفتح الفناء".
    public func badgeNext(_ days: Int, building: Building, inDays count: Int) -> String {
        switch language {
        case .arabic:
            let after = ArabicCountedNoun.dayAfter.counted(count, digits: number(count))
            return "وسام \(self.days(days)): بعد \(after)، يفتح \(self.building(building))"
        case .english:
            return "\(number(days))-day badge: in \(self.days(count)), unlocks the \(self.building(building))"
        }
    }

    /// "وسام 40 يومًا: يفتح البوابة".
    public func badgeLater(_ days: Int, building: Building) -> String {
        pick(
            "وسام \(self.days(days)): يفتح \(self.building(building))",
            "\(number(days))-day badge: unlocks the \(self.building(building))")
    }

    // MARK: Settings

    public var settings: String { pick("الإعدادات", "Settings") }
    public var cityRow: String { pick("المدينة", "City") }
    public var privacyPolicy: String { pick("سياسة الخصوصية", "Privacy Policy") }
    public var support: String { pick("الدعم والتواصل", "Support") }

    static let arabicShortWeekdays = ["أحد", "إثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"]
    static let englishShortWeekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
}
