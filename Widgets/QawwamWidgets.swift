import QawwamCore
import SwiftUI
import WidgetKit

/// One moment of the widget: what it shows at `date`. `state` is nil until onboarding is done.
struct PrayerEntry: TimelineEntry {
    let date: Date
    let state: WidgetState?
}

/// Reads the log, city and first day the app keeps in the App Group, and works out a minute-by-minute timeline.
struct PrayerProvider: TimelineProvider {
    static let words = Words(Locale.preferredLanguages.first?.hasPrefix("en") == true ? .english : .arabic)
    private static let calculator = PrayerTimesCalculator(settings: .ummAlQura)

    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), state: Self.sample(at: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        let now = Date()
        let state = Self.load(at: now).map { WidgetState(log: $0.log, days: $0.days, words: Self.words, now: now) }
        completion(PrayerEntry(date: now, state: state ?? (context.isPreview ? Self.sample(at: now) : nil)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        guard let loaded = Self.load(at: now), let today = loaded.days.last else {
            // Not onboarded yet: the app reloads the widgets once it is.
            completion(Timeline(entries: [PrayerEntry(date: now, state: nil)], policy: .never))
            return
        }
        let dates = WidgetState.timelineDates(from: now, in: today)
        let entries = dates.map { date in
            PrayerEntry(
                date: date, state: WidgetState(log: loaded.log, days: loaded.days, words: Self.words, now: date))
        }
        completion(Timeline(entries: entries, policy: .after(dates.last ?? now.addingTimeInterval(900))))
    }

    /// The log and the prayer days from the user's first day to today, or nil before onboarding.
    static func load(at now: Date) -> (log: PrayerLog, days: [PrayerDay])? {
        guard let defaults = UserDefaults(suiteName: SharedStorage.appGroup) else { return nil }
        let settings = OnboardingSettings(defaults: defaults)
        guard settings.isDone, let city = settings.city else { return nil }
        let log =
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedStorage.appGroup)
            .flatMap { try? FilePrayerLogStore(fileURL: $0.appendingPathComponent(SharedStorage.logFileName)).load() }
            ?? PrayerLog()
        let first = defaults.string(forKey: SharedStorage.firstDayKey).flatMap(DayKey.init) ?? log.firstDay
        let today = (try? calculator.prayerDay(containing: now, at: city.location, in: SharedStorage.timeZone))
        guard let today else { return nil }
        let days = calculator.days(
            from: first ?? DayKey(today), upTo: now, at: city.location, in: SharedStorage.timeZone)
        return days.isEmpty ? nil : (log, days)
    }

    /// Riyadh with nothing logged, for the widget gallery on the home screen.
    static func sample(at now: Date) -> WidgetState? {
        let days = calculator.days(
            from: DayKey(year: 2026, month: 1, day: 1), upTo: now, at: SaudiCities.riyadh.location,
            in: SharedStorage.timeZone
        ).suffix(1)
        return days.isEmpty ? nil : WidgetState(log: PrayerLog(), days: Array(days), words: words, now: now)
    }
}

/// Lays the widget out in the app's language and reading direction.
struct WidgetFace<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .environment(\.layoutDirection, PrayerProvider.words.language == .arabic ? .rightToLeft : .leftToRight)
            .environment(\.locale, Locale(identifier: PrayerProvider.words.language.rawValue))
    }
}

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "next-prayer", provider: PrayerProvider()) { entry in
            NextPrayerFace(entry: entry)
        }
        .configurationDisplayName(PrayerProvider.words.nextPrayerWidget)
        .description(PrayerProvider.words.nextPrayerWidgetHint)
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryInline])
    }
}

private struct NextPrayerFace: View {
    let entry: PrayerEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        WidgetFace {
            switch family {
            case .accessoryRectangular:
                NextPrayerRectangularView(state: entry.state, words: PrayerProvider.words)
            case .accessoryInline:
                NextPrayerInlineView(state: entry.state, words: PrayerProvider.words)
            default:
                NextPrayerSmallView(state: entry.state, words: PrayerProvider.words)
            }
        }
        .containerBackground(for: .widget) { family == .systemSmall ? Theme.ground : Color.clear }
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: PrayerProvider()) { entry in
            TodayFace(entry: entry)
        }
        .configurationDisplayName(PrayerProvider.words.todayWidget)
        .description(PrayerProvider.words.todayWidgetHint)
        .supportedFamilies([.systemMedium, .accessoryCircular])
    }
}

private struct TodayFace: View {
    let entry: PrayerEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        WidgetFace {
            switch family {
            case .accessoryCircular:
                TodayCircularView(state: entry.state, words: PrayerProvider.words)
            default:
                TodayMediumView(state: entry.state, words: PrayerProvider.words)
            }
        }
        .containerBackground(for: .widget) { family == .systemMedium ? Theme.ground : Color.clear }
    }
}

@main
struct QawwamWidgets: WidgetBundle {
    init() {
        Theme.registerFonts()
    }

    var body: some Widget {
        NextPrayerWidget()
        TodayWidget()
    }
}
