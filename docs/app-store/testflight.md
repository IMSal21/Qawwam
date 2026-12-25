# TestFlight: sending Falah (فلاح) to friends

Everything that can be done without the paid Apple Developer account is done. This page is what to paste into App
Store Connect and the steps to follow on the day the membership is confirmed. Arabic first, English after.

## What is already ready

| | |
|---|---|
| Bundle IDs | App `com.imsal21.falah`, widgets `com.imsal21.falah.widgets`, App Group `group.com.imsal21.falah` (`project.yml`) |
| Version | `1.0.0`. The build number is the TestFlight workflow's run number, so every upload is higher than the last |
| Signing | Automatic, cloud-managed, with an App Store Connect API key. No certificates or profiles to make by hand |
| Upload | `.github/workflows/testflight.yml`: archives a signed Release build and uploads it on every merge to `main`, or by hand. Skips quietly until its four secrets exist |
| Release check | The iOS workflow archives the same Release build unsigned on every push and checks the bundle IDs, matching versions, usage texts, icon and privacy manifests |
| Export compliance | Answered in the build (`ITSAppUsesNonExemptEncryption = NO`), so TestFlight doesn't ask |
| Privacy | `App/PrivacyInfo.xcprivacy` and the widget's: no data collected, no tracking. Answers in [privacy-answers.md](privacy-answers.md) |
| Icon | 1024 × 1024, no transparency, with dark and tinted versions |
| Pages | Privacy https://imsal21.github.io/Qawwam/privacy/ · Support https://imsal21.github.io/Qawwam/support/ |

Capabilities the signing turns on by itself on the first archive: App Groups, Time Sensitive Notifications. The Fajr
alarm (AlarmKit), Live Activities and location need only their Info.plist texts, which are in the app.

## On the day the membership is confirmed

About an hour of work, then Apple's review of the first external build (usually under a day).

1. **Note the Team ID.** developer.apple.com → Account → Membership details → Team ID (10 characters).
2. **Register the app's bundle ID.** developer.apple.com → Certificates, IDs & Profiles → Identifiers → + → App IDs →
   App. Description `Falah`, Bundle ID **Explicit** `com.imsal21.falah`. Leave the capabilities alone; the signing
   adds them. (The widgets' ID and the App Group are made automatically on the first build.)
3. **Create the app.** appstoreconnect.apple.com → Apps → + → New App:
   - Platform: iOS
   - Name: `فلاح: صلاتك في وقتها` (if it is taken, `فلاح - صلاتك في وقتها`, or change it later; testers see it)
   - Primary language: **Arabic**
   - Bundle ID: `com.imsal21.falah`
   - SKU: `falah-ios`
   - User access: Full Access
4. **Make the API key.** App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → +.
   Name `GitHub TestFlight`, access **Admin** (cloud signing needs it to make the distribution certificate).
   Download the `.p8` file (it can be downloaded only once) and note the **Key ID** and the **Issuer ID** at the top.
5. **Add four secrets to GitHub.** github.com/imsal21/qawwam → Settings → Secrets and variables → Actions → New
   repository secret:
   - `APPLE_TEAM_ID`: the Team ID from step 1
   - `ASC_KEY_ID`: the Key ID
   - `ASC_ISSUER_ID`: the Issuer ID
   - `ASC_KEY_P8`: open the `.p8` file in TextEdit and paste all of it, including the BEGIN and END lines
6. **Upload the first build.** GitHub → Actions → TestFlight → Run workflow (branch `main`). It takes about 15 to 25
   minutes, then Apple processes the build for 10 to 30 minutes. It then shows under App Store Connect → Falah →
   TestFlight.
7. **Fill in Test Information** (TestFlight → Test Information) from the texts below, Arabic first. Add English as a
   second language there too.
8. **Try it yourself first.** TestFlight → Internal Testing → + → group `الفريق`, add yourself. Install the
   TestFlight app on your iPhone and accept the invite. Internal builds need no review.
9. **Make the friends' group.** TestFlight → External Testing → + → group `الأصدقاء`. Add the build, fill in "What to
   Test", and submit it for Beta App Review. The first build of each version is reviewed, usually within a day.
10. **Invite friends** once it is approved, either way:
    - Add their emails in the group (Testers → +). They get an email with a link.
    - Or turn on the **Public Link** in the group and send it in WhatsApp. Up to 10,000 people; you can cap it, for
      example at 50.
11. **Friends:** install TestFlight from the App Store, open the link, tap Install. Feedback from a screenshot (or
    TestFlight → Send Beta Feedback) comes to you in App Store Connect → TestFlight → Feedback.

After that, every merge to `main` uploads a new build by itself. Add it to `الأصدقاء` with its notes; later builds of
the same version are often approved without waiting. Each build works for 90 days.

## Test Information (paste into TestFlight)

### Beta App Description, Arabic (4000)

فلاح رفيقك للمحافظة على الصلوات الخمس في وقتها.

سجّل كل صلاة بضغطة، ويعرف فلاح إن كانت في وقتها أو متأخرة بمواقيت تقويم أم القرى. ومع كل يوم تحافظ فيه تكبر نخلتك في
مزرعتك، حتى تصير نخلة مثمرة إذا صليت الخمس في وقتها.

في هذه النسخة التجريبية:
• مواقيت أم القرى لمدن المملكة
• سجل الصلوات، والنقاط، والسلسلة، والأوسمة، والمزرعة
• منبّه الفجر بصوت أذان الحرم
• تنبيه عند الأذان، وتذكير «صلّيت؟» إذا لم تسجّل الصلاة
• ودجات للشاشة الرئيسية وشاشة القفل

لا حساب ولا تسجيل دخول، وكل بياناتك على جوالك.

### Beta App Description, English

Falah helps you keep the five daily prayers on time.

Log each prayer with one tap, and Falah knows whether it was on time or late from the Umm al-Qura calendar. Every
day you keep up, your palm grows on your farm, until it bears dates when all five are on time.

In this beta:
• Umm al-Qura prayer times for Saudi cities
• Prayer log, points, streaks, badges and the farm
• A Fajr alarm with the Haram adhan
• A notification at each adhan, and a "Did you pray?" reminder if the prayer isn't logged
• Home Screen and Lock Screen widgets

No account and no sign-in; all your data stays on your phone.

### What to Test, Arabic (4000), for build 1

شكراً لتجربتك فلاح! جرّب هذه الأشياء وأخبرنا بما تلاحظه:

١. اختر مدينتك، وقارن المواقيت بتقويم أم القرى.
٢. سجّل صلواتك اليوم، وشاهد نخلتك تكبر.
٣. فعّل منبّه الفجر من «ملفي»، واضغط «جرّب المنبّه» لتسمعه.
٤. فعّل تنبيهات الأذان، وتأكد أن تذكير «صلّيت؟» لا يصلك إذا سجّلت الصلاة.
٥. أضف ودجات فلاح إلى الشاشة الرئيسية وشاشة القفل، وجرّب زر «صليت» منها.

لإرسال ملاحظة: خذ لقطة شاشة واضغط «مشاركة الملاحظات»، أو افتح تطبيق TestFlight واختر «إرسال ملاحظات تجريبية».

### What to Test, English, for build 1

Thanks for trying Falah! Please try these and tell us what you notice:

1. Pick your city and compare the times with the Umm al-Qura calendar.
2. Log today's prayers and watch your palm grow.
3. Turn on the Fajr alarm in Profile, and tap "Test the alarm" to hear it.
4. Turn on adhan notifications, and check that the "Did you pray?" reminder doesn't come once you've logged the prayer.
5. Add Falah's widgets to your Home Screen and Lock Screen, and try their Prayed button.

To send feedback, take a screenshot and tap Share Beta Feedback, or open the TestFlight app and choose Send Beta
Feedback.

### Other Test Information fields

- **Feedback email:** your email (testers' feedback goes there)
- **Marketing URL:** https://imsal21.github.io/Qawwam/
- **Privacy Policy URL:** https://imsal21.github.io/Qawwam/privacy/
- **Beta App Review contact:** your name, phone (+966 …) and email
- **Sign-in required:** No
- **Review notes:**

  > Falah has no account or sign-in; all data stays on the device. Prayer times use the Umm al-Qura method for Saudi
  > cities. Location (when in use) is only used on the device to pick the nearest city. The Fajr alarm uses AlarmKit on
  > iOS 26.1 and later, and a time-sensitive notification before it; "Test the alarm" (جرّب المنبّه) in Profile rings it a minute later.
