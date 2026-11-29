import QawwamCore
import SwiftUI

/// Every widget at its real size (iPhone 16), so the UI tests can screenshot them. Debug builds only.
struct WidgetGallery: View {
    enum Page: String {
        case home, lock
    }

    let store: TodayStore
    let page: Page

    var body: some View {
        let state = store.widgetState
        let words = store.words
        VStack(spacing: 12) {
            switch page {
            case .home:
                HStack(spacing: 16) {
                    HomeTile(width: 170, height: 170) { NextPrayerSmallView(state: state, words: words) }
                    Spacer(minLength: 0)
                }
                HomeTile(width: 364, height: 170) { TodayMediumView(state: state, words: words) }
                HomeTile(width: 364, height: 382) {
                    FarmLargeView(state: store.farmState(selected: nil), widget: state, words: words)
                }
            case .lock:
                lockScreen(state: state, words: words)
                HStack(spacing: 16) {
                    HomeTile(width: 170, height: 170) { NextPrayerSmallView(state: nil, words: words) }
                    Spacer(minLength: 0)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0xC9D6CF))
    }

    private func lockScreen(state: WidgetState?, words: Words) -> some View {
        VStack(spacing: 14) {
            NextPrayerInlineView(state: state, words: words)
                .font(Theme.text(14, .medium))
            Text(verbatim: "3:20")
                .font(.system(size: 84, weight: .semibold, design: .rounded))
            HStack(spacing: 14) {
                TodayCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                NextPrayerRectangularView(state: state, words: words)
                    .frame(width: 172, height: 72)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Theme.ink, Theme.palm], startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 28))
        .environment(\.colorScheme, .dark)
    }
}

/// A home-screen widget's rounded tile.
private struct HomeTile<Content: View>: View {
    let width: CGFloat
    let height: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(width: width, height: height)
            .background(Theme.ground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
    }
}
