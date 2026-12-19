# App Store Connect: App Privacy answers

Where: App Store Connect → Falah → App Privacy. Privacy Policy URL: https://imsal21.github.io/Qawwam/privacy/

These match `App/PrivacyInfo.xcprivacy`. The app has no account, no server and no third-party SDKs: the prayer
log, city, onboarding answers and location all stay on the phone, so nothing is "collected" in Apple's sense.

**Do you or your third-party partners collect data from this app?** No. App Store Connect then shows
"Data Not Collected".

**Tracking:** No. The app has no ads and no tracking, so no App Tracking Transparency prompt.

**Export compliance:** answered in the build (`ITSAppUsesNonExemptEncryption = NO`); the app makes no network requests of
its own.

If an account, analytics, crash reporting or anything else that sends data is added later, update this file, the privacy
manifest and the policy page together.
