import AppIntents
import QawwamCore
import WidgetKit

/// The widgets' "صلّيت" button: logs the prayer now, in the App Group's log, then redraws the widgets.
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
        try WidgetActions.markPrayed(prayer, in: store, at: city.location, now: Date())
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
