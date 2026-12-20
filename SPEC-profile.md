# Spec: profile screen

Last piece of `app-shell` from [CAPABILITY-MAP.md](CAPABILITY-MAP.md). Built from the approved mockup "ملفي · Profile" on the [mockups canvas](https://claude.ai/artifact/62Hq1ss3o2dsSs1zjdPDXc).
Depends on: `scoring`, `world`, `localization`, onboarding's city list, and `TodayStore` (all merged).
Status: **approved by Meshari, 2026-11-28** (settings section with the city row included)

## Assumptions

1. Every number on the screen comes from `Scoring.score` over the log, like the rest of the app. Nothing new is stored.
2. **Sign-in with Google or Apple is not in this screen.** It needs a backend and Apple's developer account, so it gets its own spec at the end, next to the Apple account (see the decision card in the thread). The profile has no name or photo until then.
3. The mockup has no settings, but the onboarding spec moved "change city" here. So under the badges there is one small **"الإعدادات"** section with a single row, "المدينة · الرياض", which opens the same city list as onboarding. More settings (reminders, language) come with their own specs.
4. The week runs Sunday to Saturday with five bars a day, as in the mockup, using `Farm.week(containing:)`.
5. Screenshots use the demo scene. Its numbers are the demo's, not the mockup's (the mockup's 1,720 points and best streaks were made up), so the screenshot will differ in the numbers only.

## What the screen shows (from the mockup, top to bottom)

**Title:** "ملفي".

**Level card** (dark green)
- "المستوى 6" and "1,720 نقطة" in gold.
- A progress bar from this level's start to the next, read out as "التقدم نحو المستوى 7".
- "باقي 380 نقطة للمستوى 7".

**Two streak cards**
- "السلسلة": "12 يوماً", with "الأفضل: 13 يوماً" under it.
- "سلسلة الفجر في وقته": "5 أيام", with "الأفضل: 14 يوماً".

**Next bonus strip** (gold): "مكافأة 30 يوماً بعد 18 يوماً" and "+100 نقطة". It shows the next streak bonus (7, 30, 40, 100 days). After 100 days it's hidden.

**This week** (white card)
- "هذا الأسبوع" and the Hijri range "28 جمادى الأولى – 4 جمادى الآخرة".
- Seven columns, Sunday to Saturday, each with five small bars coloured by prayer status: on time, late, missed, due (light green), not yet (grey). Today's name is "اليوم" in bold.
- Each day reads out as one line, e.g. "اليوم: الفجر في وقتها، الظهر متأخرة، العصر حان وقتها" or "الأربعاء: لم يأت بعد".
- A legend: في وقتها، متأخرة، لم تُسجَّل، لم يحن. A past prayer with no log reads "لم تُسجَّل", never "فائتة" (Meshari, 2026-12-19).

**Badges** ("الأوسمة"): five circles, 3, 7, 30, 40, 100, each with its building's name. Earned ones are gold. Each reads out, e.g. "وسام 30 يوماً: بعد 18 يوماً، يفتح الفناء" or "وسام 3 أيام: حصلت عليه، فتح البئر".

**Settings** (new, assumption 3): "الإعدادات" with the city row.

**Tab bar:** ملفي is selected.

English mirrors it left-to-right with English words.

## Interface (draft)

In `FalahCore` (`Sources/FalahCore/Profile/`, tested on Linux):

```swift
public struct ProfileState: Equatable {
    public struct WeekDay: Equatable { name: String, isToday: Bool, bars: [PlotTone], spokenText: String }
    public struct Badge: Equatable { daysText: String, buildingName: String, isEarned: Bool, spokenText: String }
    public let title, levelText, pointsText, levelProgressLabel, pointsToNextText: String
    public let levelProgress: Double            // 0...1 within the current level
    public let streakText, bestStreakText, fajrStreakText, bestFajrStreakText: String
    public let nextBonus: (text: String, points: String)?
    public let weekTitle, weekRange: String
    public let week: [WeekDay]
    public let badges: [Badge]
    public let cityText: String
    public init(log: PrayerLog, days: [PrayerDay], words: Words, city: City, now: Date)
}
```

In the app: `ProfileView` (replaces the placeholder tab) and a `CityPickerView` shared with onboarding's step 2.

## Testing Strategy

- **Unit tests (test-first)** on `ProfileState`: level and progress at a level's edges (0, 100, 1,500, 1,720, 2,100 points); "باقي 380 نقطة للمستوى 7"; streak and best-streak wording with Arabic plurals; the next bonus at each milestone and hidden after 100; the week bars and spoken lines for on time, late, missed, due and future days; badges earned and not; the city row.
- **App test:** changing the city from the profile saves it and the today screen follows.
- **UI test and screenshots:** open ملفي on the demo scene, check the level card and badges; Arabic and English screenshots on the pull request.

## Boundaries

- **Always:** take every number from `Scoring`; match the mockup.
- **Ask first:** adding more settings or a sign-in area to this screen.
- **Never:** store points, streaks or badges separately from the log.

## Success Criteria

- [ ] The Arabic screenshot matches the mockup's profile screen (numbers aside).
- [ ] Changing the city from the profile updates the times everywhere.
- [ ] Unit and UI tests pass in CI on every push.

## Open questions

None. The settings section (assumption 3) was approved with the spec.
