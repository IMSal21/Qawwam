# Spec: home-screen widgets

Module `widgets` from [CAPABILITY-MAP.md](CAPABILITY-MAP.md). The last feature before launch.
Status: **draft, 2026-11-29**. Scope kept to launch needs (Meshari is short on time); approved together with the PR.

## Assumptions

1. Launch scope (Meshari, 2026-11-29): **next prayer with a countdown**, **today's five prayers with the streak**, the **month farm**, and a **"صلّيت" button** in the widgets. Adhkar and dua widgets are after launch.
2. The "صلّيت" button (an App Intent) logs the due prayer from the widget, exactly as the app's button does. Tapping anywhere else opens the app. The farm is drawn flat in SwiftUI from the same plot data, because widgets can't run the 3D scene; final art replaces it under the same names.
3. Widgets read the same data as the app from the App Group `group.com.imsal21.falah`: the log file `prayer-log.json`, the chosen city and the first day in the shared settings. Nothing new is stored.
4. Prayer times are Umm al-Qura in the city chosen in onboarding, always in Asia/Riyadh time, as in the app.
5. Arabic first with right-to-left layout; English when the phone's first language is English. Western digits, IBM Plex Sans Arabic and Reem Kufi, the today screen's colours.
6. No Apple Developer account is needed: everything builds and is tested on GitHub's Macs in the simulator. Signing comes with the account.

## Widgets

| Widget | Sizes | Shows |
|---|---|---|
| Next prayer | small, lock screen rectangular, lock screen inline | The prayer that is due now ("حان وقت العصر", time left before the next one) or the next one ("التالي: المغرب", its time and how long until it starts). After Isha it is tomorrow's Fajr. |
| Today | medium, lock screen circular | The ring of five prayers (on time, late, due, upcoming, missed), "2 من 5", the streak, and on medium the five prayers with their times, next to the next-prayer card. |
| My farm | large | This Hijri month as a calendar of plots (soil, seed, sprout, palm stages, dates on all-on-time days, wilted on missed days), today outlined, palms and fruiting counts, the streak, today's status. |

Small, medium and large also show the **previous and next adhan** ("السابق: العصر 2:58 م", "التالي: المغرب 5:09 م"; after Isha the next is tomorrow's Fajr), so the widget doubles as a prayer-times widget (Meshari, 2026-11-29). The lock screen rectangle shows the countdown and the adhan its headline doesn't name.

Small, medium and large show **"صلّيت العصر"** while a prayer can be logged: the one due now, else one whose time passed unlogged (it then counts as late). The app re-reads the log when it comes to the front.

Before onboarding is done, every widget says "افتح فلاح لتبدأ" / "Open Falah to start".

## Behaviour

- Text is worked out in `FalahCore` (`WidgetState`), pure and tested on Linux, from the log, the days, the words and the time.
- The countdown counts down in whole minutes, the same wording as the today screen ("ساعة و49 دقيقة"). The widget gets one entry a minute for the next hour, or up to the next Fajr if sooner (a new prayer day), then reloads.
- The app asks WidgetKit to reload whenever the log or the city changes, so a prayer logged in the app shows in the widget straight away.

## Testing

- Core: `WidgetStateTests` on the mockup's scene (Tuesday 10 Nov 2026, 3:20 PM Riyadh: Fajr on time, Dhuhr late, Asr due), before Maghrib, after Isha, all prayed, and the timeline dates.
- App: the widget views are also compiled into the app. A UI test opens a widget gallery (debug only, `-FalahWidgets YES`) on the mockup scene and keeps Arabic and English screenshots for the PR.

## Boundaries

- Always: the widget writes the log only through `WidgetActions.markPrayed`, which never overwrites a log it can't read.
- Ask first: Live Activities, adhkar.
- Never: network calls from the widget.
