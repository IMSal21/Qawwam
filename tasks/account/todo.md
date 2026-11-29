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

## Task 6: Real Sign in with Apple and Firebase backup (stage 2a, spec section "Stage 2a")
- [ ] Core, tests first: `AppleCredential`, `AppleAuthorizing`, `CloudBackend`, `AppleAccountService`, `SignInNonce`, `IdentityToken`, `Account.userID`, `isStillSignedIn`, button wording and the failure message
- [ ] App: `SystemAppleAuthorizer`, `FirebaseCloudBackend`, Firebase package, Sign in with Apple entitlement, Google button hidden
- [ ] `TodayStore.checkSignIn()` on open and on Apple's revoke notice; `signInFailed` alert
- [ ] App and UI tests; screenshots of the Apple-only buttons
- Files: `QawwamCore/Sources/QawwamCore/Account/AppleSignIn.swift`, `App/Account/SystemAppleAuthorizer.swift`, `App/Account/FirebaseCloudBackend.swift`, `App/QawwamApp.swift`, `App/TodayStore.swift`, `App/Account/SignInButtons.swift`, `project.yml`, `docs/firebase/`

## Task 7: Checked on a real iPhone (needs the Apple Developer account and Firebase project)
- [ ] Apple and Firebase setup done (steps in `docs/firebase/README.md`)
- [ ] Sign in, back up, sign out, sign in again, delete, revoke in Settings; Google later
