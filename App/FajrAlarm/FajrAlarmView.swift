import FalahCore
import SwiftUI
import UIKit

/// المنبّه والأذان: a notification at each adhan, and the Fajr alarm: on or off, how long before the adhan, the next alarm, and what to do if permission was refused.
struct FajrAlarmView: View {
    let store: TodayStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    /// Set once «جرّب المنبّه» has set a test alarm.
    @State private var testSet = false

    private var words: Words { store.words }
    private var alarm: FajrAlarmController { store.fajrAlarm }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(words.back)
                .padding(.leading, -10)
                Text(words.alarmAndAdhanTitle).font(Theme.heading(30)).accessibilityAddTraits(.isHeader)
                adhan
                VStack(alignment: .leading, spacing: 6) {
                    Text(words.fajrAlarmTitle).font(Theme.text(18, .bold)).accessibilityAddTraits(.isHeader)
                    Text(words.fajrAlarmSubtitle).font(Theme.text(14)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 4)
                .padding(.top, 6)
                toggle
                testButton
                if alarm.isDenied { denied }
                if alarm.settings.isOn {
                    next
                    choices
                }
                // The fallback notification has no snooze; the test alarm uses this too.
                if alarm.usesAlarmKit { snooze }
                if FajrAlarmSound.isBundled {
                    Text(words.fajrAlarmSoundCredit).font(Theme.text(12)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
                if !alarm.usesAlarmKit {
                    Text(words.fajrAlarmFallbackNote).font(Theme.text(13)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .toolbar(.hidden, for: .navigationBar)
        .task { await store.rescheduleFajrAlarm() }
    }

    private var toggle: some View {
        Toggle(
            isOn: Binding(
                get: { alarm.settings.isOn },
                set: { on in Task { await store.setFajrAlarm(on: on) } })
        ) {
            HStack(spacing: 10) {
                Image(systemName: "alarm").foregroundStyle(Theme.palm).font(.system(size: 18, weight: .semibold))
                Text(words.fajrAlarmToggle).font(Theme.text(16, .semibold))
            }
        }
        .tint(Theme.palm)
        .padding(.horizontal, 14)
        .frame(minHeight: 56)
        .background(.white, in: .rect(cornerRadius: 14))
        .accessibilityIdentifier("fajr-alarm-toggle")
    }

    /// A small notification at each of the five adhans.
    private var adhan: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(
                isOn: Binding(
                    get: { alarm.adhanSettings.isOn },
                    set: { on in Task { await store.setAdhanNotifications(on: on) } })
            ) {
                HStack(spacing: 10) {
                    Image(systemName: "bell").foregroundStyle(Theme.palm).font(.system(size: 18, weight: .semibold))
                    Text(words.adhanNotificationsToggle).font(Theme.text(16, .semibold))
                }
            }
            .tint(Theme.palm)
            .accessibilityIdentifier("adhan-toggle")
            Text(words.adhanNotificationsSubtitle).font(Theme.text(13)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(.white, in: .rect(cornerRadius: 14))
    }

    /// Rings a real alarm in a minute, so the sound and silent mode can be checked right away.
    private var testButton: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Task { testSet = await store.testFajrAlarm() }
            } label: {
                Label(words.fajrAlarmTest, systemImage: "speaker.wave.2")
                    .font(Theme.text(15, .semibold))
                    .foregroundStyle(Theme.palm)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(.white, in: .rect(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.palm.opacity(0.3), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("fajr-alarm-test")
            if testSet {
                Text(words.fajrAlarmTestSet).font(Theme.text(13)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .accessibilityIdentifier("fajr-alarm-test-set")
            }
        }
    }

    @ViewBuilder
    private var next: some View {
        if let first = alarm.plan.alarms.first, let last = alarm.plan.alarms.last {
            VStack(alignment: .leading, spacing: 4) {
                Text(words.nextFajrAlarm(first)).font(Theme.text(16, .bold))
                Text(words.fajrAlarmSetUntil(last.day)).font(Theme.text(13)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.goldSoft, in: .rect(cornerRadius: 14))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("fajr-alarm-next")
        }
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(words.fajrAlarmWhen).font(Theme.text(16, .bold)).padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(FajrAlarmSettings.choices.enumerated()), id: \.element) { index, minutes in
                    if index > 0 { Divider().overlay(Theme.line) }
                    choice(minutes)
                }
            }
            .background(.white, in: .rect(cornerRadius: 14))
        }
    }

    /// How long Snooze waits, as segments: 5, 10, 15, 20 minutes.
    private var snooze: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(words.fajrAlarmSnoozeTitle).font(Theme.text(16, .bold)).padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            Picker(
                words.fajrAlarmSnoozeTitle,
                selection: Binding(
                    get: { alarm.settings.snoozeMinutes },
                    set: { minutes in Task { await store.setFajrAlarmSnoozeMinutes(minutes) } })
            ) {
                ForEach(FajrAlarmSettings.snoozeChoices, id: \.self) { minutes in
                    Text(words.snoozeChoice(minutes)).tag(minutes)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("fajr-snooze")
        }
    }

    private func choice(_ minutes: Int) -> some View {
        let selected = alarm.settings.minutesBefore == minutes
        return Button {
            Task { await store.setFajrAlarmMinutesBefore(minutes) }
        } label: {
            HStack {
                Text(words.fajrAlarmChoice(minutes)).font(Theme.text(15, selected ? .semibold : .regular))
                Spacer()
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.palm)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("fajr-choice-\(minutes)")
    }

    private var denied: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(words.fajrAlarmDenied).font(Theme.text(14)).fixedSize(horizontal: false, vertical: true)
            Button(words.openSettings) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .font(Theme.text(15, .semibold))
            .foregroundStyle(Theme.palm)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.missedSoft, in: .rect(cornerRadius: 14))
    }
}
