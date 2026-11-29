import AppIntents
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
                WidgetTopRow(state: state, showsOfFive: false)
                Spacer(minLength: 4)
                NextPrayerText(state: state)
                AdhanLines(state: state).padding(.top, 3)
                if let prayer = state.prayer, let text = state.prayButtonText {
                    PrayButton(prayer: prayer, text: text).padding(.top, 6)
                }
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
                    AdhanLines(state: state).padding(.top, 3)
                    if let prayer = state.prayer, let text = state.prayButtonText {
                        PrayButton(prayer: prayer, text: text).padding(.top, 6)
                    }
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
                Text(state.countdown)
                    .font(Theme.text(13, .medium))
                // The headline names one adhan, so this line gives the other.
                Text(state.isDue ? state.nextAdhan : state.previousAdhan)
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
    /// The small widget has no room for "2 من 5" beside the streak; the ring's number says it.
    var showsOfFive = true

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            ZStack {
                RingView(segments: state.ring, lineWidth: 4)
                Text(verbatim: String(state.prayedCount))
                    .font(Theme.text(12, .bold))
                    .foregroundStyle(Theme.ink)
            }
            .frame(width: 30, height: 30)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(state.ringLabel)
            if showsOfFive {
                Text(state.ofFiveText)
                    .font(Theme.text(12, .medium))
                    .foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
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

/// "حان وقت العصر", "باقي ساعة و49 دقيقة".
private struct NextPrayerText: View {
    let state: WidgetState

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.headline)
                .font(Theme.heading(18))
                .foregroundStyle(state.isDue ? Theme.palm : Theme.ink)
            Text(state.countdown)
                .font(Theme.text(12, .medium))
                .foregroundStyle(state.isDue ? Theme.goldText : Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// "السابق: العصر 2:58 م" and "التالي: المغرب 5:09 م".
private struct AdhanLines: View {
    let state: WidgetState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(state.previousAdhan)
            Text(state.nextAdhan)
        }
        .font(Theme.text(11))
        .foregroundStyle(Theme.muted)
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

/// "صلّيت العصر": logs the prayer from the widget without opening the app.
struct PrayButton: View {
    let prayer: Prayer
    let text: String

    var body: some View {
        Button(intent: MarkPrayedIntent(prayer: prayer)) {
            Label(text, systemImage: "checkmark")
                .font(Theme.text(13, .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity)
                .background(Theme.palm, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

/// Large home-screen widget: this Hijri month's farm, a plot a day, and today's button.
struct FarmLargeView: View {
    let state: FarmScreenState?
    let widget: WidgetState?
    let words: Words

    var body: some View {
        if let state, let widget {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(state.title).font(Theme.heading(20)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text(state.monthText).font(Theme.text(12, .semibold)).foregroundStyle(Theme.muted)
                }
                HStack(spacing: 6) {
                    FarmPill(text: state.palmsText, background: Theme.surface, foreground: Theme.ink)
                    FarmPill(text: state.fruitText, background: Theme.goldSoft, foreground: Theme.fruitText)
                    Spacer(minLength: 0)
                    Image(systemName: "flame.fill").font(.system(size: 11)).foregroundStyle(Theme.gold)
                    Text(widget.streakText).font(Theme.text(12, .semibold)).foregroundStyle(Theme.goldText)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                FarmGrid(plots: state.plots)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(state.sceneLabel)
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(widget.headline).font(Theme.text(13, .bold))
                            .foregroundStyle(widget.isDue ? Theme.palm : Theme.ink)
                        Text(widget.countdown).font(Theme.text(11, .medium))
                            .foregroundStyle(widget.isDue ? Theme.goldText : Theme.muted)
                        AdhanLines(state: widget)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let prayer = widget.prayer, let text = widget.prayButtonText {
                        PrayButton(prayer: prayer, text: text).frame(width: 130)
                    }
                }
            }
        } else {
            NotReadyView(words: words)
        }
    }
}

/// The month as a calendar page: seven columns, Sunday first, in the reading direction.
private struct FarmGrid: View {
    let plots: [Plot]

    var body: some View {
        let rows = (plots.map(\.position.row).max() ?? 0) + 1
        Grid(horizontalSpacing: 3, verticalSpacing: 3) {
            ForEach(0..<rows, id: \.self) { row in
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        if let plot = plots.first(where: { $0.position.row == row && $0.position.column == column }) {
                            PalmGlyph(plot: plot)
                                .background(
                                    plot.isToday || plot.state == .fruiting
                                        ? Theme.goldSoft : Theme.surface.opacity(0.6),
                                    in: RoundedRectangle(cornerRadius: 6))
                                .overlay {
                                    // Today in gold; a fruiting day in the farm's date-bunch frame, so it stands
                                    // out from a plain palm at a glance.
                                    if plot.isToday {
                                        RoundedRectangle(cornerRadius: 6).stroke(Theme.gold, lineWidth: 1.5)
                                    } else if plot.state == .fruiting {
                                        RoundedRectangle(cornerRadius: 6).stroke(Theme.fruitFrame, lineWidth: 1.5)
                                    }
                                }
                        } else {
                            Color.clear
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }
}

private struct FarmPill: View {
    let text: String
    let background: Color
    let foreground: Color

    var body: some View {
        Text(text)
            .font(Theme.text(11, .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(background, in: .capsule)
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
