#if canImport(AlarmKit)
    import ActivityKit
    import AlarmKit
    import FalahCore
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
                    Self.stopButton(context.state)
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
                    DynamicIslandExpandedRegion(.bottom) {
                        Self.stopButton(context.state).frame(maxWidth: .infinity)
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

        private static let words = Words(
            Locale.preferredLanguages.first?.hasPrefix("en") == true ? .english : .arabic)

        /// «إيقاف»: stops the snoozed alarm so it doesn't ring again (Meshari, 2026-12-19).
        private static func stopButton(_ state: AlarmPresentationState) -> some View {
            Button(intent: StopFajrAlarmIntent(alarmID: state.alarmID)) {
                Label(words.stopAlarm, systemImage: "xmark")
                    .font(Theme.text(15, .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Theme.palm)
            .foregroundStyle(.white)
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
