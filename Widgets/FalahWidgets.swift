import FalahCore
import SwiftUI
import UIKit
import WidgetKit

/// One moment of the widget: what it shows at `date`. `state` is nil until onboarding is done.
struct PrayerEntry: TimelineEntry {
    let date: Date
    let state: WidgetState?
    /// Only for the farm widgets.
    var farm: FarmScreenState? = nil
    /// The 3D farm as the app last saved it, for the farm widgets.
    var picture: UIImage? = nil
    /// "الرياض", for the prayer-times widget.
    var city: String? = nil
}

/// Reads the log, city and first day the app keeps in the App Group, and works out a minute-by-minute timeline.
struct PrayerProvider: TimelineProvider {
    /// The farm widget also needs the month's plots.
    var includesFarm = false
    /// The language chosen in the app, read on every update so a switch in the settings reaches the widgets.
    static var words: Words {
        Words(LanguageSetting.current(in: UserDefaults(suiteName: SharedStorage.appGroup) ?? .standard))
    }
    private static let calculator = PrayerTimesCalculator(settings: .ummAlQura)

    func placeholder(in context: Context) -> PrayerEntry {
        sampleEntry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        let now = Date()
        if let loaded = Self.load(at: now) {
            completion(entry(at: now, log: loaded.log, days: loaded.days, city: loaded.city))
        } else {
            completion(context.isPreview ? sampleEntry(at: now) : PrayerEntry(date: now, state: nil))
        }
    }

    private func entry(at date: Date, log: PrayerLog, days: [PrayerDay], city: City?, picture: UIImage? = nil)
        -> PrayerEntry
    {
        PrayerEntry(
            date: date, state: WidgetState(log: log, days: days, words: Self.words, now: date),
            farm: includesFarm
                ? FarmScreenState(log: log, days: days, words: Self.words, now: date, selected: nil) : nil,
            picture: picture, city: city.map(Self.words.cityName))
    }

    /// The farm picture the app saves in the App Group, if it has saved one.
    static func loadPicture() -> UIImage? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedStorage.appGroup)
            .map { $0.appendingPathComponent(SharedStorage.farmPictureFileName) }
            .flatMap { UIImage(contentsOfFile: $0.path) }
    }

    /// Riyadh today with nothing logged, for the widget gallery on the home screen.
    private func sampleEntry(at now: Date) -> PrayerEntry {
        let days = Self.calculator.days(
            from: DayKey(year: 2026, month: 1, day: 1), upTo: now, at: SaudiCities.riyadh.location,
            in: SharedStorage.timeZone
        ).suffix(1)
        guard !days.isEmpty else { return PrayerEntry(date: now, state: nil) }
        return entry(at: now, log: PrayerLog(), days: Array(days), city: SaudiCities.riyadh)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        guard let loaded = Self.load(at: now), let today = loaded.days.last else {
            // Not onboarded yet: the app reloads the widgets once it is.
            completion(Timeline(entries: [PrayerEntry(date: now, state: nil)], policy: .never))
            return
        }
        let dates = WidgetState.timelineDates(from: now, in: today)
        let picture = includesFarm ? Self.loadPicture() : nil
        let (log, days, words) = (loaded.log, loaded.days, Self.words)
        let city = words.cityName(loaded.city)
        // The score and the farm walk the whole history, and they only change at a phase's start (an adhan, the
        // end of a prayer's time). Working them out once per phase instead of for each of the ~60 minutes keeps
        // the reload after «صلّيت» short, so the button goes away sooner.
        var perPhase: [Int: (score: Score, farm: FarmScreenState?)] = [:]
        let entries = dates.map { date in
            let phase = WidgetState.phase(of: date, in: today)
            let worked =
                perPhase[phase]
                ?? (
                    Scoring.score(log, days: days, at: date),
                    includesFarm ? FarmScreenState(log: log, days: days, words: words, now: date, selected: nil) : nil
                )
            perPhase[phase] = worked
            return PrayerEntry(
                date: date, state: WidgetState(log: log, days: days, words: words, now: date, score: worked.score),
                farm: worked.farm, picture: picture, city: city)
        }
        completion(Timeline(entries: entries, policy: .after(dates.last ?? now.addingTimeInterval(900))))
    }

    /// The log and the prayer days from the user's first day to today, or nil before onboarding.
    static func load(at now: Date) -> (log: PrayerLog, days: [PrayerDay], city: City)? {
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
        return days.isEmpty ? nil : (log, days, city)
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

/// The home-screen background behind a widget.
enum WidgetGround {
    case cream, deep, sky
}

/// One widget kind: its name, sizes, background, and the face for each size.
@MainActor
private func falahWidget<Face: View>(
    kind: String, name: String, hint: String, families: [WidgetFamily], includesFarm: Bool = false,
    ground: WidgetGround = .cream, @ViewBuilder face: @escaping (PrayerEntry, WidgetFamily) -> Face
) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PrayerProvider(includesFarm: includesFarm)) { entry in
        FamilyFace(entry: entry, ground: ground, face: face)
    }
    .configurationDisplayName(name)
    .description(hint)
    .supportedFamilies(families)
}

private struct FamilyFace<Face: View>: View {
    let entry: PrayerEntry
    let ground: WidgetGround
    let face: (PrayerEntry, WidgetFamily) -> Face
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let home = [.systemSmall, .systemMedium, .systemLarge].contains(family)
        WidgetFace { face(entry, family) }
            .containerBackground(for: .widget) {
                if !home {
                    Color.clear
                } else {
                    switch ground {
                    case .cream: Theme.ground
                    case .deep: Theme.deep
                    case .sky: Theme.farmSky
                    }
                }
            }
    }
}

private var words: Words { PrayerProvider.words }

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "next-prayer", name: words.nextPrayerWidget, hint: words.nextPrayerWidgetHint,
            families: [.systemSmall, .accessoryRectangular, .accessoryInline]
        ) { entry, family in
            switch family {
            case .accessoryRectangular: NextPrayerRectangularView(state: entry.state, words: words)
            case .accessoryInline: NextPrayerInlineView(state: entry.state, words: words)
            default: NextPrayerSmallView(state: entry.state, words: words)
            }
        }
    }
}

struct HijriDateWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "hijri-date", name: words.hijriDateWidget, hint: words.hijriDateWidgetHint,
            families: [.systemSmall, .accessoryCircular, .accessoryRectangular], ground: .deep
        ) { entry, family in
            switch family {
            case .accessoryCircular: HijriDateCircularView(state: entry.state, words: words)
            case .accessoryRectangular: HijriDateRectangularView(state: entry.state, words: words)
            default: HijriDateSmallView(state: entry.state, words: words)
            }
        }
    }
}

struct PalmWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "today-palm", name: words.palmWidget, hint: words.palmWidgetHint,
            families: [.systemSmall, .accessoryRectangular, .accessoryCircular], ground: .sky
        ) { entry, family in
            switch family {
            case .accessoryRectangular: PalmRectangularView(state: entry.state, words: words)
            case .accessoryCircular: PalmCircularView(state: entry.state, words: words)
            default: PalmSmallView(state: entry.state, words: words)
            }
        }
    }
}

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "streak", name: words.streakWidget, hint: words.streakWidgetHint,
            families: [.systemSmall, .accessoryRectangular, .accessoryCircular]
        ) { entry, family in
            switch family {
            case .accessoryRectangular: StreakRectangularView(state: entry.state, words: words)
            case .accessoryCircular: StreakCircularView(state: entry.state, words: words)
            default: StreakSmallView(state: entry.state, words: words)
            }
        }
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "today", name: words.todayWidget, hint: words.todayWidgetHint,
            families: [.systemMedium, .accessoryCircular, .accessoryRectangular]
        ) { entry, family in
            switch family {
            case .accessoryCircular: TodayCircularView(state: entry.state, words: words)
            case .accessoryRectangular: TodayRectangularView(state: entry.state, words: words)
            default: TodayMediumView(state: entry.state, words: words)
            }
        }
    }
}

struct PrayerTimesWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "prayer-times", name: words.prayerTimesWidget, hint: words.prayerTimesWidgetHint,
            families: [.systemMedium, .accessoryRectangular], ground: .deep
        ) { entry, family in
            switch family {
            case .accessoryRectangular: PrayerTimesRectangularView(state: entry.state, words: words)
            default: PrayerTimesMediumView(state: entry.state, words: words, city: entry.city)
            }
        }
    }
}

struct NextAdhanWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "next-adhan", name: words.nextAdhanWidget, hint: words.nextAdhanWidgetHint,
            families: [.accessoryCircular, .accessoryInline]
        ) { entry, family in
            switch family {
            case .accessoryInline: NextAdhanInlineView(state: entry.state, words: words)
            default: NextAdhanCircularView(state: entry.state, words: words)
            }
        }
    }
}

struct SinceAdhanWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "since-adhan", name: words.sinceAdhanWidget, hint: words.sinceAdhanWidgetHint,
            families: [.accessoryCircular]
        ) { entry, _ in
            SinceAdhanCircularView(state: entry.state, words: words)
        }
    }
}

struct AdhanTimeWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "adhan-time", name: words.adhanTimeWidget, hint: words.adhanTimeWidgetHint,
            families: [.accessoryCircular]
        ) { entry, _ in
            AdhanTimeCircularView(state: entry.state, words: words)
        }
    }
}

struct FarmWidget: Widget {
    var body: some WidgetConfiguration {
        falahWidget(
            kind: "farm", name: words.farmWidget, hint: words.farmWidgetHint,
            families: [.systemMedium, .systemLarge], includesFarm: true, ground: .sky
        ) { entry, family in
            if family == .systemMedium {
                FarmMediumView(state: entry.farm, widget: entry.state, picture: entry.picture, words: words)
            } else {
                FarmLargeView(state: entry.farm, widget: entry.state, picture: entry.picture, words: words)
            }
        }
    }
}

@main
struct FalahWidgets: WidgetBundle {
    init() {
        Theme.registerFonts()
    }

    var body: some Widget {
        NextPrayerWidget()
        HijriDateWidget()
        PalmWidget()
        StreakWidget()
        TodayWidget()
        PrayerTimesWidget()
        NextAdhanWidget()
        SinceAdhanWidget()
        AdhanTimeWidget()
        FarmWidget()
        #if canImport(AlarmKit)
            if #available(iOS 26.0, *) { FajrAlarmLiveActivity() }
        #endif
    }
}
