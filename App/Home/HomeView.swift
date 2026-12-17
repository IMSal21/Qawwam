import FalahCore
import SwiftUI

/// The main screen: the sky and the 3D farm on top, then the action card, this week, and the five prayers.
/// Logging a prayer grows today's palm in the farm above it.
struct HomeView: View {
    let store: TodayStore
    @State private var selectedDay: DayKey?
    @State private var sheet: SheetItem?
    @State private var celebration: Celebration?
    @State private var celebrationTask: Task<Void, Never>?

    var body: some View {
        let today = store.state
        let home = store.homeState
        let words = store.words
        ScrollView {
            VStack(spacing: 0) {
                hero(today: today, home: home, words: words)
                VStack(spacing: 10) {
                    ActionCardView(action: home.action, ring: today.ring, stage: home.todayStage, words: words) {
                        prayer in log(prayer, inCongregation: false)
                    }
                    // The prayers come first, so they are never under the tab bar when the screen opens.
                    PrayerStripView(rows: today.rows) { prayer in sheet = SheetItem(prayer: prayer) }
                    WeekCardView(home: home, words: words)
                }
                .padding(.horizontal, 16)
                .padding(.top, -30)
                // Room for the floating tab bar, which sits over the content.
                .padding(.bottom, 110)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .sheet(item: $sheet) { item in
            if let row = today.rows.first(where: { $0.prayer == item.prayer }) {
                PrayerSheet(row: row, words: words, store: store) { inCongregation in
                    sheet = nil
                    log(item.prayer, inCongregation: inCongregation)
                }
                .presentationDetents([.height(row.actions.contains(.pray) ? 250 : 330)])
            }
        }
    }

    // MARK: Hero

    private func hero(today: TodayState, home: HomeState, words: Words) -> some View {
        let farm = store.farmState(selected: selectedDay)
        let ink = SkyView.ink(home.sky)
        return ZStack(alignment: .top) {
            // Only the sky is clipped to the rounded bottom. Clipping the whole hero would mask the 3D farm,
            // which then had to be drawn off screen on every frame.
            SkyView(sky: home.sky)
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))

            VStack(spacing: 0) {
                header(today, ink: ink)
                    .padding(.top, 58)
                    .padding(.horizontal, 20)
                SkyArcView(stops: home.stops, sunPosition: home.sunPosition, sky: home.sky)
                    .frame(height: 74)
                    .padding(.top, 2)
                HomeFarmView(
                    plots: farm.plots, buildings: farm.buildings, selected: farm.selected.day,
                    dimmed: home.sky == .night
                ) { day in
                    selectedDay = day
                }
                .frame(height: 220)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(farm.sceneLabel)
                .accessibilityIdentifier("home-farm")
            }

            HStack {
                farmChip {
                    Text("\(farm.palmsText) · ").foregroundStyle(Theme.ink)
                    Text(farm.fruitText).foregroundStyle(Theme.fruitText)
                }
                Spacer()
                farmChip { Text(words.swipeHint).foregroundStyle(Theme.muted) }
            }
            .padding(.horizontal, 14)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 42)

            if let celebration {
                CelebrationView(celebration: celebration)
                    .padding(.top, 232)
                    .transition(.opacity)
            }

            if selectedDay != nil {
                Color.black.opacity(0.001)
                    .onTapGesture { selectedDay = nil }
                    .accessibilityHidden(true)
                DayCardView(card: farm.selected, store: store)
                    .shadow(color: Theme.ink.opacity(0.2), radius: 14, y: 6)
                    .padding(.horizontal, 20)
                    .padding(.top, 150)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .accessibilityAddTraits(.isModal)
            }
        }
        .frame(height: 428)
        .animation(.easeOut(duration: 0.25), value: selectedDay)
    }

    private func header(_ state: TodayState, ink: Color) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text(state.title).font(Theme.heading(30)).accessibilityAddTraits(.isHeader)
                Text(state.dateLine).font(Theme.text(15, .semibold))
                Text(state.gregorianLine).font(Theme.text(12)).opacity(0.8)
            }
            .foregroundStyle(ink)
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(Theme.dates).font(.system(size: 13))
                Text(state.streakText).font(Theme.text(15, .bold))
            }
            .foregroundStyle(Theme.goldText)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.white.opacity(0.75), in: .capsule)
        }
    }

    private func farmChip(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 0) { content() }
            .font(Theme.text(12, .semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.white.opacity(0.88), in: .rect(cornerRadius: 12))
    }

    // MARK: Logging

    /// Logs `prayer` and shows what grew, for a couple of seconds. The farm grows the palm itself.
    private func log(_ prayer: Prayer, inCongregation: Bool) {
        let points = store.homeState.action.prayer == prayer ? store.homeState.action.points : nil
        store.markPrayed(prayer, inCongregation: inCongregation)
        let stage = store.homeState.todayStage
        selectedDay = nil
        celebrationTask?.cancel()
        withAnimation(.easeOut(duration: 0.25)) {
            celebration = Celebration(text: store.words.palmGrew(stage: stage), points: points)
        }
        celebrationTask = Task {
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { celebration = nil }
        }
    }
}

/// The farm on the main screen. It keeps the camera itself, so turning the farm redraws only the farm and not
/// the whole main screen on every frame of the drag.
private struct HomeFarmView: View {
    let plots: [Plot]
    let buildings: [Building]
    let selected: DayKey
    let dimmed: Bool
    let onSelect: (DayKey) -> Void

    /// A little closer than the farm screen's camera, since the farm sits in a shorter space here.
    static let startCamera = FarmCamera(yaw: -0.62, pitch: 0.62, zoom: 1.12)
    @State private var camera = HomeFarmView.startCamera

    var body: some View {
        FarmSceneView(
            plots: plots, buildings: buildings, selected: selected, camera: $camera, turnOnly: true,
            dimmed: dimmed, onSelect: onSelect
        )
        .onTapGesture(count: 2) { withAnimation(.easeOut(duration: 0.3)) { camera = Self.startCamera } }
    }
}

/// Which prayer's sheet is open.
struct SheetItem: Identifiable {
    let prayer: Prayer
    var id: Prayer { prayer }
}

/// The message after logging a prayer.
struct Celebration: Equatable {
    let text: String
    let points: Int?
}

private struct CelebrationView: View {
    let celebration: Celebration
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var risen = false

    var body: some View {
        VStack(spacing: 8) {
            if let points = celebration.points {
                Text("+\(points)")
                    .font(Theme.heading(20))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 2)
                    .background(Theme.gold, in: .capsule)
                    .offset(y: reduceMotion ? 0 : (risen ? -16 : 6))
                    .environment(\.layoutDirection, .leftToRight)
            }
            Text(celebration.text)
                .font(Theme.text(15, .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Theme.ink.opacity(0.9), in: .capsule)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.2)) { risen = true }
        }
    }
}
