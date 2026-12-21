import AppIntents
import FalahCore
import UserNotifications
import WidgetKit

/// The widgets' "صلّيت" button: logs the prayer now, in the App Group's log, takes away the «صلّيت؟» reminders
/// for it, then redraws the widgets.
struct MarkPrayedIntent: AppIntent {
    static let title: LocalizedStringResource = "صلّيت"
    static let isDiscoverable = false

    @Parameter(title: "Prayer")
    var prayer: Int

    init() {}

    init(prayer: Prayer) {
        self.prayer = prayer.rawValue
    }

    func perform() async throws -> some IntentResult {
        guard let prayer = Prayer(rawValue: prayer),
            let defaults = UserDefaults(suiteName: SharedStorage.appGroup),
            let city = OnboardingSettings(defaults: defaults).city,
            let folder = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: SharedStorage.appGroup)
        else { return .result() }
        let store = FilePrayerLogStore(fileURL: folder.appendingPathComponent(SharedStorage.logFileName))
        let day = try WidgetActions.markPrayed(prayer, in: store, at: city.location, now: Date())
        // The app plans the reminders again only when it opens, so a prayer logged from a widget or a
        // notification would still get its «صلّيت العصر؟» an hour after the adhan (Meshari, 2026-12-21).
        let asking = AdhanNotice.askingIdentifiers(for: prayer, on: day)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: asking)
        center.removeDeliveredNotifications(withIdentifiers: asking)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
