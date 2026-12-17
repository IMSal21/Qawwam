import FalahCore
import SwiftUI

/// The selected day: its dates, how its palm is doing, its five prayers, and on today the pray button.
struct DayCardView: View {
    let card: FarmScreenState.DayCard
    let store: TodayStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(card.hijriText).font(Theme.heading(19))
                if card.isToday {
                    Text(card.todayText)
                        .font(Theme.text(12, .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 1)
                        .background(Theme.palm, in: .capsule)
                }
                Spacer()
                Text(card.gregorianText).font(Theme.text(12)).foregroundStyle(Theme.muted)
            }
            Text(card.statusText)
                .font(Theme.text(14, .semibold))
                .foregroundStyle(tone)
            if !card.chips.isEmpty {
                HStack(spacing: 4) {
                    ForEach(card.chips) { chip in
                        ChipView(chip: chip)
                    }
                }
            }
            if let prayer = card.prayer, let text = card.prayButtonText {
                Button {
                    store.markPrayed(prayer, inCongregation: false)
                } label: {
                    Text(text)
                        .font(Theme.text(15, .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .background(Theme.palm, in: .rect(cornerRadius: 12))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .contain)
    }

    private var tone: Color {
        switch card.state {
        case .unused, .future: Theme.muted
        case .growing, .grown: Theme.palm
        case .fruiting: Theme.fruitText
        case .wilted: Theme.wiltedText
        }
    }
}

struct ChipView: View {
    let chip: FarmScreenState.Chip

    var body: some View {
        let (background, foreground, border): (Color, Color, Color) =
            switch chip.segment {
            case .onTime: (Theme.onTimeSoft, Theme.palm, Theme.onTimeSoft)
            case .late: (Theme.lateSoft, Theme.late, Theme.lateSoft)
            case .missed: (Theme.missedSoft, Theme.wiltedText, Theme.missedSoft)
            case .due: (Theme.surface, Theme.palm, Theme.palm)
            case .upcoming: (Theme.ground, Theme.muted, Theme.ground)
            }
        Text(chip.name)
            .font(Theme.text(12, .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(background, in: .rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(border, lineWidth: 1.5))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(chip.label)
    }
}
