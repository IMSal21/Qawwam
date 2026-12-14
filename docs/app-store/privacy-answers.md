# App Store Connect: App Privacy answers

Where: App Store Connect → Falah → App Privacy. Privacy Policy URL: https://imsal21.github.io/qawwam/privacy/

These match `App/PrivacyInfo.xcprivacy`. They cover data that leaves the phone; data that stays on the device
(the log without an account, the name from Apple, the location) is not "collected" in Apple's sense.

**Do you or your third-party partners collect data from this app?** Yes (only when the user signs in).

| Data type | Collected | Linked to the user | Used for tracking | Purpose |
|---|---|---|---|---|
| Contact Info → Email Address | Yes (from Sign in with Apple, kept by Firebase Auth) | Yes | No | App Functionality |
| Identifiers → User ID | Yes (Apple and Firebase user ids) | Yes | No | App Functionality |
| User Content → Other User Content | Yes (the prayer log and city in the Firestore backup) | Yes | No | App Functionality |

Everything else: **not collected**. In particular Location (used on the device only, never sent), Name (kept on the
phone), Usage Data, Diagnostics (no analytics or crash SDKs), Health, Contacts, Purchases.

**Tracking:** No. The app has no ads and no tracking, so no App Tracking Transparency prompt.

**Export compliance:** answered in the build (`ITSAppUsesNonExemptEncryption = NO`); the app only uses HTTPS through
Apple's and Firebase's SDKs.

If analytics, crash reporting or notifications that send data are added later, update this file, the privacy
manifest and the policy page together.
