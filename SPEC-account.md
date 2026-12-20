# Spec: account (sign-in and backup)

The `account` row of [CAPABILITY-MAP.md](CAPABILITY-MAP.md). Built from the approved [account design](https://claude.ai/artifact/WKTfXmkJkPVKN5vP3WuQCH) (Meshari, 2026-11-29, "ممتاز").
Depends on: `prayer-log`, onboarding, profile, `localization` (all merged).
Status: **removed before launch** (Meshari, 2026-12-19: "قبل الإطلاق، ما اشعر ان تسجيل الدخول ضروري الحين عن طريق آبل شيله"). Approved 2026-11-29 and built, then taken out of the app with Firebase; the code is in git history before that removal if sign-in comes back.

## Assumptions

1. **Sign-in is optional.** The app works fully without it, as today (Apple guideline 5.1.1). Signing in only adds a backup in the cloud.
2. **Two stages.** Everything that can be built and tested without an Apple Developer account is built now: the screens, the words, the account state and the merge rule, behind a `AccountService` protocol with a fake for tests and screenshots. The real Apple and Google sign-in and the Firebase backup are wired in the last stage, together with the Apple account, before TestFlight.
3. **What is backed up:** the prayer log and the city. Points, streaks and badges are never stored; they are worked out from the log as now.
4. **Merge on sign-in:** the phone's log and the cloud log are joined. If the same prayer is in both, the one logged first is kept. Nothing on the phone is lost.
5. **Sign-out** keeps everything on the phone and stops the backup.
6. **Delete account** (required by Apple) asks to confirm, then removes the cloud data and the account. The log stays on the phone.
7. Until the last stage the sign-in buttons use the fake service, and they are hidden in release builds so nobody taps a button that does nothing.

## What the screens show (from the design)

**Welcome, step 4 of 4: "احفظ مزرعتك"**
- Onboarding becomes 4 steps ("1 من 4" … "4 من 4"). Step 3's button changes from "ابدأ مزرعتي" to "التالي".
- A short line: keep your log and farm safe even if you change your phone.
- "المتابعة مع Apple" (black), "المتابعة مع Google" (white), and "لاحقاً، ابدأ مزرعتي" as a text button.
- Fine print about the terms and privacy.
- Signing in finishes onboarding. If the cloud already has a city, it replaces the one picked in step 2.

**ملفي before sign-in**
- A gold card at the top: "احفظ تقدمك" and "سجّل دخولك ليبقى سجلك ومزرعتك محفوظين حتى لو غيّرت جوالك." with the two buttons. The rest of the profile stays as it is.

**ملفي after sign-in**
- The card is replaced by a row: the first letter of the name in a circle, the name, and "محفوظ · آخر حفظ قبل دقيقتين". Tapping it opens حسابي.

**حسابي**
- البريد (masked, e.g. "m•••@gmail.com"), طريقة الدخول (Apple or Google), آخر حفظ.
- "تسجيل الخروج".
- "حذف الحساب" in red, with the note "حذف الحساب يمسح بياناتك من السحابة، ويبقى سجلك على هذا الجوال." It asks to confirm first.

English mirrors it left-to-right with English words.

## Interface (draft)

In `FalahCore` (`Sources/FalahCore/Account/`, tested on Linux):

```swift
public enum SignInMethod: String, Codable, Sendable { case apple, google }

public struct Account: Equatable, Codable, Sendable {
    public let name: String
    public let email: String
    public let method: SignInMethod
}

public struct CloudBackup: Equatable, Codable, Sendable {
    public let log: PrayerLog
    public let cityID: String?
}

public protocol AccountService: Sendable {
    func signIn(with method: SignInMethod) async throws -> Account
    func signOut() async throws
    func deleteAccount() async throws
    func load() async throws -> CloudBackup?
    func save(_ backup: CloudBackup) async throws
}

extension PrayerLog {
    public func merged(with other: PrayerLog) -> PrayerLog   // assumption 4
}

public struct AccountState: Equatable {
    // signed out: the save card's title, body and buttons
    // signed in: initial, name, "محفوظ · آخر حفظ قبل …", masked email, method, rows
    public init(account: Account?, lastSaved: Date?, words: Words, now: Date)
}
```

Plus words in `Localization/AccountWords.swift`, and the step counter changes from 3 to 4.

In the app: `SaveFarmStep` (onboarding step 4), the save card and account row in `ProfileView`, `AccountView`, and `TodayStore` gains `account`, `signIn(with:)`, `signOut()`, `deleteAccount()`. A `FakeAccountService` is used by tests and the demo scenes.

## Testing Strategy

- **Unit tests (test-first):** `merged(with:)` (only phone, only cloud, both, same prayer in both keeps the first logged); masked email; "آخر حفظ قبل دقيقتين / قبل ساعة / الآن"; the signed-out and signed-in states in Arabic and English; step counter "4 من 4".
- **App tests with the fake service:** signing in merges the logs and takes the cloud city; signing out keeps the log; deleting the account keeps the log and clears the account; any log change triggers a save while signed in.
- **UI tests and screenshots:** onboarding step 4, ملفي signed out, ملفي signed in, حسابي, in Arabic and English, on the pull request.

## Boundaries

- **Always:** keep the app fully usable without signing in; keep the phone's log on sign-out and delete.
- **Ask first:** adding any other provider or any data beyond the log and the city; the Firebase project setup in the last stage.
- **Never:** commit Firebase or Google config files with keys, or Apple certificates; show sign-in buttons that do nothing in a release build.

## Success Criteria

- [ ] The four screens match the approved design.
- [ ] Merge, sign-out and delete behave as in assumptions 4 to 6, proven by tests.
- [ ] Unit and UI tests pass in CI on every push.
- [ ] Last stage (with the Apple account): real Apple and Google sign-in and Firebase backup, checked on a real phone.

## Open questions

1. Google sign-in and Firebase don't need the Apple account. They could be wired earlier than Apple sign-in, but that means creating the Firebase project now. My suggestion is to keep both for the last stage, as decided.

---

# Stage 2a: real Sign in with Apple and the Firebase backup

Status: **started 2026-11-29.** Meshari chose Apple only for launch (Google later, so its button is hidden), and Firebase for the backup (decision card, 2026-11-29). The app is iPhone only.

## Assumptions

1. **Apple only.** The Google button is removed from the save card and welcome step 4. `SignInMethod.google` stays in the code for later.
2. **Firebase Auth signs in with the Apple credential** (identity token plus a one-time nonce), and **Firestore keeps one document per user**: `users/{uid}` with the backup (the log and the city, as JSON) and the time it was saved. Security rules let each user read and write only their own document (`docs/firebase/firestore.rules`).
3. **Name and email.** Apple shares the name and email only on the first sign-in. The app remembers them on the phone for the next sign-in. The email is also read from Apple's identity token. If the user hides their email, Apple's relay address is shown masked.
4. **Delete account** asks Apple to confirm once more (Apple's sheet), then revokes the Apple sign-in, deletes the Firestore document and the Firebase user. This is Apple's rule for apps with Sign in with Apple. The log stays on the phone.
5. **Revoked sign-in.** When the app opens or comes back, it checks with Apple that the sign-in is still valid. If the user removed the app from "Sign in with Apple" in Settings, the app signs out on the phone (the log stays).
6. **Cancel is quiet.** Closing Apple's sheet does nothing. Any other failure shows "تعذّر تسجيل الدخول. حاول مرة أخرى."
7. **Switched on only when ready.** The real service runs only when the Firebase config file (`GoogleService-Info.plist`, never in git) is in the app. Without it, release builds hide sign-in as now, and debug builds and UI tests keep the in-memory cloud. `-FalahApple YES` in a debug build tries the real Apple sheet with the in-memory cloud.
8. **Button wording follows Apple's rules** for a custom button: "المتابعة باستخدام Apple" / "Continue with Apple", black with the Apple logo.

## Interface

In `FalahCore/Sources/FalahCore/Account/` (tested on Linux):

```swift
public struct AppleCredential: Equatable, Sendable {   // what Apple's sheet returns
    public let userID: String, name: String?, email: String?, identityToken: String?, authorizationCode: String?
}
public protocol AppleAuthorizing: Sendable {           // Apple's sheet and credential state
    func authorize(nonce: String) async throws -> AppleCredential
    func isAuthorized(userID: String) async -> Bool
}
public protocol CloudBackend: Sendable {               // Firebase in the app, in memory in tests
    func signIn(with credential: AppleCredential, nonce: String) async throws
    func signOut() async throws
    func deleteAccount(confirmedWith credential: AppleCredential, nonce: String) async throws
    func load() async throws -> CloudBackup?
    func save(_ backup: CloudBackup) async throws
}
public actor AppleAccountService: AccountService { init(authorizer:backend:defaults:) }
public enum AccountError: Error { case canceled, unavailable, missingToken }
public enum SignInNonce { static func make(length:using:) -> String }
public enum IdentityToken { static func email(in token: String) -> String? }
```

`Account` gains `userID: String?`, and `AccountService` gains `isStillSignedIn(_:)` (true by default).

In the app: `SystemAppleAuthorizer` (AuthenticationServices, SHA-256 nonce), `FirebaseCloudBackend` (FirebaseAuth, FirebaseFirestore, pinned at 12.19.3, the newest that builds with the CI's Xcode 16.4), and `TodayStore.checkSignIn()` and `signInFailed`.

## Testing Strategy

- **Core, test-first:** remembered name and email; email from the token; Google unavailable; delete confirms with Apple and clears what was remembered; sign-out keeps it; a revoked sign-in reports signed out; nonce length and characters; token parsing (good, no email, broken).
- **App tests:** a revoked sign-in signs out and keeps the log; a failure sets `signInFailed`, a cancel doesn't.
- **UI tests and screenshots:** the save card and step 4 with the Apple button only, in Arabic and English.
- **Not testable here:** the real Apple sheet and Firebase. Checked on a real iPhone once the Apple and Firebase accounts exist.

## Boundaries

- **Never:** commit `GoogleService-Info.plist`, Apple keys (.p8) or certificates.
- **Ask first:** anything stored beyond the log and the city.
