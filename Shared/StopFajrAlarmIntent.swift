#if canImport(AlarmKit)
    import AlarmKit
    import AppIntents
    import Foundation

    /// The «إيقاف» button on the snoozed alarm's Live Activity: stops the alarm so it doesn't ring again.
    @available(iOS 26.0, *)
    struct StopFajrAlarmIntent: LiveActivityIntent {
        static let title: LocalizedStringResource = "إيقاف المنبّه"
        static let isDiscoverable = false

        @Parameter(title: "Alarm")
        var alarmID: String

        init() {}

        init(alarmID: UUID) {
            self.alarmID = alarmID.uuidString
        }

        func perform() async throws -> some IntentResult {
            if let id = UUID(uuidString: alarmID) {
                try? AlarmManager.shared.stop(id: id)
            }
            return .result()
        }
    }
#endif
