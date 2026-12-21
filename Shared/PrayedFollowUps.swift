import FalahCore
import UserNotifications

/// Withdraws the «صلّيت …؟» notifications about a prayer once it is logged, so they only come when it isn't.
/// Shared by the app and the widgets: a prayer logged from a widget or a notification's «صلّيت» button doesn't
/// wake the app, so the app's reschedule can't be relied on to remove them in time (Meshari, 2026-12-21).
enum PrayedFollowUps {
    /// Removes the pending reminder and Fajr check-in for `prayer` on `day`, and any already on the lock screen.
    static func withdraw(_ prayer: Prayer, on day: DayKey) {
        let ids = AdhanNotice.followUpIdentifiers(for: prayer, on: day)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }
}
