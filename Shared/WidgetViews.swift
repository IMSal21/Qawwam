import AppIntents
import FalahCore
import SwiftUI
import WidgetKit

/// The widgets' faces. Compiled into the widget extension and into the app, which shows them in a debug
/// gallery for the pull request screenshots. `state` is nil until onboarding is done.
///
/// Every widget shows the date: the Umm al-Qura date first, the Gregorian beside it. No widget counts down
/// in a long sentence. Instead a bar runs from the last adhan to the next with, under each end, how long since one
/// and how long until the other, large and in full (Meshari, 2026-12-17/18).

// MARK: - Small

/// Small: the date, today's ring, the prayer that's in or next, both adhans, and the Prayed button.
struct NextPrayerSmallView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(state.hijriDate).font(Theme.text(12, .bold)).foregroundStyle(Theme.ink)
                        Text(verbatim: "\(state.weekday) · \(state.gregorianShort)")
                            .font(Theme.text(11, .medium)).foregroundStyle(Theme.muted)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 2)
                    MiniRing(state: state)
                }
                Spacer(minLength: 4)
                Headline(state: state, size: state.prayer == nil ? 20 : 17)
                AdhanSpan(state: state, figure: state.prayer == nil ? 21 : 15).padding(.top, 3)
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

/// Small, deep green: the Hijri date large, the Gregorian under it, and the next adhan.
struct HijriDateSmallView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                Text(state.weekday)
                    .font(Theme.text(12, .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Text(state.hijriDay)
                    .font(Theme.heading(42))
                    .foregroundStyle(.white)
                    .padding(.top, -4)
                Text(state.hijriMonth)
                    .font(Theme.heading(18))
                    .foregroundStyle(Theme.goldSoft)
                    .padding(.top, -6)
                Text(verbatim: "\(state.hijriYear) · \(state.gregorianShort)")
                    .font(Theme.text(11, .medium))
                    .foregroundStyle(.white.opacity(0.7))
                Spacer(minLength: 4)
                // Caption over the timer: side by side, "باقي على المغرب" was cut off.
                VStack(alignment: .leading, spacing: -2) {
                    Text(state.untilCaption)
                        .font(Theme.text(11, .medium))
                        .foregroundStyle(.white.opacity(0.8))
                    LiveTimer(until: state.nextAdhanAt)
                        .font(Theme.text(15, .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(alignment: .topTrailing) { StarPattern().offset(x: 34, y: -34) }
            .accessibilityElement(children: .combine)
        } else {
            NotReadyView(words: words, onDark: true)
        }
    }
}

/// Small: today's palm at its stage, a bar of the five prayers, and what makes it grow next.
struct PalmSmallView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                DateRow(state: state)
                HStack(spacing: 8) {
                    TodayPalmArt(stage: state.palmStage)
                        .frame(width: 74, height: 74)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(words.todaysPalm).font(Theme.heading(16)).foregroundStyle(Theme.ink)
                        Text(state.palmStageName).font(Theme.text(12, .semibold)).foregroundStyle(Theme.palm)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .frame(maxHeight: .infinity)
                PrayerBar(segments: state.ring, height: 6)
                Text(state.palmNudge)
                    .font(Theme.text(11, .semibold))
                    .foregroundStyle(Theme.goldText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 5)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        } else {
            NotReadyView(words: words)
        }
    }
}

/// Small: the streak and the last seven days as five dots each.
struct StreakSmallView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                DateRow(state: state)
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill").font(.system(size: 18)).foregroundStyle(Theme.gold)
                    Text(state.streakText).font(Theme.heading(24)).foregroundStyle(Theme.goldText)
                }
                .padding(.top, 6)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(state.streakLabel) \(state.streakText)")
                Text(state.streakHint).font(Theme.text(11)).foregroundStyle(Theme.muted)
                Spacer(minLength: 4)
                WeekDots(week: state.week, dot: 7)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            NotReadyView(words: words)
        }
    }
}

// MARK: - Medium

/// Medium: the full date, the prayer that's in or next with the button, beside the five prayers.
struct TodayMediumView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(spacing: 8) {
                FullDateRow(state: state)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 6) {
                            MiniRing(state: state)
                            Text(state.ofFiveText)
                                .font(Theme.text(12, .medium))
                                .foregroundStyle(Theme.muted)
                                .accessibilityHidden(true)
                            Spacer(minLength: 4)
                            StreakLabel(state: state)
                        }
                        Spacer(minLength: 2)
                        Headline(state: state, size: 18)
                        AdhanSpan(state: state, figure: state.prayer == nil ? 20 : 15).padding(.top, 3)
                        if let prayer = state.prayer, let text = state.prayButtonText {
                            PrayButton(prayer: prayer, text: text).padding(.top, 6)
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    Rectangle().fill(Theme.line).frame(width: 1)
                    VStack(spacing: 2) {
                        ForEach(state.slots) { slot in
                            SlotRow(slot: slot)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        } else {
            NotReadyView(words: words)
        }
    }
}

/// Medium, deep green: the date, the five adhan times as cards, and a bar with where "now" is.
struct PrayerTimesMediumView: View {
    let state: WidgetState?
    let words: Words
    let city: String?

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(state.dateLine).font(Theme.heading(17)).foregroundStyle(.white)
                    Spacer(minLength: 6)
                    Text([state.gregorianShort, city].compactMap { $0 }.joined(separator: " · "))
                        .font(Theme.text(11.5, .medium))
                        .foregroundStyle(.white.opacity(0.7))
                }
                HStack(spacing: 4) {
                    Text(state.sinceCaption).foregroundStyle(.white.opacity(0.7))
                    Text(state.sinceDuration).foregroundStyle(.white)
                    Text(verbatim: "·").foregroundStyle(.white.opacity(0.5))
                    Text(state.untilCaption).foregroundStyle(Theme.goldSoft.opacity(0.85))
                    Text(state.untilDuration).foregroundStyle(Theme.goldSoft)
                }
                .font(Theme.text(12, .semibold))
                DayBar(progress: state.dayProgress)
                    .padding(.horizontal, 6)
                    .padding(.top, 12)
                HStack(spacing: 4) {
                    ForEach(state.slots) { slot in
                        TimeCard(slot: slot)
                    }
                }
                .padding(.top, 10)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            NotReadyView(words: words, onDark: true)
        }
    }
}

/// Medium: the farm picture beside the date, the counts, today's bar and the button.
struct FarmMediumView: View {
    let state: FarmScreenState?
    let widget: WidgetState?
    let picture: UIImage?
    let words: Words

    var body: some View {
        if let state, let widget {
            HStack(spacing: 10) {
                FarmPicture(picture: picture, plots: state.plots)
                    .frame(width: 168)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(state.sceneLabel)
                VStack(alignment: .leading, spacing: 0) {
                    Text(widget.dateLine).font(Theme.text(11.5, .bold)).foregroundStyle(Theme.ink)
                    Text(widget.gregorianDate).font(Theme.text(11)).foregroundStyle(Theme.muted)
                    Text(state.title).font(Theme.heading(19)).foregroundStyle(Theme.ink).padding(.top, 4)
                    HStack(spacing: 5) {
                        FarmPill(text: state.palmsText, background: Theme.surface, foreground: Theme.ink)
                        FarmPill(text: state.fruitText, background: Theme.goldSoft, foreground: Theme.fruitText)
                    }
                    .padding(.top, 3)
                    Spacer(minLength: 4)
                    PrayerBar(segments: widget.ring, height: 5).padding(.bottom, 6)
                    if let prayer = widget.prayer, let text = widget.prayButtonText {
                        PrayButton(prayer: prayer, text: text)
                    } else {
                        Text(widget.palmNudge).font(Theme.text(11.5, .semibold)).foregroundStyle(Theme.goldText)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        } else {
            NotReadyView(words: words)
        }
    }
}

// MARK: - Large

/// Large: the farm, the date, the counts, today's stage, the five prayers and the button.
struct FarmLargeView: View {
    let state: FarmScreenState?
    let widget: WidgetState?
    let picture: UIImage?
    let words: Words

    var body: some View {
        if let state, let widget {
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(state.title).font(Theme.heading(22)).foregroundStyle(Theme.ink)
                        Text(widget.fullDateLine).font(Theme.text(12, .bold)).foregroundStyle(Theme.ink)
                        Text(widget.gregorianDate).font(Theme.text(11)).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 5) {
                            FarmPill(text: state.palmsText, background: Theme.surface, foreground: Theme.ink)
                            FarmPill(text: state.fruitText, background: Theme.goldSoft, foreground: Theme.fruitText)
                        }
                        StreakLabel(state: widget)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                FarmPicture(picture: picture, plots: state.plots)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(state.sceneLabel)
                VStack(spacing: 8) {
                    HStack {
                        Text(state.selected.statusText)
                            .font(Theme.text(12.5, .bold))
                            .foregroundStyle(Theme.palm)
                        Spacer(minLength: 6)
                        HStack(spacing: 4) {
                            Text(widget.untilCaption).font(Theme.text(11, .medium))
                            Text(widget.untilDuration).font(Theme.text(13, .bold))
                        }
                        .foregroundStyle(Theme.goldText)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    HStack(spacing: 5) {
                        ForEach(widget.slots) { slot in
                            PrayerChip(slot: slot)
                        }
                    }
                    if let prayer = widget.prayer, let text = widget.prayButtonText {
                        PrayButton(prayer: prayer, text: text)
                    }
                }
                .padding(10)
                .background(Theme.ground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        } else {
            NotReadyView(words: words)
        }
    }
}

// MARK: - Lock screen

/// Lock screen rectangle: two columns, the last adhan and the next, each with its name, its time and a live timer
/// (how long since one, how long until the other). No date: the timers get the room.
struct NextPrayerRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    AdhanColumn(name: state.previousAdhanName, time: state.previousAdhanTime, label: words.elapsed) {
                        LiveTimer(since: state.previousAdhanAt)
                    }
                    .opacity(0.85)
                    AdhanColumn(name: state.nextAdhanName, time: state.nextAdhanTime, label: words.remaining) {
                        LiveTimer(until: state.nextAdhanAt)
                    }
                    .widgetAccentable()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One column of the lock screen rectangle: "العشاء", "6:38 م", then "مضى 1:14:31" or "باقي 1:43:29", so it is
/// clear which timer counts up and which counts down.
private struct AdhanColumn<Timer: View>: View {
    let name: String
    let time: String
    let label: String
    @ViewBuilder let timer: Timer

    var body: some View {
        VStack(alignment: .leading, spacing: -4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(label).font(Theme.text(12, .semibold))
                Text(name).font(Theme.text(13, .bold))
                Text(time).font(Theme.text(11.5, .medium)).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            timer
                .font(Theme.text(26, .bold).monospacedDigit())
                .multilineTextAlignment(.leading)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A timer WidgetKit keeps ticking by itself: up from a past adhan, or down to the next one.
private struct LiveTimer: View {
    private let since: Date?
    private let until: Date?

    init(since: Date) {
        self.since = since
        until = nil
    }

    init(until: Date) {
        since = nil
        self.until = until
    }

    @Environment(\.widgetPreviewNow) private var previewNow

    var body: some View {
        Self.text(since: since, until: until, previewNow: previewNow).monospacedDigit()
    }

    /// The timer as a `Text`, so the inline widget can join it to words.
    static func text(since: Date? = nil, until: Date? = nil, previewNow: Date?) -> Text {
        if let previewNow {
            // The debug gallery runs at a fixed moment, which the system's timers don't know about.
            let seconds = Int(abs((since ?? until ?? previewNow).timeIntervalSince(previewNow)))
            return Text(verbatim: String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60))
        } else if let since {
            return Text(since, style: .timer)
        } else if let until {
            return Text(timerInterval: Date()...max(until, Date()), countsDown: true)
        }
        return Text(verbatim: "")
    }
}

/// Lock screen rectangle: the five adhan times, the one in now underlined.
struct PrayerTimesRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 0) {
                let marked = state.slots.first { $0.segment == .due }?.prayer
                    ?? state.slots.first { $0.segment == .upcoming }?.prayer
                HStack(spacing: 4) {
                    ForEach(state.slots) { slot in
                        let now = slot.prayer == marked
                        VStack(spacing: 0) {
                            Text(slot.name).font(Theme.text(12, .bold))
                            Text(slot.shortTime).font(Theme.text(13, .semibold).monospacedDigit())
                            Capsule().frame(height: 2).opacity(now ? 1 : 0).padding(.horizontal, 4)
                        }
                        .opacity(now ? 1 : 0.7)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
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
                    .font(Theme.text(26, .bold))
                    .accessibilityLabel(state.ringLabel)
            } else {
                Image(systemName: "moon.stars")
                    .font(.system(size: 20))
                    .accessibilityLabel(words.openToStart)
            }
        }
    }
}

/// Lock screen circle: the weekday, the Hijri day and month.
struct HijriDateCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                VStack(spacing: -3) {
                    Text(state.weekday).font(Theme.text(9, .semibold)).foregroundStyle(.secondary)
                    Text(state.hijriDay).font(Theme.heading(24)).widgetAccentable()
                    Text(state.hijriMonthShort).font(Theme.text(9.5, .semibold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.weekday) \(state.hijriDate) \(state.hijriYear)")
            } else {
                Image(systemName: "moon.stars").font(.system(size: 20))
            }
        }
    }
}

/// Lock screen circle: an arc from the last adhan to the next, with the next one's name and a live countdown
/// inside. Drawn by hand: a Gauge with a timer inside showed only placeholders on the Lock Screen.
struct NextAdhanCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                AdhanArc(progress: state.adhanProgress)
                    .padding(3)
                VStack(spacing: -2) {
                    Text(state.nextAdhanName).font(Theme.text(11, .bold))
                    LiveTimer(until: state.nextAdhanAt)
                        .font(Theme.text(16, .bold).monospacedDigit())
                        .multilineTextAlignment(.center)
                    Text(state.nextAdhanTime.split(separator: " ").first.map(String.init) ?? state.nextAdhanTime)
                        .font(Theme.text(10, .medium))
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 7)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.untilCaption) \(state.untilDuration)")
            } else {
                Image(systemName: "moon.stars").font(.system(size: 20))
            }
        }
    }
}

/// A three-quarter ring, open at the bottom, filled as far as the time has gone.
private struct AdhanArc: View {
    let progress: Double
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        ZStack {
            Circle().trim(from: 0, to: 0.75)
                .stroke(.primary.opacity(0.25), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            Circle().trim(from: 0, to: 0.75 * min(max(progress, 0), 1))
                .stroke(.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .widgetAccentable()
        }
        .rotationEffect(.degrees(135))
        .scaleEffect(x: direction == .rightToLeft ? -1 : 1, y: 1)
        .accessibilityHidden(true)
    }
}

/// Lock screen line above the clock: the Hijri date and the next adhan.
struct NextPrayerInlineView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        Label(state?.inline ?? words.openToStart, systemImage: "moon.stars")
    }
}

/// Lock screen line above the clock: "باقي على المغرب 1:48:46", ticking.
struct NextAdhanInlineView: View {
    let state: WidgetState?
    let words: Words
    @Environment(\.widgetPreviewNow) private var previewNow

    var body: some View {
        if let state {
            Label {
                Text(verbatim: "\(state.untilCaption) ")
                    + LiveTimer.text(until: state.nextAdhanAt, previewNow: previewNow)
            } icon: {
                Image(systemName: "moon.stars")
            }
        } else {
            Label(words.openToStart, systemImage: "moon.stars")
        }
    }
}

/// Lock screen rectangle: how many of today's five are prayed, and a box for each, ticked once prayed.
struct TodayRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 12, weight: .semibold))
                    Text(verbatim: state.ofFiveText).font(Theme.text(13, .bold))
                }
                HStack(spacing: 4) {
                    ForEach(state.slots) { slot in
                        VStack(spacing: 1) {
                            SlotBox(segment: slot.segment)
                            Text(slot.name)
                                .font(Theme.text(11, slot.segment == .due ? .bold : .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .opacity([.upcoming, .missed].contains(slot.segment) ? 0.6 : 1)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(state.ringLabel)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One prayer's box on the lock screen: filled with a tick once prayed, outlined while due, a cross if missed.
private struct SlotBox: View {
    let segment: RingSegment

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        ZStack {
            switch segment {
            case .onTime, .late:
                shape.fill(.primary)
                Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).blendMode(.destinationOut)
            case .due:
                shape.stroke(.primary, lineWidth: 2)
            case .missed:
                shape.fill(.primary.opacity(0.25))
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
            case .upcoming:
                shape.fill(.primary.opacity(0.25))
            }
        }
        .compositingGroup()
        .frame(height: 22)
    }
}

/// Lock screen rectangle: the streak in large type over the last seven days, a dot each.
struct StreakRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").font(.system(size: 16))
                    Text(verbatim: state.streakText).font(Theme.text(19, .bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.streakLabel) \(state.streakText)")
                HStack(spacing: 0) {
                    ForEach(state.week) { day in
                        VStack(spacing: 1) {
                            DayDot(day: day)
                            Text(day.letter).font(Theme.text(10, .semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// A day of the week on the lock screen: full when all five were prayed, ringed for today, faint otherwise.
private struct DayDot: View {
    let day: WidgetState.WeekDay

    var body: some View {
        let prayed = day.segments?.filter { $0 == .onTime || $0 == .late }.count ?? 0
        ZStack {
            if day.isToday {
                Circle().stroke(.primary, lineWidth: 2)
                Circle().trim(from: 0, to: Double(prayed) / 5).fill(.primary.opacity(0.5)).rotationEffect(.degrees(-90))
            } else if prayed == 5 {
                Circle().fill(.primary)
            } else {
                Circle().fill(.primary.opacity(prayed > 0 ? 0.45 : 0.22))
            }
        }
        .frame(width: 17, height: 17)
    }
}

/// Lock screen rectangle: the Hijri date large, the weekday and year above, the Gregorian date below.
struct HijriDateRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            VStack(alignment: .leading, spacing: -2) {
                Text(verbatim: "\(state.weekday) · \(state.hijriYear)")
                    .font(Theme.text(11.5, .semibold))
                    .foregroundStyle(.secondary)
                Text(verbatim: state.hijriDate)
                    .font(Theme.heading(25))
                    .widgetAccentable()
                Text(verbatim: state.gregorianDate)
                    .font(Theme.text(11.5, .semibold))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Lock screen rectangle: today's palm, its stage as five bars, and what grows it next.
struct PalmRectangularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        if let state {
            HStack(spacing: 9) {
                ZStack {
                    AccessoryWidgetBackground().clipShape(Circle())
                    Image(systemName: "leaf.fill").font(.system(size: 24, weight: .semibold))
                }
                .frame(width: 50, height: 50)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: state.palmStageText).font(Theme.text(16, .bold))
                    HStack(spacing: 3) {
                        ForEach(0..<5, id: \.self) { index in
                            Capsule().fill(.primary.opacity(index < state.palmStage ? 1 : 0.25)).frame(height: 5)
                        }
                    }
                    Text(verbatim: state.palmNudge).font(Theme.text(11, .semibold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(words.todaysPalm), \(state.palmStageText). \(state.palmNudge)")
        } else {
            Text(words.openToStart)
                .font(Theme.text(14, .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Lock screen circle: a flame and the streak's number.
struct StreakCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                VStack(spacing: -3) {
                    Image(systemName: "flame.fill").font(.system(size: 15))
                    Text(words.number(state.streakDays)).font(Theme.text(24, .bold)).widgetAccentable()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.streakLabel) \(state.streakText)")
            } else {
                Image(systemName: "flame").font(.system(size: 20))
            }
        }
    }
}

/// Lock screen circle: a live timer counting up from the last adhan, inside the arc to the next one.
struct SinceAdhanCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                AdhanArc(progress: state.adhanProgress)
                    .padding(3)
                VStack(spacing: -2) {
                    Text(words.elapsed).font(Theme.text(10, .semibold)).foregroundStyle(.secondary)
                    LiveTimer(since: state.previousAdhanAt)
                        .font(Theme.text(16, .bold).monospacedDigit())
                        .multilineTextAlignment(.center)
                    Text(verbatim: state.previousAdhanName).font(Theme.text(11, .bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 7)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.sinceCaption) \(state.sinceDuration)")
            } else {
                Image(systemName: "moon.stars").font(.system(size: 20))
            }
        }
    }
}

/// Lock screen circle: today's palm stage, as a ring filling a fifth per prayer.
struct PalmCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                Circle().stroke(.primary.opacity(0.25), lineWidth: 4).padding(4)
                Circle().trim(from: 0, to: Double(min(state.palmStage, 5)) / 5)
                    .stroke(.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .scaleEffect(x: -1)
                    .padding(4)
                    .widgetAccentable()
                VStack(spacing: -1) {
                    Image(systemName: "leaf.fill").font(.system(size: 18, weight: .semibold))
                    Text(verbatim: state.ofFiveText).font(Theme.text(11, .bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(words.todaysPalm), \(state.palmStageText)")
            } else {
                Image(systemName: "leaf").font(.system(size: 20))
            }
        }
    }
}

/// Lock screen circle: the next prayer's name and adhan time, with no timer.
struct AdhanTimeCircularView: View {
    let state: WidgetState?
    let words: Words

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let state {
                VStack(spacing: -2) {
                    Text(words.upNext).font(Theme.text(10, .semibold)).foregroundStyle(.secondary)
                    Text(verbatim: state.nextAdhanName).font(Theme.text(15, .bold)).widgetAccentable()
                    Text(verbatim: state.nextAdhanTime.split(separator: " ").first.map(String.init) ?? state.nextAdhanTime)
                        .font(Theme.text(14, .semibold).monospacedDigit())
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 7)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(state.nextAdhanName) \(state.nextAdhanTime)")
            } else {
                Image(systemName: "moon.stars").font(.system(size: 20))
            }
        }
    }
}

// MARK: - Parts

/// "الثلاثاء 30 جمادى الأولى" with "10 نوفمبر" at the far side.
struct DateRow: View {
    let state: WidgetState

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(state.dateLine).font(Theme.text(11.5, .bold)).foregroundStyle(Theme.ink)
            Spacer(minLength: 2)
            Text(state.gregorianShort).font(Theme.text(11, .medium)).foregroundStyle(Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// "الثلاثاء 30 جمادى الأولى 1448 هـ" with "10 نوفمبر 2026م" at the far side.
private struct FullDateRow: View {
    let state: WidgetState

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(state.fullDateLine).font(Theme.text(12, .bold)).foregroundStyle(Theme.ink)
            Spacer(minLength: 4)
            Text(state.gregorianDate).font(Theme.text(11.5, .medium)).foregroundStyle(Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// Today's ring with the count inside.
private struct MiniRing: View {
    let state: WidgetState

    var body: some View {
        ZStack {
            RingView(segments: state.ring, lineWidth: 4)
            Text(verbatim: String(state.prayedCount))
                .font(Theme.text(12, .bold))
                .foregroundStyle(Theme.ink)
        }
        .frame(width: 30, height: 30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.ringLabel)
    }
}

private struct StreakLabel: View {
    let state: WidgetState

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill").font(.system(size: 11)).foregroundStyle(Theme.gold)
            Text(state.streakText).font(Theme.text(12, .semibold)).foregroundStyle(Theme.goldText)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(state.streakLabel) \(state.streakText)")
    }
}

/// "حان وقت العصر" or "التالي: المغرب", large.
private struct Headline: View {
    let state: WidgetState
    let size: CGFloat

    var body: some View {
        Text(state.headline)
            .font(Theme.heading(size))
            .foregroundStyle(state.isDue ? Theme.palm : Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// A bar from the last adhan to the next, filled as far as the time has gone, and under each end a caption over a
/// live timer: "مضى على العصر" / "0:34:12" and "باقي على المغرب" / "1:49:48", ticking every second. Each piece is its own text, so
/// nothing is cut or reordered in right-to-left.
private struct AdhanSpan: View {
    let state: WidgetState
    /// The figures' size: larger when the widget has room (no Prayed button).
    var figure: CGFloat = 18

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(Theme.gold).frame(width: max(proxy.size.width * state.adhanProgress, 4))
                }
            }
            .frame(height: 5)
            HStack(alignment: .top, spacing: 6) {
                VStack(alignment: .leading, spacing: -2) {
                    Text(state.sinceCaption)
                        .font(Theme.text(10.5, .medium))
                        .foregroundStyle(Theme.muted)
                    LiveTimer(since: state.previousAdhanAt)
                        .font(Theme.text(figure, .bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: -2) {
                    Text(state.untilCaption)
                        .font(Theme.text(10.5, .medium))
                        .foregroundStyle(Theme.goldText)
                    LiveTimer(until: state.nextAdhanAt)
                        .font(Theme.text(figure, .bold))
                        .foregroundStyle(Theme.goldText)
                        .multilineTextAlignment(.trailing)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(state.sinceCaption) \(state.sinceDuration)، \(state.untilCaption) \(state.untilDuration)")
    }
}

/// Five short bars, Fajr first in the reading direction, in the ring's colours.
private struct PrayerBar: View {
    let segments: [RingSegment]
    let height: CGFloat

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                Capsule()
                    .fill(segment == .due ? Theme.surface : RingView.color(segment))
                    .overlay { if segment == .due { Capsule().stroke(Theme.palm, lineWidth: 1.2) } }
                    .frame(height: height)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The last seven days, five dots each, today framed in gold.
private struct WeekDots: View {
    let week: [WidgetState.WeekDay]
    let dot: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ForEach(week) { day in
                VStack(spacing: 3) {
                    ForEach(0..<5, id: \.self) { index in
                        Circle()
                            .fill(day.segments.map { RingView.color($0[index]) } ?? Theme.upcomingSoft)
                            .frame(width: dot, height: dot)
                    }
                    Text(day.letter)
                        .font(Theme.text(10, .semibold))
                        .foregroundStyle(day.isToday ? Theme.goldText : Theme.muted)
                }
                .padding(.vertical, 3)
                .padding(.horizontal, 3)
                .background {
                    if day.isToday {
                        RoundedRectangle(cornerRadius: 8).fill(Theme.goldSoft)
                        RoundedRectangle(cornerRadius: 8).stroke(Theme.gold, lineWidth: 1.2)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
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
        .padding(.horizontal, 6)
        .padding(.vertical, 1)
        .background(slot.segment == .due ? Theme.onTimeSoft : .clear, in: RoundedRectangle(cornerRadius: 8))
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The prayer-times widget's bar: gold up to now, a white dot at now. Runs in the reading direction.
private struct DayBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            let x = proxy.size.width * progress
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.18)).frame(height: 4)
                Capsule().fill(Theme.fruitFrame).frame(width: x, height: 4)
                HStack(spacing: 0) {
                    Color.clear.frame(width: max(x - 6, 0), height: 1)
                    Circle()
                        .fill(.white)
                        .frame(width: 12, height: 12)
                        .overlay { Circle().stroke(Theme.fruitFrame.opacity(0.5), lineWidth: 3).padding(-3) }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 12)
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }
}

/// One prayer's card on the prayer-times widget, white for the one that's in now.
private struct TimeCard: View {
    let slot: WidgetState.Slot

    var body: some View {
        let isDue = slot.segment == .due
        VStack(spacing: 2) {
            StatusMark(segment: slot.segment)
            Text(slot.name).font(Theme.text(12.5, .bold))
                .foregroundStyle(isDue ? Theme.palm : .white)
            Text(slot.shortTime).font(Theme.text(11))
                .foregroundStyle(isDue ? Theme.muted : .white.opacity(0.75))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(isDue ? Color.white : .white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

private struct StatusMark: View {
    let segment: RingSegment

    var body: some View {
        Group {
            switch segment {
            case .onTime:
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(hex: 0x5FB58A))
            case .late:
                Image(systemName: "clock.fill").foregroundStyle(Theme.lateRing)
            case .missed:
                Image(systemName: "xmark.circle.fill").foregroundStyle(Color(hex: 0xE08070))
            case .due:
                Image(systemName: "circle").fontWeight(.bold).foregroundStyle(Theme.palm)
            case .upcoming:
                Image(systemName: "circle").foregroundStyle(.white.opacity(0.4))
            }
        }
        .font(.system(size: 13))
        .frame(height: 15)
    }
}

/// One prayer as a chip on the large farm widget, in its status colours.
private struct PrayerChip: View {
    let slot: WidgetState.Slot

    var body: some View {
        let (background, foreground): (Color, Color) =
            switch slot.segment {
            case .onTime: (Theme.onTimeSoft, Theme.palm)
            case .late: (Theme.lateSoft, Theme.late)
            case .missed: (Theme.missedSoft, Theme.missed)
            case .due: (Theme.surface, Theme.palm)
            case .upcoming: (Theme.upcomingSoft, Theme.muted)
            }
        Text(slot.name)
            .font(Theme.text(11.5, .semibold))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 26)
            .background(background, in: RoundedRectangle(cornerRadius: 9))
            .overlay {
                if slot.segment == .due { RoundedRectangle(cornerRadius: 9).stroke(Theme.palm, lineWidth: 1.5) }
            }
    }
}

/// The 3D farm as the app last saw it, or the flat calendar of plots until the app has saved a picture.
struct FarmPicture: View {
    let picture: UIImage?
    let plots: [Plot]

    var body: some View {
        if let picture {
            Image(uiImage: picture)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            FarmGrid(plots: plots).padding(.horizontal, 4)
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

/// Today's palm, drawn at its stage: soil, a seed, a sprout, then a palm that gets taller.
struct TodayPalmArt: View {
    let stage: Int

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            context.fill(
                Path(ellipseIn: CGRect(x: w * 0.1, y: h * 0.78, width: w * 0.8, height: h * 0.18)),
                with: .color(Color(hex: 0xA97C50)))
            context.fill(
                Path(ellipseIn: CGRect(x: w * 0.16, y: h * 0.78, width: w * 0.68, height: h * 0.11)),
                with: .color(Color(hex: 0x8B5E36)))
            let leaf = Color(hex: 0x2F7A52)
            let leafB = Color(hex: 0x3D8A5F)
            let base = CGPoint(x: w / 2, y: h * 0.82)
            switch stage {
            case 1:
                context.fill(
                    Path(ellipseIn: CGRect(x: w * 0.42, y: h * 0.74, width: w * 0.16, height: h * 0.1)),
                    with: .color(Color(hex: 0x6B4A2E)))
            case 2:
                let top = CGPoint(x: base.x, y: h * 0.56)
                var stem = Path()
                stem.move(to: base)
                stem.addLine(to: top)
                context.stroke(stem, with: .color(leafB), style: StrokeStyle(lineWidth: w * 0.04, lineCap: .round))
                Self.frond(&context, from: top, dx: -w * 0.26, dy: h * 0.04, width: w * 0.05, color: leaf)
                Self.frond(&context, from: top, dx: w * 0.26, dy: h * 0.04, width: w * 0.05, color: leafB)
                Self.frond(&context, from: top, dx: w * 0.04, dy: -h * 0.22, width: w * 0.045, color: leaf)
            case 3...:
                let heights: [Int: CGFloat] = [3: 0.3, 4: 0.42, 5: 0.52]
                let top = CGPoint(x: base.x, y: base.y - heights[min(stage, 5), default: 0.52] * h)
                var trunk = Path()
                trunk.move(to: base)
                trunk.addLine(to: top)
                context.stroke(
                    trunk, with: .color(Color(hex: 0x8A6440)), style: StrokeStyle(lineWidth: w * 0.07, lineCap: .round))
                let reach = (0.2 + CGFloat(min(stage, 5) - 3) * 0.06) * w
                for (index, dx) in [CGFloat(-1), -0.55, 0.55, 1].enumerated() {
                    Self.frond(
                        &context, from: top, dx: reach * dx, dy: abs(dx) < 1 ? -h * 0.04 : h * 0.08,
                        width: w * 0.05, color: index % 2 == 0 ? leaf : leafB)
                }
                if stage >= 5 {
                    for dx in [CGFloat(-0.07), 0, 0.07] {
                        context.fill(
                            Path(ellipseIn: CGRect(x: top.x + w * dx - w * 0.04, y: top.y + h * 0.03, width: w * 0.08, height: w * 0.08)),
                            with: .color(Theme.dates))
                    }
                }
            default:
                break
            }
        }
        .accessibilityHidden(true)
    }

    private static func frond(
        _ context: inout GraphicsContext, from start: CGPoint, dx: CGFloat, dy: CGFloat, width: CGFloat, color: Color
    ) {
        var path = Path()
        path.move(to: start)
        path.addQuadCurve(
            to: CGPoint(x: start.x + dx, y: start.y + dy),
            control: CGPoint(x: start.x + dx * 0.5, y: start.y - abs(dx) * 0.4))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

/// A faint eight-point star behind the Hijri date.
private struct StarPattern: View {
    var body: some View {
        ZStack {
            Rectangle().stroke(.white, lineWidth: 1.4).frame(width: 84, height: 84)
            Rectangle().stroke(.white, lineWidth: 1.4).frame(width: 84, height: 84).rotationEffect(.degrees(45))
            Circle().stroke(.white, lineWidth: 1.4).frame(width: 50, height: 50)
        }
        .opacity(0.1)
        .accessibilityHidden(true)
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
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(Theme.palm, in: .capsule)
        }
        .buttonStyle(.plain)
        // iOS shows the button as pending the moment it is tapped, until the widget is redrawn without it.
        .invalidatableContent()
    }
}

/// Shown until onboarding is done.
struct NotReadyView: View {
    let words: Words
    var onDark = false

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "moon.stars")
                .font(.system(size: 24))
                .foregroundStyle(onDark ? Theme.goldSoft : Theme.palm)
            Text(words.openToStart)
                .font(Theme.text(14, .semibold))
                .foregroundStyle(onDark ? .white : Theme.ink)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension EnvironmentValues {
    /// Set by the debug gallery, which shows the widgets at a fixed moment: timers then show static figures.
    @Entry var widgetPreviewNow: Date? = nil
}

extension WidgetState.Slot {
    /// "5:09" without "م", where the cards are narrow.
    var shortTime: String {
        time.split(separator: " ").first.map(String.init) ?? time
    }
}

extension Theme {
    /// The deep green of the Hijri date and prayer-times widgets.
    static let deep = LinearGradient(
        colors: [Color(hex: 0x123029), Theme.palm], startPoint: .topLeading, endPoint: .bottomTrailing)
}
