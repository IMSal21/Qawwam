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
        pick(
            "التاريخ، والأذان السابق والقادم مع الوقت الماضي والباقي",
            "The date, the last and next adhan, and the time since and until")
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

    // MARK: Dates

    /// "جمادى 1" / "Jumada I": short enough for a lock screen circle.
    public func hijriMonthShort(_ date: HijriDate) -> String {
        pick(Self.arabicHijriMonthsShort[date.month - 1], Self.englishHijriMonthsShort[date.month - 1])
    }

    /// "1448 هـ" / "1448 AH".
    public func hijriYear(_ date: HijriDate) -> String {
        pick("\(date.year) هـ", "\(date.year) AH")
    }

    /// "10 نوفمبر" / "10 Nov".
    public func gregorianShort(_ day: DayKey) -> String {
        pick(
            "\(number(day.day)) \(Self.arabicGregorianMonths[day.month - 1])",
            "\(number(day.day)) \(Self.englishGregorianMonths[day.month - 1].prefix(3))")
    }

    /// The weekday's first letter for the week of dots: "ث" / "T".
    public func weekdayLetter(_ day: DayKey) -> String {
        pick(Self.arabicWeekdayLetters[day.weekdayIndex], Self.englishWeekdayLetters[day.weekdayIndex])
    }

    static let arabicHijriMonthsShort = [
        "محرم", "صفر", "ربيع 1", "ربيع 2", "جمادى 1", "جمادى 2", "رجب", "شعبان", "رمضان", "شوال", "القعدة", "الحجة",
    ]
    static let englishHijriMonthsShort = [
        "Muharram", "Safar", "Rabi' I", "Rabi' II", "Jumada I", "Jumada II", "Rajab", "Sha'ban", "Ramadan",
        "Shawwal", "Dhu al-Q.", "Dhu al-H.",
    ]
    static let arabicWeekdayLetters = ["ح", "ن", "ث", "ر", "خ", "ج", "س"]
    static let englishWeekdayLetters = ["S", "M", "T", "W", "T", "F", "S"]

    // MARK: Streak and today's palm

    public var noPrayerMissed: String { pick("كل صلاة مسجّلة", "every prayer logged") }

    /// Today's palm by how many prayers are in: bare soil up to a full palm.
    public func palmStage(_ stage: Int) -> String {
        switch stage {
        case ...0: pick("أرض جاهزة", "Ready soil")
        case 1: pick("بذرة", "A seed")
        case 2: pick("نبتة تنمو", "A sprout")
        case 3: pick("فسيلة", "A young palm")
        case 4: pick("نخلة صغيرة", "A small palm")
        default: pick("نخلة كاملة", "A full palm")
        }
    }

    /// "المرحلة 2 من 5" / "Stage 2 of 5".
    public func stageOfFive(_ stage: Int) -> String {
        pick("المرحلة \(number(stage)) من 5", "Stage \(number(stage)) of 5")
    }

    /// "صلِّ العصر لتكبر نخلتك" / "Pray Asr to grow your palm".
    public func prayToGrow(_ prayerName: String) -> String {
        pick("صلِّ \(prayerName) لتكبر نخلتك", "Pray \(prayerName) to grow your palm")
    }

    /// "تكبر مع المغرب" / "Grows again at Maghrib".
    public func growsAt(_ prayerName: String) -> String {
        pick("تكبر نخلتك مع \(prayerName)", "Grows again at \(prayerName)")
    }

    public var palmComplete: String { pick("اكتملت نخلة اليوم", "Today's palm is complete") }
    public var palmStopped: String { pick("توقفت نخلة اليوم", "Today's palm stopped growing") }

    // MARK: New widgets' names

    public var hijriDateWidget: String { pick("التاريخ الهجري", "Hijri date") }
    public var hijriDateWidgetHint: String {
        pick(
            "التاريخ الهجري بتقويم أم القرى، والميلادي، والأذان القادم",
            "The Umm al-Qura date, the Gregorian date and the next adhan")
    }
    public var palmWidget: String { pick("نخلة اليوم", "Today's palm") }
    public var palmWidgetHint: String {
        pick("نخلتك تكبر مع كل صلاة اليوم", "Your palm grows with every prayer today")
    }
    public var streakWidget: String { pick("السلسلة والأسبوع", "Streak & week") }
    public var streakWidgetHint: String {
        pick("سلسلتك وصلواتك في آخر سبعة أيام", "Your streak and your prayers over the last seven days")
    }
    public var prayerTimesWidget: String { pick("مواقيت الصلاة", "Prayer times") }
    public var prayerTimesWidgetHint: String {
        pick("مواقيت الصلوات الخمس بتقويم أم القرى", "The five prayer times, Umm al-Qura")
    }
    public var nextAdhanWidget: String { pick("الأذان القادم", "Next adhan") }
    public var nextAdhanWidgetHint: String {
        pick("الأذان القادم بعدّاد مباشر على شاشة القفل", "The next adhan with a live countdown")
    }

    public var sinceAdhanWidget: String { pick("منذ الأذان", "Since the adhan") }
    public var sinceAdhanWidgetHint: String {
        pick("كم مضى على آخر أذان، بعدّاد مباشر", "How long since the last adhan, as a live timer")
    }
    public var adhanTimeWidget: String { pick("وقت الأذان", "Adhan time") }
    public var adhanTimeWidgetHint: String {
        pick("اسم الصلاة القادمة ووقت أذانها", "The next prayer and its adhan time")
    }
    /// Over the next prayer's name in the lock screen circle: "القادمة" / "Next".
    public var upNext: String { pick("القادمة", "Next") }

    // MARK: Since and until the adhan

    /// A short duration for the widgets: "34 د", "1 س 49 د" / "34m", "1h 49m".
    public func short(minutes total: Int) -> String {
        let hours = max(total, 0) / 60
        let minutes = max(total, 0) % 60
        if hours == 0 { return pick("\(number(minutes)) د", "\(number(minutes))m") }
        if minutes == 0 { return pick("\(number(hours)) س", "\(number(hours))h") }
        return pick("\(number(hours)) س \(number(minutes)) د", "\(number(hours))h \(number(minutes))m")
    }

    /// "قبل 34 د" / "34m ago".
    public func ago(minutes: Int) -> String {
        pick("قبل \(short(minutes: minutes))", "\(short(minutes: minutes)) ago")
    }

    /// "بعد 1 س 49 د" / "in 1h 49m".
    public func after(minutes: Int) -> String {
        pick("بعد \(short(minutes: minutes))", "in \(short(minutes: minutes))")
    }

    /// "مضى على العصر" / "Since Asr".
    public func sinceCaption(_ prayerName: String) -> String {
        pick("مضى على \(prayerName)", "Since \(prayerName)")
    }

    /// "باقي على المغرب" / "Until Maghrib".
    public func untilCaption(_ prayerName: String) -> String {
        pick("باقي على \(prayerName)", "Until \(prayerName)")
    }

    /// Hours and minutes as a clock: "1:49", "0:34".
    public func clock(minutes total: Int) -> String {
        let minutes = max(total, 0) % 60
        return "\(number(max(total, 0) / 60)):\(minutes < 10 ? "0" : "")\(minutes)"
    }

    /// "مضى 0:34 · باقي 1:49" / "0:34 ago · 1:49 left".
    public func sinceUntil(since: String, until: String) -> String {
        pick("مضى \(since) · باقي \(until)", "\(since) ago · \(until) left")
    }

    /// "بعد 1:49" / "in 1:49".
    public func after(clock: String) -> String {
        pick("بعد \(clock)", "in \(clock)")
    }

    /// Before the timer counting up from the last adhan: "مضى" / "since".
    public var elapsed: String { pick("مضى", "since") }
    /// Before the timer counting down to the next adhan: "باقي" / "in".
    public var remaining: String { pick("باقي", "in") }
}
