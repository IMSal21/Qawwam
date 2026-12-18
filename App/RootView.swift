import FalahCore
import SwiftUI
import WidgetKit

/// Onboarding on the first launch, then the tab bar: the main screen (today and the farm) and the profile.
struct RootView: View {
    let store: TodayStore
    @Environment(\.scenePhase) private var scenePhase
    private let minute = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if let gallery = Self.widgetGallery {
                WidgetGallery(store: store, page: gallery)
            } else if store.isOnboarded {
                tabs
            } else {
                OnboardingView(store: store)
            }
        }
        .onReceive(minute) { _ in store.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.reloadLog()
                store.refresh()
                // Tops the Fajr alarms up to two weeks ahead each time the app opens.
                if Self.widgetGallery == nil { Task { await store.rescheduleFajrAlarm() } }
            }
        }
        // A new city, a new day or Fajr logged moves the alarms or the «صلّيت الفجر؟» follow-up.
        .task(id: store.fajrAlarmSignature) {
            guard Self.widgetGallery == nil else { return }
            await store.rescheduleFajrAlarm()
        }
        // The widgets read the same log and city, so redraw them on every change.
        .onChange(of: store.log) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: store.city) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: store.isOnboarded) { WidgetCenter.shared.reloadAllTimelines() }
        // The farm widgets show a picture of the 3D farm; save a new one whenever the farm changes.
        .task(id: farmSignature) {
            guard store.isOnboarded, Self.widgetGallery == nil else { return }
            let farm = store.farmState(selected: nil)
            await FarmPictureSaver.save(plots: farm.plots, buildings: farm.buildings)
        }
    }

    /// What the farm looks like now: changes when a prayer is logged or a new day starts.
    private var farmSignature: String {
        guard store.isOnboarded else { return "" }
        let farm = store.farmState(selected: nil)
        return FarmScene.signature(farm.plots, farm.buildings)
    }

    /// `-FalahWidgets home` or `lock` opens a widget gallery instead, for the UI tests' screenshots.
    /// Debug builds only.
    private static var widgetGallery: WidgetGallery.Page? {
        #if DEBUG
            UserDefaults.standard.string(forKey: "FalahWidgets").flatMap(WidgetGallery.Page.init)
        #else
            nil
        #endif
    }

    private var tabs: some View {
        let words = store.words
        return TabView {
            HomeView(store: store)
                .tabItem { Label(words.today, systemImage: "checkmark.circle") }
            ProfileView(store: store)
                .tabItem { Label(words.profile, systemImage: "person") }
        }
        .tint(Theme.palm)
    }
}
