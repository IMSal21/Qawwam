/// Words for the main screen, where the farm and the prayers sit together.
extension Words {
    // MARK: Action card

    /// What logging the due prayer earns: "تكبر نخلتك للمرحلة 3 · +10".
    public func growsTo(stage: Int, points: Int) -> String {
        pick(
            "تكبر نخلتك للمرحلة \(number(stage)) · +\(number(points))",
            "Your palm grows to stage \(number(stage)) · +\(number(points))")
    }

    /// The message after logging a prayer: "نمت نخلتك! المرحلة 3 من 5".
    public func palmGrew(stage: Int) -> String {
        pick("نمت نخلتك! المرحلة \(number(stage)) من 5", "Your palm grew! Stage \(number(stage)) of 5")
    }

    /// Between prayers: "صلاتان وتكتمل نخلة اليوم".
    public func prayersLeft(_ count: Int) -> String {
        switch language {
        case .arabic:
            "\(ArabicCountedNoun.prayer.counted(count, digits: number(count))) وتكتمل نخلة اليوم"
        case .english:
            "\(number(count)) more \(count == 1 ? "prayer" : "prayers") and today's palm is complete"
        }
    }

    public var fruitingToday: String { pick("نخلة مثمرة اليوم", "A fruiting palm today") }
    public var palmCompleteToday: String { pick("اكتملت نخلة اليوم", "Today's palm is complete") }

    /// A prayer whose time ended before it was logged: "لم تُسجَّل العصر · تُحسب متأخرة".
    public func notLogged(_ prayerName: String) -> String {
        pick("لم تُسجَّل \(prayerName) · تُحسب متأخرة", "\(prayerName) not logged · counts as late")
    }

    public var ofFive: String { pick("من 5", "of 5") }

    // MARK: Farm

    public var todaysPalm: String { pick("نخلة اليوم", "Today's palm") }
    public var swipeHint: String { pick("اسحب للتدوير · اضغط على يوم", "Swipe to turn · tap a day") }

    // MARK: This week

    /// The streak: "12 يومًا متتالية" / "12 days in a row". One or two days are just counted.
    public func inARow(_ count: Int) -> String {
        switch language {
        case .arabic: count < 3 ? days(count) : "\(days(count)) متتالية"
        case .english: count < 2 ? days(count) : "\(days(count)) in a row"
        }
    }

    /// The next building: "الفناء بعد 18 يومًا" / "Courtyard in 18 days".
    public func goal(_ building: Building, inDays count: Int) -> String {
        switch language {
        case .arabic:
            "\(self.building(building)) بعد \(ArabicCountedNoun.dayAfter.counted(count, digits: number(count)))"
        case .english: "\(self.building(building)) in \(days(count))"
        }
    }

    /// After midnight, for prayers of the prayer day that closes at Fajr: "من صلوات الخميس · حتى الفجر 5:20 ص".
    public func leftFrom(_ weekday: String, untilFajr time: String) -> String {
        pick("من صلوات \(weekday) · حتى الفجر \(time)", "From \(weekday)'s prayers · until Fajr at \(time)")
    }

    /// Over the time since the last adhan: "مضى على العشاء" / "Since Isha".
    public func sinceAdhanOf(_ prayerName: String) -> String {
        pick("مضى على \(prayerName)", "Since \(prayerName)")
    }

    /// Over the time left to the next adhan: "باقي على الفجر" / "Until Fajr".
    public func untilAdhanOf(_ prayerName: String) -> String {
        pick("باقي على \(prayerName)", "Until \(prayerName)")
    }

    public var yesterday: String { pick("أمس", "Yesterday") }
    public var tomorrow: String { pick("غدًا", "Tomorrow") }
    /// The arrows on the prayer-times card, for VoiceOver.
    public var previousDay: String { pick("اليوم السابق", "Previous day") }
    public var nextDay: String { pick("اليوم التالي", "Next day") }
}
