import Foundation

/// Words for the adhan notifications and the screen they share with the Fajr alarm.
extension Words {
    public var alarmAndAdhanTitle: String { pick("المنبّه والأذان", "Alarm and adhan") }

    public var adhanNotificationsToggle: String { pick("تنبيه عند كل أذان", "A notification at each adhan") }

    public var adhanNotificationsSubtitle: String {
        pick(
            "إشعار صغير عند دخول وقت كل صلاة، وتذكير بعدها بساعة إذا ما سجّلتها.",
            "A small notification when each prayer comes in, and a reminder an hour later if you haven't logged it.")
    }

    /// "حان وقت الظهر", or "حان وقت الجمعة" on Fridays.
    public func adhanTitle(_ notice: AdhanNotice) -> String {
        timeFor(name(of: notice.prayer, on: notice.day))
    }

    /// The reminder: "صلّيت العصر؟" / "Did you pray Asr?".
    public func reminderTitle(_ notice: AdhanNotice) -> String {
        let prayerName = name(of: notice.prayer, on: notice.day)
        return pick("صلّيت \(prayerName)؟", "Did you pray \(prayerName)?")
    }

    public var reminderBody: String {
        pick("سجّلها لتكبر نخلتك اليوم.", "Log it to grow today's palm.")
    }

    /// "12:05 م · حيّ على الصلاة".
    public func adhanBody(_ notice: AdhanNotice) -> String {
        "\(time(notice.date)) · " + pick("حيّ على الصلاة", "Come to prayer")
    }
}
