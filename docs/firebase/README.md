# Sign in with Apple and the Firebase backup: setup

The code is in the app (see "Stage 2a" in [SPEC-account.md](../../SPEC-account.md)). It switches on by itself once
`GoogleService-Info.plist` is in `App/`. These are the steps on the Apple and Firebase side, in order. None of the
files they produce go into git.

Bundle id: `com.imsal21.falah` (widgets: `com.imsal21.falah.widgets`). App Group: `group.com.imsal21.falah`.

## 1. Apple Developer account (developer.apple.com)

1. **Identifiers → App IDs → +**: register `com.imsal21.falah` (type App). Tick **Sign in with Apple** (leave it as
   "Enable as a primary App ID") and **App Groups**. Save.
2. **Identifiers → App Groups → +**: register `group.com.imsal21.falah`, then edit the App ID from step 1 and assign it.
   Do the same for a second App ID, `com.imsal21.falah.widgets` (App Groups only), for the widgets.
3. **Keys → +**: name it "Falah Sign in with Apple", tick **Sign in with Apple**, Configure → primary App ID
   `com.imsal21.falah`. Continue, Register, then **Download** the `.p8` file (Apple lets you download it only once).
   Note the **Key ID** shown on the key, and your **Team ID** (top right of the account page, or Membership).
   Keep the `.p8` safe and out of git. Firebase needs it to revoke the Apple sign-in when someone deletes their
   account.
4. Nothing else is needed for Apple on iPhone: no Services ID and no return URL (those are only for sign-in on the
   web or Android).

## 2. Firebase project (console.firebase.google.com)

1. **Add project** "Falah". Google Analytics can stay off.
2. **Add app → iOS**: bundle id `com.imsal21.falah`, nickname "Falah". Download **GoogleService-Info.plist**. Skip the
   SDK and code steps (they are done).
3. **Build → Authentication → Get started → Sign-in method → Apple → Enable.** Leave the Services ID empty. Under
   "OAuth code flow configuration" fill in the **Team ID**, **Key ID** and the contents of the **.p8** from step 1.3.
   Save. (This is what lets the app revoke the Apple sign-in on account deletion, as Apple requires.)
4. **Build → Firestore Database → Create database**: location `me-central2` (Dammam) if offered, otherwise
   `eur3`; start in **production mode**. Then **Rules**: paste [firestore.rules](firestore.rules) and Publish.

## 3. In Xcode

1. Put `GoogleService-Info.plist` in `App/` (it is ignored by git), then run `xcodegen generate`.
2. **Signing & Capabilities** for the Falah target: pick your team. "Sign in with Apple" and "App Groups" are
   already in the entitlements from `project.yml`. Do the same team for FalahWidgets.
3. Run on a real iPhone signed in to an Apple ID, and check: sign in from ملفي, mark a prayer and see "آخر حفظ الآن",
   sign out and in again (the name is remembered), delete the account (Apple asks to confirm), and in iOS Settings →
   Apple ID → Sign in with Apple → Falah → Stop Using: back in the app it signs out and the log stays.

Before Firebase is set up you can still try Apple's sheet on the phone: run a debug build with the launch argument
`-FalahApple YES` (the backup is then kept in memory only).

## 4. CI and TestFlight (later)

For TestFlight builds, CI will need `GoogleService-Info.plist` as a repository secret (base64) written into `App/`
before `xcodegen generate`, and signing certificates. That comes with the TestFlight setup, not now.

## App Store Connect notes

- App Privacy: see [docs/app-store/privacy-answers.md](../app-store/privacy-answers.md). In short: "Email address"
  (from Apple, kept by Firebase Auth), "User ID" and "Other user content" (the prayer log and city), linked to the
  user, for app functionality, not used for tracking. The name from Apple stays on the phone, so it is not collected.
- Account deletion is in ملفي → حسابي → حذف الحساب (guideline 5.1.1(v)).
