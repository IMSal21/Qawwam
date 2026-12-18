import Foundation

/// Words for the adhan notifications and the screen they share with the Fajr alarm.
extension Words {
    public var alarmAndAdhanTitle: String { pick("المنبّه والأذان", "Alarm and adhan") }

    public var adhanNotificationsToggle: String { pick("تنبيه عند كل أذان", "A notification at each adhan") }

    public var adhanNotificationsSubtitle: String {
        pick(
            "إشعار صغير عند دخول وقت كل صلاة من الخمس، فيه زر «صلّيت».",
            "A small notification when each of the five prayers comes in, with an \"I prayed\" button.")
    }

    /// "حان وقت الظهر", or "حان وقت الجمعة" on Fridays.
    public func adhanTitle(_ notice: AdhanNotice) -> String {
        timeFor(name(of: notice.prayer, on: notice.day))
    }

    /// "12:05 م · حيّ على الصلاة".
    public func adhanBody(_ notice: AdhanNotice) -> String {
        "\(time(notice.date)) · " + pick("حيّ على الصلاة", "Come to prayer")
    }
}
