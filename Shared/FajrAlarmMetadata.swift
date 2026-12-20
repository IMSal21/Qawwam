#if canImport(AlarmKit)
    import AlarmKit

    /// What a Fajr alarm carries to its Live Activity: nothing beyond the title and buttons AlarmKit already has.
    /// The app schedules with it and the widget extension draws the snooze countdown for the same type.
    @available(iOS 26.0, *)
    struct FajrAlarmMetadata: AlarmMetadata {}
#endif
