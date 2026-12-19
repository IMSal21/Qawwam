import Foundation

/// Words for the Fajr alarm: its settings screen, the alarm itself and its notifications.
extension Words {
    // MARK: Settings

    public var fajrAlarmTitle: String { pick("منبّه الفجر", "Fajr alarm") }

    public var fajrAlarmSubtitle: String {
        pick(
            "منبّه حقيقي يرن حتى في الوضع الصامت، ويتبع وقت الفجر كل يوم حسب تقويم أم القرى.",
            "A real alarm that rings even on silent, and follows Fajr's time every day by the Umm al-Qura calendar.")
    }

    public var fajrAlarmToggle: String { pick("شغّل المنبّه", "Alarm on") }
    public var fajrAlarmWhen: String { pick("متى يرن", "When it rings") }
    public var fajrAlarmOff: String { pick("مطفأ", "Off") }

    /// "قبل 15 دقيقة", "وقت الأذان", "بعد الأذان بـ5 دقائق".
    public func fajrAlarmChoice(_ minutesBefore: Int) -> String {
        if minutesBefore == 0 { return pick("وقت الأذان", "At the adhan") }
        if minutesBefore < 0 {
            let after = minutes(-minutesBefore)
            return pick("بعد الأذان بـ\(after)", "\(after) after the adhan")
        }
        return pick("قبل \(minutes(minutesBefore))", "\(minutes(minutesBefore)) before")
    }

    /// "المنبّه القادم: الجمعة 4:43 ص".
    public func nextFajrAlarm(_ alarm: FajrAlarm) -> String {
        pick(
            "المنبّه القادم: \(weekday(alarm.day)) \(time(alarm.fireDate))",
            "Next alarm: \(weekday(alarm.day)) \(time(alarm.fireDate))")
    }

    /// "مضبوط حتى 31 ديسمبر 2026م، ويتجدد كلما فتحت فلاح."
    public func fajrAlarmSetUntil(_ day: DayKey) -> String {
        pick(
            "مضبوط حتى \(gregorian(day))، ويتجدد كلما فتحت فلاح.",
            "Set until \(gregorian(day)). It renews every time you open Falah.")
    }

    public var fajrAlarmDenied: String {
        pick(
            "فلاح لا يملك إذن المنبّهات. فعّله من الإعدادات.",
            "Falah isn't allowed to set alarms. Turn it on in Settings.")
    }

    public var openSettings: String { pick("فتح الإعدادات", "Open Settings") }

    public var fajrAlarmFallbackNote: String {
        pick(
            "جهازك يعمل بإصدار أقدم من iOS 26.1، فيصلك إشعار مهم بدل المنبّه، ولا يرن في الوضع الصامت.",
            "Your iPhone runs a version older than iOS 26.1, so you'll get a time-sensitive notification instead of "
                + "an alarm, and it won't ring on silent.")
    }

    // MARK: The alarm

    /// "الفجر 4:58 ص" at the adhan, "الفجر بعد 15 دقيقة · 4:58 ص" before it, and
    /// "أذّن الفجر قبل 5 دقائق · 4:58 ص" after it.
    public func fajrAlarmAlert(_ alarm: FajrAlarm) -> String {
        let fajr = name(of: .fajr, on: alarm.day)
        let clock = time(alarm.fajr)
        if alarm.minutesBefore == 0 { return "\(fajr) \(clock)" }
        if alarm.minutesBefore < 0 {
            let ago = minutes(-alarm.minutesBefore)
            return pick("أذّن \(fajr) قبل \(ago) · \(clock)", "\(fajr) adhan \(ago) ago · \(clock)")
        }
        return pick(
            "\(fajr) بعد \(minutes(alarm.minutesBefore)) · \(clock)",
            "\(fajr) in \(minutes(alarm.minutesBefore)) · \(clock)")
    }

    /// The test button, and what it says once the test alarm is set.
    public var fajrAlarmTest: String { pick("جرّب المنبّه", "Test the alarm") }
    public var fajrAlarmTestSet: String {
        pick(
            "يرن بعد دقيقة. اقفل الشاشة وخلّ الجوال على الصامت لتتأكد.",
            "It rings in a minute. Lock the screen and switch to silent to be sure.")
    }
    public var fajrAlarmTestTitle: String { pick("تجربة منبّه الفجر", "Fajr alarm test") }

    /// The CC BY 3.0 credit for the adhan recording the alarm plays.
    public var fajrAlarmSoundCredit: String {
        pick(
            "صوت المنبّه: أذان المسجد الحرام، تسجيل Seyfula Islam، 21 يناير 2013، برخصة CC BY 3.0.",
            "Alarm sound: the adhan at Masjid al-Haram, recorded by Seyfula Islam, 21 January 2013, CC BY 3.0.")
    }

    public var snooze: String { pick("غفوة", "Snooze") }
    /// Stops a snoozed alarm from its Live Activity.
    public var stopAlarm: String { pick("إيقاف", "Stop") }

    /// The ringing alarm's title (Meshari, 2026-12-19).
    public var fajrAlarmRingTitle: String { pick("حيّ على الفلاح", "Come to success") }

    /// The snooze button on the ringing alarm: "غفوة 10 دقائق".
    public func snoozeButton(_ minutes: Int) -> String {
        pick("غفوة \(self.minutes(minutes))", "Snooze \(self.minutes(minutes))")
    }

    /// The snooze length setting, and each choice: "10 دقائق".
    public var fajrAlarmSnoozeTitle: String { pick("مدة الغفوة", "Snooze length") }
    public func snoozeChoice(_ minutes: Int) -> String { self.minutes(minutes) }

    /// The fallback notification's body.
    public var fajrAlarmBody: String { pick("حيّ على الصلاة، حيّ على الفلاح", "Come to prayer, come to success") }

    // MARK: The follow-up

    public var fajrCheckInTitle: String { pick("صلّيت الفجر؟", "Did you pray Fajr?") }

    public var fajrCheckInBody: String {
        pick("سجّلها لتكبر نخلتك وتستمر سلسلة الفجر.", "Log it to grow your palm and keep your Fajr streak.")
    }

    public var prayedAction: String { pick("صلّيت", "I prayed") }

    // MARK: Helpers

    /// How long before the adhan: "10 دقائق", "15 دقيقة", "ساعة" / "10 minutes", "1 hour".
    func minutes(_ count: Int) -> String {
        if count == 60 { return pick("ساعة", "1 hour") }
        switch language {
        case .arabic: return ArabicCountedNoun.minuteAfter.counted(count, digits: number(count))
        case .english: return "\(number(count)) \(count == 1 ? "minute" : "minutes")"
        }
    }
}
