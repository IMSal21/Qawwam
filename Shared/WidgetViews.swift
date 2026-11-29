import QawwamCore
import SwiftUI
import WidgetKit

/// The widgets' faces. Compiled into the widget extension and into the app, which shows them in a debug
/// gallery for the pull request screenshots. `state` is nil until onboarding is done.

/// Small home-screen widget: the next prayer and the time left.
struct NextPrayerSmallView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                WidgetTopRow(state: state)
                Spacer(minLength: 4)
                NextPrayerText(state: state)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            NotReadyView(words: words)
        }
    }
}

/// Medium home-screen widget: the next prayer beside today's five prayers.
struct TodayMediumView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    WidgetTopRow(state: state)
                    Spacer(minLength: 4)
                    NextPrayerText(state: state)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                Rectangle().fill(Theme.line).frame(width: 1)
                VStack(spacing: 3) {
                    ForEach(state.slots) { slot in
                        SlotRow(slot: slot)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            NotReadyView(words: words)
        }
    }
}

/// Lock screen circle: today's ring and how many are prayed.
struct TodayCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                RingView(segments: state.ring, lineWidth: 4, shades: true)
                    .padding(2)
                Text(words.number(state.prayedCount))
                    .font(Theme.text(20, .bold))
                    .accessibilityLabel(state.ringLabel)
            } else {
                Image(systemName: "moon.stars")
                    .font(.system(size: 20))
                    .accessibilityLabel(words.openToStart)
            }
        }
    }
}

/// Lock screen rectangle: the next prayer, its time, and the countdown.
struct NextPrayerRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                Text(state.headline)
                    .font(Theme.text(15, .bold))
                    .widgetAccentable()
                Text(state.timeText)
                    .font(Theme.text(13, .medium))
                Text(state.countdown)
                    .font(Theme.text(12))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Lock screen line above the clock.
struct NextPrayerInlineView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        Label(state?.inline ?? words.openToStart, systemImage: state?.isDue == true ? "bell" : "moon.stars")
    }
}

// MARK: Parts

/// The ring with "2 من 5", and the streak.
private struct WidgetTopRow: View {
    let state: WidgetState

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            ZStack {
                RingView(segments: state.ring, lineWidth: 4)
                Text(verbatim: String(state.prayedCount))
                    .font(Theme.text(12, .bold))
                    .foregroundStyle(Theme.ink)
            }
            .frame(width: 34, height: 34)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(state.ringLabel)
            Text(state.ofFiveText)
                .font(Theme.text(12, .medium))
                .foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            Spacer(minLength: 4)
            HStack(spacing: 2) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.gold)
                Text(state.streakText)
                    .font(Theme.text(12, .semibold))
                    .foregroundStyle(Theme.goldText)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(state.streakLabel) \(state.streakText)")
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

/// "حان وقت العصر", "حتى 5:09 م", "باقي ساعة و49 دقيقة".
private struct NextPrayerText: View {
    let state: WidgetState

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.headline)
                .font(Theme.heading(19))
                .foregroundStyle(state.isDue ? Theme.palm : Theme.ink)
            Text(state.timeText)
                .font(Theme.text(16, .semibold))
                .foregroundStyle(Theme.ink)
            Text(state.countdown)
                .font(Theme.text(12, .medium))
                .foregroundStyle(state.isDue ? Theme.goldText : Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// One prayer in the medium widget's list: a dot in its ring colour, its name, its time.
private struct SlotRow: View {
    let slot: WidgetState.Slot

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(RingView.color(slot.segment))
                .frame(width: 8, height: 8)
            Text(slot.name)
                .font(Theme.text(13, slot.segment == .due ? .bold : .medium))
                .foregroundStyle(slot.segment == .due ? Theme.palm : Theme.ink)
            Spacer(minLength: 4)
            Text(slot.time)
                .font(Theme.text(12))
                .foregroundStyle(Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }
}

/// Shown until onboarding is done.
private struct NotReadyView: View {
    let words: Words

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "moon.stars")
                .font(.system(size: 24))
                .foregroundStyle(Theme.palm)
            Text(words.openToStart)
                .font(Theme.text(14, .semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
