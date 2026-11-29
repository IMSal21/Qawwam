/// Words for the home-screen and lock screen widgets.
extension Words {
    /// "باقي ساعة و49 دقيقة" / "1 hr 49 min left".
    public func left(minutes: Int) -> String {
        pick("باقي \(duration(minutes: minutes))", "\(duration(minutes: minutes)) left")
    }

    /// "بعد ساعة و49 دقيقة" / "in 1 hr 49 min".
    public func inTime(minutes: Int) -> String {
        pick("بعد \(duration(minutes: minutes))", "in \(duration(minutes: minutes))")
    }

    /// "حتى 5:09 م" / "until 5:09 PM".
    public func until(_ time: String) -> String {
        pick("حتى \(time)", "until \(time)")
    }

    /// The ring's short count: "2 من 5" / "2 of 5".
    public func ofFive(_ count: Int) -> String {
        pick("\(number(count)) من 5", "\(number(count)) of 5")
    }

    public var streak: String { pick("السلسلة", "Streak") }
    public var openToStart: String { pick("افتح فلاح لتبدأ", "Open Falah to start") }
    public var nextPrayerWidget: String { pick("الصلاة القادمة", "Next prayer") }
    public var nextPrayerWidgetHint: String {
        pick("الصلاة القادمة والوقت الباقي عليها، وزر صلّيت", "The next prayer, the time left, and a Prayed button")
    }
    public var todayWidget: String { pick("صلوات اليوم", "Today's prayers") }
    public var todayWidgetHint: String {
        pick("صلوات اليوم الخمس والسلسلة", "Today's five prayers and your streak")
    }
    public var farmWidget: String { pick("مزرعتي", "My farm") }
    public var farmWidgetHint: String {
        pick(
            "نخلة لكل يوم من الشهر، وسجّل صلاتك من الشاشة الرئيسية",
            "A palm for every day of the month, and log prayers from the home screen")
    }

    /// "السابق: العصر 2:58 م" / "Previous: Asr 2:58 PM".
    public func previousAdhan(_ prayerName: String, at time: String) -> String {
        pick("السابق: \(prayerName) \(time)", "Previous: \(prayerName) \(time)")
    }

    /// "التالي: المغرب 5:09 م" / "Next: Maghrib 5:09 PM".
    public func nextAdhan(_ prayerName: String, at time: String) -> String {
        pick("التالي: \(prayerName) \(time)", "Next: \(prayerName) \(time)")
    }
}
