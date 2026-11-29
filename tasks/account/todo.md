# account tasks

Tests first (pushed red), then the code (green). Linux and macOS CI must both pass.

## Task 1: Merge rule and account types (core)
- [x] `PrayerLog.merged(with:)`: only phone, only cloud, both, same prayer in both keeps the one logged first
- [x] `SignInMethod`, `Account`, `CloudBackup` (Codable round trip), `AccountService` protocol
- Files: `Sources/QawwamCore/Account/Account.swift`, `Sources/QawwamCore/PrayerLog/PrayerLog+Merge.swift`, `Tests/.../Account/AccountTests.swift`, `Tests/.../PrayerLog/PrayerLogMergeTests.swift`

## Task 2: Account words and AccountState (core)
- [x] احفظ مزرعتك، احفظ تقدمك and its line، المتابعة مع Apple / Google، لاحقاً، ابدأ مزرعتي، the fine print، محفوظ · آخر حفظ قبل …، حسابي، البريد، طريقة الدخول، آخر حفظ، تسجيل الخروج، حذف الحساب and its note and confirm; and English
- [x] Masked email; "الآن / قبل دقيقتين / قبل ساعة"; the name's first letter
- [x] Step counter "4 من 4"
- Files: `Localization/AccountWords.swift`, `Localization/OnboardingWords.swift`, `Account/AccountState.swift`, and their tests

## Checkpoint: core done, CI green

## Task 3: TodayStore with the fake service (app)
- [x] `FakeAccountService`; `TodayStore.account`, `signIn(with:)`, `signOut()`, `deleteAccount()`
- [x] App tests: sign-in merges and takes the cloud city; log changes save while signed in; sign-out and delete keep the log
- Files: `App/Account/FakeAccountService.swift`, `App/TodayStore.swift`, `App/DemoScene.swift`, `AppTests/TodayStoreAccountTests.swift`

## Task 4: Onboarding step 4 (app)
- [x] `SaveFarmStep` from the design; step 3's button becomes التالي; "لاحقاً" and sign-in both finish onboarding
- [x] UI test update and screenshot `onb-save`
- Files: `App/Onboarding/SaveFarmStep.swift`, `App/Onboarding/OnboardingView.swift`, `AppUITests/OnboardingTests.swift`, `.github/workflows/ios.yml`

## Task 5: Profile card, account row and حسابي (app)
- [x] Save card when signed out; account row when signed in; `AccountView` with sign-out and delete (with confirm)
- [x] Buttons hidden in release builds until task 6
- [x] UI tests and screenshots `profile-signed-out`, `profile-signed-in`, `account`, in Arabic and English
- Files: `App/Profile/ProfileView.swift`, `App/Account/AccountView.swift`, `AppUITests/AccountTests.swift`, `.github/workflows/ios.yml`

## Checkpoint: complete for now
- [ ] Screenshots match the design (Meshari's look)
- [x] All tests green; PR ready

## Task 6: Real sign-in and backup (last stage, with the Apple account)
- [ ] Sign in with Apple, Google Sign-In, Firebase Auth and Firestore behind `AccountService`; config files kept out of git
- [ ] Checked on a real phone
