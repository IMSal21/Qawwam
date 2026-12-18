import FalahCore
import UIKit
import UserNotifications

/// Registers the «صلّيت» button of the «صلّيت الفجر؟» and adhan notifications and logs the prayer when it is tapped, through the
/// widgets' intent, so the app, widgets and log agree. The app may be woken in the background for it.
@MainActor
final class FajrNotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let language: AppLanguage = Locale.preferredLanguages.first?.hasPrefix("en") == true ? .english : .arabic
        FajrNotifications.registerCategory(words: Words(language))
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard response.actionIdentifier == FajrNotifications.prayedAction else { return }
        let raw = response.notification.request.content.userInfo[FajrNotifications.prayerKey] as? Int
        _ = try? await MarkPrayedIntent(prayer: raw.flatMap(Prayer.init(rawValue:)) ?? .fajr).perform()
    }

    /// Shows Fajr notifications as banners even while the app is open.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
