import QawwamCore
import SwiftUI

/// Every widget at its real size on one screen, so the UI tests can screenshot them. Debug builds only.
struct WidgetGallery: View {
    let store: TodayStore

    var body: some View {
        let state = store.widgetState
        let words = store.words
        ScrollView {
            VStack(spacing: 18) {
                HStack(spacing: 16) {
                    HomeTile(width: 158) { NextPrayerSmallView(state: state, words: words) }
                    HomeTile(width: 158) { NextPrayerSmallView(state: nil, words: words) }
                }
                HomeTile(width: 338) { TodayMediumView(state: state, words: words) }
                VStack(spacing: 14) {
                    NextPrayerInlineView(state: state, words: words)
                        .font(Theme.text(14, .medium))
                    HStack(spacing: 14) {
                        TodayCircularView(state: state, words: words)
                            .frame(width: 72, height: 72)
                        NextPrayerRectangularView(state: state, words: words)
                            .frame(width: 172, height: 72)
                    }
                }
                .foregroundStyle(.white)
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(colors: [Theme.ink, Theme.palm], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 24))
                .environment(\.colorScheme, .dark)
                .accessibilityIdentifier("lock-screen")
            }
            .padding(20)
        }
        .background(Color(hex: 0xC9D6CF))
    }
}

/// A home-screen widget's rounded tile.
private struct HomeTile<Content: View>: View {
    let width: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(width: width, height: 158)
            .background(Theme.ground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
    }
}
