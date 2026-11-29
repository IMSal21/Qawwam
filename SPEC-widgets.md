# Spec: home-screen widgets

Module `widgets` from [CAPABILITY-MAP.md](CAPABILITY-MAP.md). The last feature before launch.
Status: **draft, 2026-11-29**. Scope kept to launch needs (Meshari is short on time); approved together with the PR.

## Assumptions

1. Launch scope is **next prayer with a countdown** and **today's five prayers with the streak**. Adhkar and dua widgets are after launch. The large month-farm widget waits for the final farm art.
2. Widgets only **read**. Tapping a widget opens the app on the today screen. A "Prayed" button inside the widget (App Intent) is a follow-up after launch.
3. Widgets read the same data as the app from the App Group `group.com.qawwam.app`: the log file `prayer-log.json`, the chosen city and the first day in the shared settings. Nothing new is stored.
4. Prayer times are Umm al-Qura in the city chosen in onboarding, always in Asia/Riyadh time, as in the app.
5. Arabic first with right-to-left layout; English when the phone's first language is English. Western digits, IBM Plex Sans Arabic and Reem Kufi, the today screen's colours.
6. No Apple Developer account is needed: everything builds and is tested on GitHub's Macs in the simulator. Signing comes with the account.

## Widgets

| Widget | Sizes | Shows |
|---|---|---|
| Next prayer | small, lock screen rectangular, lock screen inline | The prayer that is due now ("حان وقت العصر", time left before the next one) or the next one ("التالي: المغرب", its time and how long until it starts). After Isha it is tomorrow's Fajr. |
| Today | medium, lock screen circular | The ring of five prayers (on time, late, due, upcoming, missed), "2 من 5", the streak, and on medium the five prayers with their times, next to the next-prayer card. |

Before onboarding is done, every widget says "افتح فلاح لتبدأ" / "Open Falah to start".

## Behaviour

- Text is worked out in `QawwamCore` (`WidgetState`), pure and tested on Linux, from the log, the days, the words and the time.
- The countdown counts down in whole minutes, the same wording as the today screen ("ساعة و49 دقيقة"). The widget gets one entry a minute for the next hour, or up to the next Fajr if sooner (a new prayer day), then reloads.
- The app asks WidgetKit to reload whenever the log or the city changes, so a prayer logged in the app shows in the widget straight away.

## Testing

- Core: `WidgetStateTests` on the mockup's scene (Tuesday 10 Nov 2026, 3:20 PM Riyadh: Fajr on time, Dhuhr late, Asr due), before Maghrib, after Isha, all prayed, and the timeline dates.
- App: the widget views are also compiled into the app. A UI test opens a widget gallery (debug only, `-QawwamWidgets YES`) on the mockup scene and keeps Arabic and English screenshots for the PR.

## Boundaries

- Always: read only from the App Group, never write the log from the widget.
- Ask first: interactive widgets (App Intents), Live Activities, adhkar.
- Never: network calls from the widget.
