import FalahCore
import SwiftUI

/// The main screen: the sky and the 3D farm on top, then the action card, this week, and the five prayers.
/// Logging a prayer grows today's palm in the farm above it.
struct HomeView: View {
    let store: TodayStore
    @State private var selectedDay: DayKey?
    /// The day on the prayer-times card; nil is the open prayer day.
    @State private var stripDay: DayKey?
    /// Where the header ends, so an open palm's card sits just under it.
    @State private var headerBottom: CGFloat = 150
    /// The screen's height, and the cards' heights, so the hero shrinks on a shorter phone and the cards still
    /// clear the tab bar.
    @State private var screenHeight: CGFloat = 874
    @State private var cardsHeight: CGFloat = 0
    @State private var actionAndPrayersHeight: CGFloat = 0
    @State private var sheet: SheetItem?
    @State private var celebration: Celebration?
    @State private var celebrationTask: Task<Void, Never>?
    /// True while the page scrolls or the farm is out of view. The 3D farm then shows a still picture of
    /// itself, because RealityKit's work on every frame left scrolling too little time and it stuttered.
    @State private var scrolling = false
    @State private var farmInView = true

    /// The most the hero grows while a palm is open. The header stays and the day card sits under it, so the
    /// hero grows to keep room for the palm below the card.
    static let openGrowth: CGFloat = 150
    /// The most the hero takes: on a tall phone it uses all the room the cards leave above the tab bar, so the
    /// farm is as big as it can be (Meshari, 2026-12-19). A shorter phone gets less.
    static let tallestHero: CGFloat = 560
    static let shortestHero: CGFloat = 300
    /// How far the cards overlap the hero.
    static let cardsOverlap: CGFloat = 30
    /// From the screen's bottom edge to a little above the floating tab bar.
    static let tabBarRoom: CGFloat = 100
    /// The gap the camera leaves between the farm and the action card, so its front corner is never hidden.
    static let farmGap: CGFloat = 4
    /// The farm view's bottom that the camera leaves empty: the part behind the action card, and the gap.
    static let farmBottomInset: CGFloat = cardsOverlap + farmGap

    /// As tall as it can be while the whole week card, "الفناء بعد" line included, clears the tab bar.
    private var heroHeight: CGFloat {
        guard cardsHeight > 0 else { return Self.tallestHero }
        let room = screenHeight - Self.tabBarRoom - (cardsHeight - Self.cardsOverlap)
        return min(max(room, Self.shortestHero), Self.tallestHero)
    }

    /// With a palm open, as tall as it can be while the prayer row's times clear the tab bar.
    private var openHeroHeight: CGFloat {
        guard actionAndPrayersHeight > 0 else { return heroHeight + Self.openGrowth }
        let room = screenHeight - Self.tabBarRoom - (actionAndPrayersHeight - Self.cardsOverlap)
        return min(max(room, heroHeight), heroHeight + Self.openGrowth)
    }
    /// The little the camera leaves clear at the farm's top, under the header.
    static let farmTopInset: CGFloat = 2

    /// With a palm open: from under the header down to the hero's bottom, in the taller hero.
    private var openFarmHeight: CGFloat {
        max(openHeroHeight - (headerBottom + 2), 160 + Self.farmBottomInset)
    }

    /// From under the header down to the hero's bottom, behind the action card's top. The camera keeps the
    /// farm above the card, with a small gap.
    private var restingFarmHeight: CGFloat {
        max(heroHeight - (headerBottom + 2), 120 + Self.farmBottomInset)
    }

    var body: some View {
        let today = store.state
        let home = store.homeState
        let words = store.words
        ScrollView {
            VStack(spacing: 0) {
                hero(today: today, home: home, words: words)
                VStack(spacing: 10) {
                    VStack(spacing: 10) {
                        ActionCardView(
                            action: home.action, clock: home.adhanClock, ring: today.ring, stage: home.todayStage,
                            words: words
                        ) {
                            prayer in log(prayer, inCongregation: false)
                        }
                        // The prayers come first, so they are never under the tab bar when the screen opens.
                        if let strip = store.dayStrip(for: stripDay) {
                            PrayerStripView(strip: strip) { prayer in
                                sheet = SheetItem(prayer: prayer)
                            } onMove: { step in
                                let next = strip.day.adding(days: step)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    stripDay = store.dayStrip(for: nil)?.day == next ? nil : next
                                }
                            }
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { actionAndPrayersHeight = $0 }
                    WeekCardView(home: home, words: words)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardsHeight = $0 }
                .padding(.horizontal, 16)
                .padding(.top, -Self.cardsOverlap)
                // Room for the floating tab bar, which sits over the content.
                .padding(.bottom, 110)
            }
        }
        .onScrollPhaseChange { _, phase in scrolling = phase != .idle }
        .ignoresSafeArea(edges: .top)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY + $0.safeAreaInsets.bottom } action: {
            screenHeight = $0
        }
        .task { await focusForScreenshot() }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .sheet(item: $sheet) { item in
            if let row = today.rows.first(where: { $0.prayer == item.prayer }) {
                PrayerSheet(row: row, words: words, store: store) {
                    sheet = nil
                    log(item.prayer, inCongregation: false)
                }
                .presentationDetents([.height(row.actions.contains(.pray) ? 190 : 270)])
            }
        }
    }

    // MARK: Hero

    private func hero(today: TodayState, home: HomeState, words: Words) -> some View {
        let farm = store.farmState(selected: selectedDay)
        let ink = SkyView.ink(home.sky)
        return ZStack(alignment: .top) {
            SkyView(sky: home.sky)

            // Behind the farm, so at midday the sun sits over the island's back, and hidden while a palm is open.
            // In the header's empty corner beside the dates, so it never sits behind the palms.
            HStack {
                Spacer()
                SunView(sunPosition: home.sunPosition, sky: home.sky)
                    .frame(width: SunView.width, height: SunView.height)
            }
            .padding(.horizontal, 14)
            .padding(.top, max(headerBottom - SunView.height, 0))

            VStack(spacing: 0) {
                header(today, farm: farm, ink: ink)
                    .padding(.top, 58)
                    .padding(.horizontal, 20)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("hero")).maxY } action: {
                        headerBottom = $0
                    }
                HomeFarmView(
                    plots: farm.plots, buildings: farm.buildings, selected: farm.selected.day, focus: selectedDay,
                    topInset: Self.farmTopInset, bottomInset: Self.farmBottomInset, dimmed: home.sky == .night,
                    frozen: scrolling || !farmInView
                ) { day in
                    selectedDay = day
                }
                // The farm fills the hero from under the header down behind the action card's top. With a palm open
                // the hero grows, and the farm with it, so the palm has room under the day card.
                .frame(height: selectedDay == nil ? restingFarmHeight : openFarmHeight)
                .padding(.top, 2)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(farm.sceneLabel)
                .accessibilityHint(words.swipeHint)
                .accessibilityIdentifier("home-farm")
            }


            if let celebration {
                CelebrationView(celebration: celebration)
                    .padding(.top, 232)
                    .transition(.opacity)
            }

            if selectedDay != nil {
                Color.black.opacity(0.001)
                    .onTapGesture { selectedDay = nil }
                    .accessibilityHidden(true)
                DayCardView(card: farm.selected)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("day-card")
                    .shadow(color: Theme.ink.opacity(0.2), radius: 14, y: 6)
                    .padding(.horizontal, 20)
                    // Under the header, which stays in view (Meshari, 2026-12-18), and over where the arc was.
                    .padding(.top, headerBottom + 20)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .accessibilityAddTraits(.isModal)
            }
        }
        // Top-aligned, so the header never moves: a centred frame would shift everything if the content ran
        // taller than the hero.
        .frame(height: selectedDay == nil ? heroHeight : openHeroHeight, alignment: .top)
        .onScrollVisibilityChange(threshold: 0.02) { farmInView = $0 }
        .coordinateSpace(.named("hero"))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
        .animation(.easeOut(duration: 0.3).delay(selectedDay == nil ? 0 : 0.25), value: selectedDay)
    }

    private func header(_ state: TodayState, farm: FarmScreenState, ink: Color) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text(state.title).font(Theme.heading(30)).accessibilityAddTraits(.isHeader)
                Text(state.dateLine).font(Theme.text(15, .semibold))
                Text(state.gregorianLine).font(Theme.text(12)).opacity(0.8)
                // The farm's count lives here, so nothing sits over the farm itself.
                // Three pieces, so the dot sits between them in either direction.
                HStack(spacing: 4) {
                    Text(farm.palmsText)
                    Text(verbatim: "·")
                    Text(farm.fruitText)
                }
                .font(Theme.text(12, .semibold))
                .padding(.top, 2)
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

    /// `-FalahFocus today` flies to today's palm after the farm has drawn, for the UI tests' screenshots.
    /// Debug builds only.
    private func focusForScreenshot() async {
        #if DEBUG
            guard UserDefaults.standard.string(forKey: "FalahFocus") == "today" else { return }
            try? await Task.sleep(for: .seconds(2))
            selectedDay = store.farmState(selected: nil).selected.day
        #endif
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
    let focus: DayKey?
    let topInset: CGFloat
    let bottomInset: CGFloat
    let dimmed: Bool
    let frozen: Bool
    let onSelect: (DayKey) -> Void

    /// A little closer than the farm screen's camera, since the farm sits in a shorter space here.
    static let startCamera = FarmCamera(yaw: -0.62, pitch: 0.55, zoom: 1.12)
    @State private var camera = HomeFarmView.startCamera

    var body: some View {
        FarmSceneView(
            plots: plots, buildings: buildings, selected: selected, camera: $camera, turnOnly: true, focus: focus,
            fitsFarm: true, topInset: topInset, bottomInset: bottomInset, dimmed: dimmed, frozen: frozen, onSelect: onSelect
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
                Text(verbatim: "+\(points)")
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
