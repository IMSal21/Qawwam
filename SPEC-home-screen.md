# Spec: home screen (the farm on the main screen)

Replaces the today screen and the farm tab with one main screen built around the farm.
Built from the clickable prototype Meshari approved on 2026-12-17 ([Falah main screen prototype](https://claude.ai/artifact/MANEEEpG6tmXtxbxTVaWsY)).
Depends on: `today-screen`, `farm-screen`, `world`, `scoring`, `localization` (all merged).
Status: **approved by Meshari, 2026-12-17** (prototype and interactive farm)

## Objective

Meshari found the farm, which sat on its own tab, wasn't engaging enough next to prayer logging. The new main screen shows each logged prayer growing something you can see, so the farm and the prayers sit on one screen and feel like one thing.

## Assumptions

1. The tab bar keeps two tabs, **اليوم** and **ملفي**. The farm tab goes away. The whole month's farm, its plots and its buildings are still there, on the main screen.
2. The farm on the main screen is the real 3D farm and stays interactive without a separate screen. A sideways swipe turns it, a pinch zooms it, a tap on a plot opens that day's card over the farm, and a double tap puts the camera back. It doesn't tilt, so swiping up and down still scrolls the screen.
3. The sky and the sun follow the real prayer times of the user's city (Umm al-Qura), not the clock: dawn from Fajr to sunrise, day until Asr, afternoon until Maghrib, sunset until Isha, and night after Isha.
4. Points shown before you pray use the scoring rules: +10 within the prayer's time, +5 after it, and Jumu'ah counted five times, as scoring already does.
5. The rows' actions (undo, late or on time) move into a sheet that opens when you tap a prayer. The words are the ones the rows use today.
6. The header, the week and the widgets show the **calendar day**, which turns at midnight (Meshari, 2026-12-18). The prayer day still runs to the next Fajr, so after midnight the card offers the previous day's unlogged prayers as late: "لم تُسجَّل العشاء · تُحسب متأخرة" with "من صلوات الخميس · حتى الفجر 5:09 ص".
7. Browsing earlier months is left for later. Nothing else in the app changes: widgets, onboarding, profile and account stay as they are.

## What the screen shows, top to bottom

**Hero (the sky and the farm, full width)**
- The sky's colours follow the time of day (assumption 3), with the moon and a darker farm at night.
- Title "اليوم", the weekday and Hijri date, the Gregorian date and city, and the streak pill: all as today.
- Only the sun crosses the sky, in a little sky in the header's empty corner beside the dates (under the streak), clear of the farm's palms, on a gentle path from Fajr's side (the right in Arabic) to Isha's, where the time of day is; the moon at night. The prayer arc, its dots and names were taken out, since the cards below show the prayers, and the farm takes their height (Meshari, 2026-12-19).
- The 3D farm. Today's plot is outlined, with a "نخلة اليوم" label while a prayer is due.
- Nothing sits over the farm: the count "25 نخلة · 15 مثمرة" is a line under the header's dates, and the hint "اسحب للتدوير · اضغط على يوم" is VoiceOver's hint for the farm. The camera frames the whole farm, however many rows it has, between the header and the action card, filling that space and staying whole at every turn. It leaves a small gap above the action card, so its front corner is never hidden; the farm's view reaches behind the card, so nothing is cut off flat at its edge. On a shorter phone, such as an iPhone 14 Pro, the hero is shorter. The hero takes all the height the cards leave above the tab bar, from 300 to 560 pt, so the farm is as big as the screen allows (Meshari, 2026-12-19), so the whole week card clears the floating tab bar at rest, and the prayers' times clear it with a palm open. CI checks the week card in a UI test and takes screenshots of both on an iPhone 16e as well as the Pro Max (Meshari, 2026-12-19). The framing comes from the island's known size and the buildings the farm has, not from measuring the models, so it is the same on a phone as in the simulator (Meshari, 2026-12-18).
- **Today's palm stands out:** a gold pin floats just over today's palm, at its height whatever its stage, bobbing gently (still with Reduce Motion), its white dot always facing the viewer as the farm turns. It fades with the rest of the farm when a palm is opened (Meshari, 2026-12-19).
- **Tap a plot:** the camera flies in close to that palm (0.7 s, none with Reduce Motion) while the rest of the farm, the island and the buildings fade away, leaving the palm and its plot alone. Then a card opens just under the header, which stays in view (the sun hides, and the hero grows so the palm has room below), with that day's Hijri and Gregorian dates, an "اليوم" badge on today, its status line ("نخلة مثمرة · الخمس في وقتها" and so on, as on the farm screen today), and its five prayers as chips. It has no pray button, since the action card below is the one place to log a prayer. Tapping outside the card closes it and the camera flies back to the whole farm (Meshari, 2026-12-18).

**Action card** (overlapping the hero's bottom edge)
- At the top, always, on one line over a bar: how long since the last adhan and how long until the next, "مضى على العشاء 8 س 8 د" on one side and "باقي على الفجر 2 س 12 د" on the other. After Isha it counts down to tomorrow's Fajr, so it still says something useful once all five are logged. It updates every minute.
- A small ring with "2 من 5".
- While a prayer is due: "حان وقت العصر", the time left ("باقي 12 دقيقة قبل اصفرار الشمس"), what praying it earns ("تكبر نخلتك للمرحلة 3 · +10"), and the **صلّيت** button.
- Between prayers: "التالي: المغرب", when it starts, and "صلاتان وتكتمل نخلة اليوم".
- After all five: "أتممت صلوات اليوم", the day's points, and "نخلة مثمرة اليوم" if all five were on time, or "اكتملت نخلة اليوم" otherwise.
- A prayer whose time ended before it was logged: "لم تُسجَّل العصر · تُحسب متأخرة", with +5 instead of +10. A prayer only counts as missed once the day closes at the next Fajr, so today's card never scolds.

**Prayer-times card**
- The five prayers with their times and status, with an arrow on each side that moves the card a day back or forward; a swipe across the card does the same. The arrows point the reading direction's way, so in Arabic "back" is on the right. Other days get a small title over the prayers ("أمس · الجمعة 13 رجب", "غدًا · …", or the weekday and date further out); today needs none.
- It goes back to the first day and up to a week ahead. Past days show what was logged; days ahead show their times. Only the open prayer day's prayers can be tapped to log (Meshari, 2026-12-18).

**Logging a prayer**
- Today's palm grows in the 3D farm (the farm screen's grow animation). A message, "نمت نخلتك! المرحلة 3 من 5", shows over the farm with the points earned, for about two seconds.
- With Reduce Motion on, nothing animates, but the message still shows.

**Prayers strip**
- Five chips, each with a status icon, the name (الجمعة on Fridays) and the time. The due prayer is highlighted.
- Tapping a logged prayer opens a sheet with "صلّيتها في وقتها" or "أعدها متأخرة", and تراجع. Tapping the due prayer opens a sheet with صلّيت. Upcoming prayers do nothing. There is no "في جماعة" switch: Meshari found it too much (2026-12-19). Scoring never used it; the log keeps the flag, always off for new prayers, for a later congregation feature if one comes back.

**This week card**
- The last seven days ending today, oldest first: a small palm for each, coloured by its plot state (fruiting, full, wilted or before you started). Today is dashed until it's complete.
- The streak in words: "12 يومًا متتالية".
- The next building and a progress bar from the last building's badge to the next one: "الفناء بعد 18 يومًا". Hidden once the mosque is unlocked.

**Live updates:** the same store and clock as now. A prayer logged from a widget shows when the app comes back.

English mirrors all of it left to right with the English words. The farm itself doesn't flip.

## Interface

New pure logic in `FalahCore/Sources/FalahCore/Home/`, tested on Linux:

```swift
/// Everything the main screen adds on top of `TodayState` and `FarmScreenState`. No UI.
public struct HomeState: Equatable, Sendable {
    public enum Sky: Equatable, Sendable { case dawn, day, afternoon, sunset, night }
    public struct Stop: Equatable, Sendable, Identifiable { prayer, name, segment: RingSegment }
    public struct ActionCard: Equatable, Sendable { title, subtitle, stake: String; prayer: Prayer? ; tone: Tone }
    public struct WeekDay: Equatable, Sendable, Identifiable { day: DayKey, label: String, state: PlotState, isToday: Bool, spoken: String }
    public let sky: Sky
    public let stops: [Stop]
    public let sunPosition: Double     // 0 at Fajr … 4 at Isha, between stops by time
    public let action: ActionCard
    public let todayStage: Int
    public let week: [WeekDay]
    public let streakText: String
    public let goalText: String?
    public let goalProgress: Double    // 0…1
    public init(log: PrayerLog, days: [PrayerDay], words: Words, now: Date)
}
extension Words { func palmGrew(stage: Int) -> String; func growsTo(stage: Int, points: Int) -> String; … }
```

In the app: `HomeView` (replaces `TodayView` and the farm tab, and holds the farm with `FarmSceneView(turnOnly: true)` and the day card), `SkyView` and `SunView`, and `HomeCards` (`ActionCardView`, `WeekCardView`, `PrayerStripView`, `PrayerSheet`). `FarmView`'s day card and chips move to `DayCardView.swift`.

## Commands, structure, style

Same as before. Core: `swift test --package-path FalahCore` and `swift format lint --recursive --strict --configuration FalahCore/.swift-format FalahCore`. App: CI runs `xcodegen` and `xcodebuild test`.

## Testing Strategy

- **Unit tests (test-first)** on `HomeState` with hand-built days (`ScoringFixtures`) and the mockup scene:
  - the sky at each part of the day, and the sun's position between stops;
  - the stops' colours;
  - the action card when a prayer is due, after its time (+5), between prayers, and after all five (fruiting or complete);
  - Jumu'ah points;
  - the adhan clock between prayers, at the adhan itself, and after Isha counting down to tomorrow's Fajr;
  - the week's seven days and labels;
  - the goal text and progress, and no goal once the mosque is unlocked.
- **Words tests** for every new phrase in Arabic and English, including counts (صلاة واحدة, صلاتان, 3 صلوات).
- **UI tests:** the main screen shows "حان وقت العصر" and "تكبر نخلتك للمرحلة 3 · +10". Tapping صلّيت shows "نمت نخلتك! المرحلة 3 من 5" and then "التالي: المغرب". Tapping Fajr opens the sheet with تراجع, and upcoming prayers can't be opened. Arabic and English screenshots go on the pull request.

## Boundaries

- **Always:** all numbers and words come from `FalahCore`; time is passed in; Arabic first.
- **Ask first:** taking out the farm's 3D, or changing scoring.
- **Never:** store anything about the farm or the sky apart from the log.

## Success Criteria

- [ ] The Arabic screenshot matches the prototype's main screen.
- [ ] Logging, undo, and late or on time all work from the new screen and are saved.
- [ ] Turning, zooming and tapping a day work on the main screen (gestures wait for a phone).
- [ ] Unit and UI tests pass in CI.

## Open questions

None.
