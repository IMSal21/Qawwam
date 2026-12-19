#if canImport(AlarmKit)
    import ActivityKit
    import AlarmKit
    import SwiftUI
    import WidgetKit

    /// The Fajr alarm on the lock screen and in the Dynamic Island while it is snoozed. AlarmKit shows the
    /// ringing alarm itself; it needs this for the countdown, or it may drop a snoozed alarm.
    @available(iOS 26.0, *)
    struct FajrAlarmLiveActivity: Widget {
        var body: some WidgetConfiguration {
            ActivityConfiguration(for: AlarmAttributes<FajrAlarmMetadata>.self) { context in
                HStack(spacing: 12) {
                    Image(systemName: "alarm.fill").font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(Theme.palm)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Self.title(context)).font(Theme.text(16, .bold))
                        Self.countdown(context.state).font(Theme.heading(28)).monospacedDigit()
                    }
                    Spacer()
                }
                .padding(16)
                .foregroundStyle(Theme.ink)
                .activityBackgroundTint(Theme.ground)
            } dynamicIsland: { context in
                DynamicIsland {
                    DynamicIslandExpandedRegion(.leading) {
                        Image(systemName: "alarm.fill").foregroundStyle(Theme.dueRing)
                    }
                    DynamicIslandExpandedRegion(.center) {
                        Text(Self.title(context)).font(Theme.text(15, .semibold))
                    }
                    DynamicIslandExpandedRegion(.trailing) {
                        Self.countdown(context.state).font(Theme.text(15, .bold)).monospacedDigit()
                    }
                } compactLeading: {
                    Image(systemName: "alarm.fill").foregroundStyle(Theme.dueRing)
                } compactTrailing: {
                    Self.countdown(context.state).monospacedDigit().frame(maxWidth: 52)
                } minimal: {
                    Image(systemName: "alarm.fill").foregroundStyle(Theme.dueRing)
                }
            }
        }

        private static func title(_ context: ActivityViewContext<AlarmAttributes<FajrAlarmMetadata>>) -> String {
            String(localized: context.attributes.presentation.alert.title)
        }

        /// Counts down to when the snoozed alarm rings again.
        @ViewBuilder
        private static func countdown(_ state: AlarmPresentationState) -> some View {
            switch state.mode {
            case .countdown(let countdown):
                Text(timerInterval: Date.now...max(countdown.fireDate, Date.now), countsDown: true)
            default:
                Image(systemName: "alarm")
            }
        }
    }
#endif
