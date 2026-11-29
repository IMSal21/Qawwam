# Spec: account (sign-in and backup)

The `account` row of [CAPABILITY-MAP.md](CAPABILITY-MAP.md). Built from the approved [account design](https://claude.ai/artifact/WKTfXmkJkPVKN5vP3WuQCH) (Meshari, 2026-11-29, "ممتاز").
Depends on: `prayer-log`, onboarding, profile, `localization` (all merged).
Status: **approved by Meshari, 2026-11-29** (Google and Firebase stay in the last stage)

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

In `QawwamCore` (`Sources/QawwamCore/Account/`, tested on Linux):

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
