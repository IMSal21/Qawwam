# profile screen tasks

Tests first (pushed red), then the code (green). Linux and macOS CI must both pass.

## Task 1: Profile words (core)
- [x] ملفي، "المستوى 6"، "1,720 نقطة"، "التقدم نحو المستوى 7"، "باقي 380 نقطة للمستوى 7"، السلسلة، "سلسلة الفجر في وقته"، "الأفضل: 13 يوماً"، "مكافأة 30 يوماً بعد 18 يوماً"، "+100 نقطة"، "هذا الأسبوع"، weekday short names, the legend, الأوسمة and badge lines, الإعدادات، المدينة; and English
- Files: `Localization/ProfileWords.swift`, `Tests/.../Localization/ProfileWordsTests.swift`

## Task 2: ProfileState (core)
- [x] Level and progress at 0, 100, 1,500, 1,720 and 2,100 points
- [x] Streaks and best streaks; next bonus at each milestone, hidden after 100
- [x] The week Sunday to Saturday: bars for on time, late, missed, due and future; "اليوم" for today; one spoken line per day; the Hijri range
- [x] Badges earned and not, with their lines; the city row
- Files: `Sources/QawwamCore/Profile/ProfileState.swift`, `Tests/.../Profile/ProfileStateTests.swift`

## Checkpoint: core done, CI green ✓

## Task 3: Shared city picker and changing the city (app)
- [x] `CityPickerView` from onboarding's step 2, used by onboarding and the profile
- [x] `TodayStore.changeCity(_:)` saves the city and refreshes; app test that the today screen follows
- Files: `App/Onboarding/CityPickerView.swift`, `App/Onboarding/OnboardingView.swift`, `App/TodayStore.swift`, `AppTests/TodayStoreCityTests.swift`

## Task 4: The screen (app)
- [x] `ProfileView` from the mockup, replacing the placeholder tab, with the settings section
- [x] UI test: open ملفي, check the level card and badges, change the city to جدة and see it on the today screen; screenshots `profile-ar` and `profile-en`
- Files: `App/Profile/ProfileView.swift`, `App/RootView.swift`, `AppUITests/ProfileTests.swift`, `.github/workflows/ios.yml`

## Checkpoint: complete
- [ ] Arabic screenshot matches the mockup (waiting for Meshari's look)
- [x] All tests green; PR ready
