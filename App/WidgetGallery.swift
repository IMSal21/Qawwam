import FalahCore
import SwiftUI

/// Every widget at its real size (iPhone 16), so the UI tests can screenshot them. Debug builds only.
struct WidgetGallery: View {
    enum Page: String {
        case home, farm, lock
        case lockMore = "lock-more"
    }

    let store: TodayStore
    let page: Page
    /// The 3D farm picture, rendered here as the app saves it for the farm widgets.
    @State private var picture: UIImage?

    var body: some View {
        let state = store.widgetState
        let words = store.words
        VStack(spacing: 12) {
            switch page {
            case .home:
                HStack(spacing: 16) {
                    HomeTile(width: 170, height: 170) { NextPrayerSmallView(state: state, words: words) }
                    HomeTile(width: 170, height: 170, ground: .deep) { HijriDateSmallView(state: state, words: words) }
                }
                HStack(spacing: 16) {
                    HomeTile(width: 170, height: 170, ground: .sky) { PalmSmallView(state: state, words: words) }
                    HomeTile(width: 170, height: 170) { StreakSmallView(state: state, words: words) }
                }
                HomeTile(width: 364, height: 170) { TodayMediumView(state: state, words: words) }
                HomeTile(width: 364, height: 170, ground: .deep) {
                    PrayerTimesMediumView(state: state, words: words, city: words.cityName(store.city))
                }
            case .farm:
                let farm = store.farmState(selected: nil)
                HomeTile(width: 364, height: 170, ground: .sky) {
                    FarmMediumView(state: farm, widget: state, picture: picture, words: words)
                }
                HomeTile(width: 364, height: 382, ground: .sky) {
                    FarmLargeView(state: farm, widget: state, picture: picture, words: words)
                }
            case .lockMore:
                moreLockScreen(state: state, words: words)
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
        .environment(\.widgetPreviewNow, store.now)
        .task {
            guard page == .farm else { return }
            let farm = store.farmState(selected: nil)
            picture = await FarmPictureSaver.render(plots: farm.plots, buildings: farm.buildings)
        }
    }

    /// The second set of lock screen widgets, so each page fits the screen.
    private func moreLockScreen(state: WidgetState?, words: Words) -> some View {
        VStack(spacing: 12) {
            NextAdhanInlineView(state: state, words: words)
                .font(Theme.text(14, .medium))
            Text(verbatim: "3:20")
                .font(.system(size: 84, weight: .semibold, design: .rounded))
            HStack(spacing: 12) {
                TodayRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
                StreakRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
            }
            HStack(spacing: 12) {
                HijriDateRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
                PalmRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
            }
            HStack(spacing: 10) {
                StreakCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                SinceAdhanCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                PalmCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                AdhanTimeCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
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

    private func lockScreen(state: WidgetState?, words: Words) -> some View {
        VStack(spacing: 12) {
            NextPrayerInlineView(state: state, words: words)
                .font(Theme.text(14, .medium))
            Text(verbatim: "3:20")
                .font(.system(size: 84, weight: .semibold, design: .rounded))
            HStack(spacing: 12) {
                NextPrayerRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
                PrayerTimesRectangularView(state: state, words: words)
                    .frame(width: 166, height: 72)
            }
            HStack(spacing: 22) {
                TodayCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                HijriDateCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
                NextAdhanCircularView(state: state, words: words)
                    .frame(width: 72, height: 72)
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
    var ground: Ground = .cream
    @ViewBuilder let content: Content

    enum Ground { case cream, deep, sky }

    var body: some View {
        content
            .padding(16)
            .frame(width: width, height: height)
            .background {
                switch ground {
                case .cream: RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.ground)
                case .deep: RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.deep)
                case .sky: RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.farmSky)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
    }
}
