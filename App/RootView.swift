import QawwamCore
import SwiftUI
import WidgetKit

/// Onboarding on the first launch, then the tab bar: today, farm, profile.
struct RootView: View {
    let store: TodayStore
    @Environment(\.scenePhase) private var scenePhase
    private let minute = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if Self.showsWidgetGallery {
                WidgetGallery(store: store)
            } else if store.isOnboarded {
                tabs
            } else {
                OnboardingView(store: store)
            }
        }
        .onReceive(minute) { _ in store.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refresh() }
        }
        // The widgets read the same log and city, so redraw them on every change.
        .onChange(of: store.log) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: store.city) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: store.isOnboarded) { WidgetCenter.shared.reloadAllTimelines() }
    }

    /// `-QawwamWidgets YES` opens the widget gallery instead, for the UI tests' screenshots. Debug builds only.
    private static var showsWidgetGallery: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "QawwamWidgets")
        #else
            false
        #endif
    }

    private var tabs: some View {
        let words = store.words
        return TabView {
            TodayView(store: store)
                .tabItem { Label(words.today, systemImage: "checkmark.circle") }
            FarmView(store: store)
                .tabItem { Label(words.farm, systemImage: "leaf") }
            ProfileView(store: store)
                .tabItem { Label(words.profile, systemImage: "person") }
        }
        .tint(Theme.palm)
    }
}
