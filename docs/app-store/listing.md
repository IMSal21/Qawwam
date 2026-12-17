# App Store listing: Falah (فلاح)

Primary language: **Arabic**. Second localization: **English (U.S.)**. Category: **Lifestyle** (secondary: Productivity).
Price: free. Availability: Saudi Arabia first (all countries is fine too; prayer times only cover Saudi cities for now).
Slogan: **حيّ على الفلاح** (English: "come to success"). It opens the promotional text in both languages and closes the Arabic description.
Every limit below is checked by `python3 docs/app-store/check_listing.py`.

URLs (GitHub Pages from `docs/`):
- Privacy policy: https://imsal21.github.io/Qawwam/privacy/
- Support: https://imsal21.github.io/Qawwam/support/
- Marketing (optional): https://imsal21.github.io/Qawwam/

## Arabic

**Name** (30): فلاح: صلاتك في وقتها

**Subtitle** (30): مواقيت أم القرى ومزرعة تكبر

**Keywords** (100): صلاة,الفجر,أذان,مسلم,عبادة,عادات,نخلة,سلسلة,الجمعة

**Promotional text** (170):
حيّ على الفلاح. حافظ على الصلوات الخمس في وقتها، وشاهد مزرعتك تكبر مع كل صلاة: بذرة، ثم نبتة، ثم نخلة مثمرة.

**Description** (4000):
فلاح رفيقك للمحافظة على الصلوات الخمس في وقتها.

سجّل كل صلاة بضغطة، ويعرف فلاح إن كانت في وقتها أو متأخرة بمواقيت تقويم أم القرى المعتمد في المملكة. ومع كل يوم تحافظ فيه، تكبر نخلتك في مزرعتك: بذرة، ثم نبتة، ثم فسيلة، ثم نخلة كاملة تثمر إذا صليت الخمس في وقتها.

مواقيت أم القرى
• مواقيت دقيقة لمدن المناطق الثلاث عشرة، مطابقة للتقويم الرسمي
• العشاء في رمضان بعد المغرب بساعتين كما في التقويم
• اختر مدينتك أو دع التطبيق يختار أقربها لك

سجل بسيط وواضح
• في وقتها، متأخرة، أو فائتة لكل صلاة
• يومك يبدأ من الفجر ويُغلق مع فجر اليوم التالي

نقاط وسلسلة وأوسمة
• نقاط لكل صلاة، وزيادة لصلاة الجمعة
• سلسلة أيامك، وسلسلة خاصة بالفجر
• أوسمة تفتح لك مباني مزرعتك: البئر، البيت النجدي، الفناء، البوابة، والمسجد

ودجات على الشاشة الرئيسية وشاشة القفل
• الصلاة القادمة، ويومك، ومزرعتك
• زر "صليت" لتسجيل الصلاة دون فتح التطبيق

خصوصيتك أولاً
• يعمل التطبيق كاملاً بلا حساب، وبياناتك على جوالك
• حساب Apple اختياري لحفظ تقدمك إذا غيّرت جوالك، ويمكنك حذفه من التطبيق متى شئت
• لا إعلانات ولا تتبع

"حيّ على الصلاة، حيّ على الفلاح"

**What's new in 1.0** (4000): أول إصدار من فلاح.

## English (U.S.)

**Name** (30): Falah: Pray on Time

**Subtitle** (30): Umm al-Qura times, a farm

**Keywords** (100): prayer,salah,namaz,muslim,islam,fajr,adhan,umm al-qura,habit,streak,tracker,saudi,quran

**Promotional text** (170):
حيّ على الفلاح, come to success. Keep the five prayers on time and watch your farm grow with each one: a seed, a sprout, then a palm full of dates.

**Description** (4000):
Falah helps you keep the five daily prayers on time.

Log each prayer with one tap, and Falah tells you whether it was on time or late, using the Umm al-Qura calendar used in Saudi Arabia. Every day you keep up, your palm grows on your farm: a seed, a sprout, a sapling, then a full palm that bears dates when all five are on time.

Umm al-Qura prayer times
• Accurate times for cities in all 13 regions, matching the official calendar
• Isha two hours after Maghrib in Ramadan, as in the calendar
• Pick your city, or let the app find the nearest one

A simple, clear log
• On time, late or missed for every prayer
• Your day starts at Fajr and closes at the next Fajr

Points, streaks and badges
• Points for every prayer, with extra for Jumu'ah
• Your streak, and a separate Fajr streak
• Badges unlock farm buildings: a well, a Najdi farmhouse, a courtyard, a gate and a mosque

Home and Lock Screen widgets
• Next prayer, your day, and your farm
• A Prayed button to log without opening the app

Privacy first
• Works fully without an account; your data stays on your phone
• Optional Sign in with Apple to keep your progress on a new phone, and you can delete it in the app any time
• No ads, no tracking

**What's new in 1.0**: The first release of Falah.

## Screenshots

Required: 6.9-inch iPhone (1320 × 2868). Apple scales them down for smaller iPhones. CI takes them on the iPhone 17
Pro Max with a 9:41 status bar; download the `screenshots` artifact from the latest green iOS run on main.
Suggested order, Arabic set (`-ar`) for the Arabic page and English set (`-en`) for the English page:

1. `today` (the today screen)
2. `farm`
3. `profile`
4. `widgets`
5. `widgets-lock`
6. `onb-city`

## App Review notes (paste into "Notes" under App Review Information)

> Falah works without an account. Sign in with Apple is optional (Profile → Save your progress) and backs up the
> prayer log to Firebase. Account deletion: Profile → My account → Delete account; it deletes the backup and the
> Firebase user and revokes the Apple token. Prayer times use the Umm al-Qura method for Saudi cities. Location
> (when in use) is only used on the device to pick the nearest city. No login is needed to review the app.

## Age rating

Answer "None" to every content question. No user-generated content shared with others, no web browsing, no gambling,
no contests. Expected rating: 4+.
