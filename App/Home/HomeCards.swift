import FalahCore
import SwiftUI

/// The card under the farm: today's ring, what's due or next, what praying earns, and the button.
struct ActionCardView: View {
    let action: HomeState.ActionCard
    let clock: HomeState.AdhanClock
    let ring: [RingSegment]
    let stage: Int
    let words: Words
    let onPray: (Prayer) -> Void

    var body: some View {
        VStack(spacing: 12) {
            AdhanClockView(clock: clock)
            actionRow
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.surface, in: .rect(cornerRadius: 24))
        .shadow(color: Theme.ink.opacity(0.08), radius: 11, y: 6)
    }

    private var actionRow: some View {
        HStack(spacing: 14) {
            ZStack {
                RingView(segments: ring, lineWidth: 6)
                VStack(spacing: 0) {
                    Text(words.number(stage)).font(Theme.heading(19))
                    Text(words.ofFive).font(Theme.text(10)).foregroundStyle(Theme.muted)
                }
            }
            .frame(width: 64, height: 64)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(words.prayedOutOfFive(stage))

            VStack(alignment: .leading, spacing: 2) {
                Text(action.title).font(Theme.text(18, .bold)).fixedSize(horizontal: false, vertical: true)
                if !action.subtitle.isEmpty {
                    Text(action.subtitle).font(Theme.text(13)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(action.stake)
                    .font(Theme.text(12.5, .semibold))
                    .foregroundStyle(action.tone == .gold ? Theme.goldText : Theme.palm)
                    .padding(.top, 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let prayer = action.prayer {
                Button {
                    onPray(prayer)
                } label: {
                    Text(words.prayed)
                        .font(Theme.text(19, .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 54)
                        .background(Theme.palm, in: .rect(cornerRadius: 18))
                        .shadow(color: Theme.palm.opacity(0.35), radius: 6, y: 4)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// How long since the last adhan and how long until the next, in large figures, with a bar between them.
/// The store reads the clock every minute, so both sides stay current.
struct AdhanClockView: View {
    let clock: HomeState.AdhanClock

    var body: some View {
        // One line and a bar, so the card stays short enough for the week card to clear the tab bar.
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                side(clock.sinceCaption, clock.since, colour: Theme.ink)
                Spacer(minLength: 8)
                side(clock.untilCaption, clock.until, colour: Theme.palm)
            }
            ProgressView(value: clock.progress)
                .tint(Theme.palm)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(clock.spoken)
        .accessibilityIdentifier("adhan-clock")
    }

    private func side(_ caption: String, _ figure: String, colour: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(caption).font(Theme.text(12.5, .semibold)).foregroundStyle(Theme.muted)
            Text(figure)
                .font(Theme.heading(18))
                .monospacedDigit()
                .foregroundStyle(colour)
                .contentTransition(.numericText())
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

/// The last seven days as palms, the streak, and how far it is to the next building.
struct WeekCardView: View {
    let home: HomeState
    let words: Words

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(words.thisWeek).font(Theme.text(13.5, .semibold))
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").font(.system(size: 11)).foregroundStyle(Theme.dates)
                    Text(home.streakText).font(Theme.text(13.5, .semibold))
                }
                .foregroundStyle(Theme.goldText)
            }
            HStack(spacing: 0) {
                ForEach(home.week) { day in
                    VStack(spacing: 3) {
                        PalmGlyph(plot: day.plot)
                            .padding(3)
                            .frame(width: 36, height: 36)
                            .background(background(day), in: .rect(cornerRadius: 12))
                            .overlay {
                                if day.isToday && day.state == .growing {
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(Theme.palm, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                                }
                            }
                        Text(day.label).font(Theme.text(11)).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(day.spoken)
                }
            }
            if let goal = home.goalText {
                Divider().overlay(Theme.line)
                HStack(spacing: 10) {
                    Image(systemName: "building.columns").font(.system(size: 13)).foregroundStyle(Theme.gold)
                    ProgressView(value: home.goalProgress)
                        .tint(Theme.fruitFrame)
                        .accessibilityHidden(true)
                    Text(goal).font(Theme.text(12.5, .bold)).fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.surface, in: .rect(cornerRadius: 24))
        .shadow(color: Theme.ink.opacity(0.06), radius: 11, y: 6)
    }

    private func background(_ day: HomeState.WeekDay) -> Color {
        switch day.state {
        case .fruiting: Theme.goldSoft
        case .grown: Theme.onTimeSoft
        case .wilted: Theme.missedSoft
        case .growing: Theme.surface
        case .future, .unused: Theme.upcomingRow
        }
    }
}

/// Five prayers in a row. Tapping one opens its sheet; upcoming prayers can't be tapped.
struct PrayerStripView: View {
    let strip: DayStrip
    let onOpen: (Prayer) -> Void
    /// -1 for the day before, +1 for the day after.
    let onMove: (Int) -> Void

    @Environment(\.layoutDirection) private var direction

    var body: some View {
        VStack(spacing: 2) {
            // Today needs no title, since the header names it; other days say which day they are.
            if !strip.isCurrent {
                Text(strip.title)
                    .font(Theme.text(12.5, .semibold))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 2)
                    .accessibilityIdentifier("day-title")
            }
            HStack(spacing: 0) {
                arrow("chevron.backward", label: strip.backLabel, enabled: strip.canGoBack, step: -1, id: "day-back")
                days
                arrow("chevron.forward", label: strip.forwardLabel, enabled: strip.canGoForward, step: 1, id: "day-next")
            }
        }
        .padding(8)
        .background(Theme.surface, in: .rect(cornerRadius: 24))
        .shadow(color: Theme.ink.opacity(0.06), radius: 11, y: 6)
        .contentShape(.rect)
        // Alongside the page's scrolling, which keeps vertical drags.
        .simultaneousGesture(
            DragGesture(minimumDistance: 24).onEnded { value in
                let dx = value.translation.width
                guard abs(dx) > abs(value.translation.height), abs(dx) > 40 else { return }
                // A swipe toward the reading direction's end brings the next day, as on a page.
                let towardEnd = direction == .leftToRight ? dx < 0 : dx > 0
                let step = towardEnd ? 1 : -1
                if step < 0 ? strip.canGoBack : strip.canGoForward { onMove(step) }
            }
        )
    }

    private var days: some View {
        HStack(spacing: 0) {
            ForEach(strip.rows) { row in
                Button {
                    onOpen(row.prayer)
                } label: {
                    VStack(spacing: 3) {
                        icon(row.pill)
                        Text(row.name).font(Theme.text(13.5, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(row.time).font(Theme.text(11)).foregroundStyle(Theme.muted).lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 76)
                    .background(isDue(row) ? Theme.onTimeSoft : .clear, in: .rect(cornerRadius: 16))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                // Only the open prayer day can be logged; other days show what happened or what's to come.
                .disabled(row.pill == .upcoming || !strip.isCurrent)
                .accessibilityLabel(row.name)
                .accessibilityValue(row.pillText)
                .accessibilityIdentifier("prayer-\(row.prayer)")
            }
        }
        .id(strip.day)
        .transition(.opacity)
    }

    private func arrow(_ symbol: String, label: String, enabled: Bool, step: Int, id: String) -> some View {
        Button {
            onMove(step)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(enabled ? Theme.palm : Theme.line)
                .frame(width: 22, height: 76)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private func isDue(_ row: TodayState.Row) -> Bool {
        row.pill == .due || row.pill == .notLoggedLate
    }

    @ViewBuilder private func icon(_ pill: TodayState.Pill) -> some View {
        switch pill {
        case .onTime:
            Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                .frame(width: 30, height: 30).background(Theme.palm, in: .circle)
        case .late:
            Image(systemName: "clock").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 30, height: 30).background(Theme.lateRing, in: .circle)
        case .due, .notLoggedLate:
            Circle().fill(Theme.palm).frame(width: 6, height: 6)
                .frame(width: 30, height: 30)
                .overlay(Circle().strokeBorder(pill == .due ? Theme.palm : Theme.lateRing, lineWidth: 2))
        case .missed:
            Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                .frame(width: 30, height: 30).background(Theme.missed, in: .circle)
        case .upcoming:
            Circle().fill(Theme.upcomingSoft).frame(width: 30, height: 30)
        }
    }
}

/// What can be done with one prayer: log it, or for a logged prayer change congregation, timing or undo.
struct PrayerSheet: View {
    let row: TodayState.Row
    let words: Words
    let store: TodayStore
    let onPray: (Bool) -> Void
    @State private var inCongregation = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name).font(Theme.heading(24))
                    Text("\(row.time) · \(row.pillText)").font(Theme.text(13)).foregroundStyle(Theme.muted)
                }
                Spacer()
            }
            if row.actions.contains(.pray) {
                Toggle(isOn: $inCongregation) {
                    Text(words.inCongregation).font(Theme.text(15, .semibold))
                }
                .tint(Theme.palm)
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(Theme.ground, in: .rect(cornerRadius: 16))
                Button {
                    onPray(inCongregation)
                } label: {
                    Text(words.prayed).font(Theme.text(18, .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Theme.palm, in: .rect(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            }
            if row.actions.contains(.undo) {
                Toggle(
                    isOn: Binding(get: { row.inCongregation }, set: { _ in store.toggleCongregation(for: row.prayer) })
                ) {
                    Text(words.inCongregation).font(Theme.text(15, .semibold))
                }
                .tint(Theme.palm)
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(Theme.ground, in: .rect(cornerRadius: 16))
                if row.actions.contains(.setOnTime) {
                    sheetButton(words.prayedItOnTime, color: Theme.palm) { store.setTiming(.onTime, for: row.prayer) }
                }
                if row.actions.contains(.setLate) {
                    sheetButton(words.markLate, color: Theme.muted) { store.setTiming(.late, for: row.prayer) }
                }
                sheetButton(words.undo, color: Theme.ink, outlined: true) {
                    store.undo(row.prayer)
                    dismiss()
                }
                .accessibilityLabel(row.undoLabel)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
        .presentationDragIndicator(.visible)
    }

    private func sheetButton(
        _ title: String, color: Color, outlined: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title).font(Theme.text(15, .semibold)).foregroundStyle(color)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(outlined ? Theme.surface : Theme.ground, in: .rect(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(outlined ? Theme.line : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
