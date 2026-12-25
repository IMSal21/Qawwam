import AppIntents
import FalahCore
import WidgetKit

/// The widgets' "صلّيت" button: logs the prayer now, in the App Group's log, withdraws its «صلّيت …؟»
/// notifications, then redraws the widgets.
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
        // Redraw first. Withdrawing doesn't wait for iOS, so it doesn't hold up the button either way.
        WidgetCenter.shared.reloadAllTimelines()
        PrayedFollowUps.withdraw(prayer, on: day)
        return .result()
    }
}
