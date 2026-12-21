# Spec: Fajr alarm

Module `fajr-alarm` from [CAPABILITY-MAP.md](CAPABILITY-MAP.md). Status: **asked for by Meshari, 2026-12-18**
("ابدا فيها اجل", on the plan: a real alarm with AlarmKit, before Fajr by X minutes or at the adhan, scheduled from
Umm al-Qura times, a «صلّيت» button, and a time-sensitive notification on older iOS).

## Objective

Waking for Fajr is the hardest prayer to keep, and the Fajr streak is one of the app's two streaks. Falah sets a
real alarm for Fajr every day, worked out from the day's Umm al-Qura time in the user's city, so the user never has
to move a clock alarm as Fajr shifts through the year.

Success: with the alarm on, the phone rings at the chosen time every day for the next two weeks, through silent
mode and Focus, with no further action, and the time follows the city and the season.

## Assumptions

1. **AlarmKit from iOS 26.1.** AlarmKit came in iOS 26.0, but the alert API without a custom stop button (the one
   that isn't deprecated) is 26.1. The app still supports iOS 18, so iOS 18.0 to 26.0 get the fallback (6).
2. **No new entitlement.** AlarmKit needs only `NSAlarmKitUsageDescription` in Info.plist. There is no AlarmKit
   entitlement. The fallback's time-sensitive notifications add the
   `com.apple.developer.usernotifications.time-sensitive` entitlement, which automatic signing adds to the App ID.
3. **Two weeks ahead.** Fajr moves by up to a minute a day, so one repeating alarm can't follow it. The app schedules
   one fixed-date alarm per day for the next 14 prayer days, and tops the list up every time the app opens, the city
   changes or the setting changes. Someone who doesn't open the app for two weeks loses the alarm, and the settings
   screen shows until when it is set.
4. **The alarm's buttons are Stop and Snooze (10 minutes by default; the user picks 5, 10, 15 or 20).** AlarmKit gives one button besides Stop. Snooze matters
   more for waking than logging, so «صلّيت» lives in a follow-up notification instead (5).
5. **«صلّيت الفجر؟» notification.** On each alarm day, 20 minutes after the adhan (and only while that is before
   sunrise), a notification asks whether Fajr was prayed, with a «صلّيت» action that logs Fajr through the same code
   as the widget's button (`WidgetActions.markPrayed`). A day whose Fajr is already logged gets no such notification.
6. **Older iOS:** a time-sensitive notification at the alarm time with the default sound, plus the follow-up in 5. It
   shows through Focus when the user allows time-sensitive alerts, but it doesn't ring in silent mode, and the screen
   says so.
7. **Sound:** the system alarm sound. An adhan sound needs a recording Falah has the right to ship; that is a later
   step.
8. Times are Saudi time and Umm al-Qura, like the rest of the app, including the user's Fajr adjustment if one is
   ever set.

## Behaviour

| Setting | Values | Default |
|---|---|---|
| Fajr alarm | on, off | off |
| When | 60, 45, 30, 20, 15 or 10 minutes before the adhan, at the adhan, or 5 or 10 minutes after it (for mosques whose iqamah is late; Meshari, 2026-12-18) | 15 minutes before |

- Turning the alarm on asks for alarm permission (AlarmKit) or notification permission (fallback). If it is refused,
  the alarm stays off and the screen offers a button to the app's page in Settings.
- The plan is worked out in FalahCore: for each of the next 14 prayer days, the alarm fires at Fajr minus the chosen
  minutes. A time that has already passed is skipped. Each alarm's id comes from its fire minute, so a moved time
  gives a new id: the app cancels the alarms that aren't in the new plan and schedules the ones that are missing.
  An alarm that is ringing or snoozed is never cancelled by a reschedule.
- The alarm's title: «الفجر 4:58 ص» at the adhan, «الفجر بعد 15 دقيقة · 4:58 ص» before it, «أذّن الفجر قبل 5 دقائق · 4:58 ص» after it.
- The settings screen shows the next alarm: «المنبّه القادم: الجمعة 4:43 ص»; and until when the alarm is set.

## Where it lives

```
FalahCore/Sources/FalahCore/FajrAlarm/FajrAlarm.swift        → settings, the plan, ids (pure, tested on Linux)
FalahCore/Sources/FalahCore/Localization/FajrAlarmWords.swift → Arabic and English words
Shared/FajrAlarmMetadata.swift                               → AlarmKit metadata, shared by the app and widgets
App/FajrAlarm/FajrAlarmScheduler.swift                       → AlarmKit and notification schedulers
App/FajrAlarm/FajrAlarmView.swift                            → the settings screen, opened from the profile
Widgets/FajrAlarmLiveActivity.swift                          → the snooze countdown on the lock screen
```

The settings screen is a row in the profile's settings, under the city. Nothing on the main screen changes (other
work is open on HomeView, HomeCards and FarmSceneView).

## Testing

- Core, test-first on Linux CI: settings save and load and reject unknown values; the plan's times match the
  calculator's Fajr minus the offset for 14 days; past times are skipped; ids are stable for a time and change
  when it moves; the diff between scheduled and wanted ids; follow-up notifications skip logged days and times
  after sunrise; Arabic and English words.
- App (macOS CI): the settings view model saves the setting and asks the scheduler for the plan; UI test opens the
  screen from the profile and takes AR and EN screenshots.
- On a phone (Meshari): the alarm rings in silent mode; snooze; the «صلّيت» action logs Fajr.

## Boundaries

- Always: schedule only from the FalahCore plan; log Fajr only through `WidgetActions.markPrayed`.
- Ask first: an adhan sound file, alarms for other prayers, a Live Activity beyond the snooze countdown.
- Never: network calls; cancel an alarm that is ringing or snoozed.

## Adhan notifications (Meshari, 2026-12-18)

"I would like to add a small notification for each prayer when its adhan comes." The app had no reminders before.

- A switch «تنبيه عند كل أذان» on the same screen, renamed «المنبّه والأذان». Off by default; turning it on asks
  for notification permission.
- At each of the five adhans: «حان وقت العصر» (Friday's Dhuhr is «حان وقت الجمعة») with «3:05 م · حيّ على الصلاة»
  and the default sound. No button (Meshari: "الاشعار حق تنبيه الاذان ما يكون في صليت").
- An hour after the adhan, if the prayer isn't logged: «صلّيت العصر؟» with a «صلّيت» button that logs it through
  `MarkPrayedIntent`. It comes earlier if the hour would be within 10 minutes of the prayer's time ending (Fajr's
  sunrise), and Fajr gets none on days the Fajr alarm's own «صلّيت الفجر؟» covers. Logging a prayer removes its
  reminder.
- Three days ahead (up to 30 notifications), because iOS keeps at most 64 pending and the Fajr alarm's follow-ups
  and fallback take up to 28. Topped up whenever the alarm is.
- The screen is now the first row of the profile's settings, and the Fajr streak card opens it too (Meshari found
  the row at the bottom of the profile hard to see).

## Alarm sound (Meshari, 2026-12-19)

The alarm plays the opening takbirs of the adhan at Masjid al-Haram (27.5 s,
`App/Sounds/adhan-haram.caf`, mono 44.1 kHz PCM, with a short fade-out).

- Source: Wikimedia Commons, "Adhan, Great Mosque of Mecca - Jan 21, 2013.webm",
  recorded by Seyfula Islam, first published on YouTube (KYi-PuOqVnA) under CC BY.
- Licence: CC BY 3.0, confirmed by a Commons licence review (MZaplotnik, 2018-07-19).
- Credit: shown on the alarm screen (`Words.fajrAlarmSoundCredit`), as CC BY requires.
- Caveat: the muezzin's performer rights are not separately cleared.
- AlarmKit plays it via `AlertSound.named("adhan-haram.caf")`; the fallback
  notification uses the same file. If the file is missing, both use the default sound.

## Ringing screen (Meshari, 2026-12-19)

- The ringing alarm's title is «حيّ على الفلاح» (`Words.fajrAlarmRingTitle`), for real and test alarms.
- The snooze button says how long it waits: «غفوة 10 دقائق». Its text is white, because AlarmKit fills
  the button with the tint colour (palm on palm showed a blank green pill).
- The user picks the snooze length (5, 10, 15 or 20 minutes, default 10) under «مدة الغفوة». The length
  is part of each alarm's id, so changing it replaces the scheduled alarms.
- A snoozed alarm's Live Activity (lock screen and the expanded Dynamic Island) has an «إيقاف» button
  (`StopFajrAlarmIntent`, `AlarmManager.stop(id:)`), so it can be stopped before it rings again.

## «صلّيت؟» only when the prayer isn't logged (Meshari, 2026-12-21)

"لاني الحين استخدمه وقاعد يرسل لي حتى لو اني مسجل الصلاة". The reminders were only removed when the app
worked the plan out again, which doesn't happen when a prayer is logged from a widget or a notification's
«صلّيت» button while the app is closed, so the reminder still came.

- Logging a prayer anywhere (the app, a widget, a notification's «صلّيت») withdraws its «صلّيت …؟» reminder and,
  for Fajr, the alarm's «صلّيت الفجر؟», pending or already on the lock screen
  (`AdhanNotice.followUpIdentifiers`, `Shared/PrayedFollowUps.swift`).
- Reschedules run one at a time and only the latest, so an older one can't put back a reminder for a prayer
  just logged. Undoing a log still brings its reminder back through the reschedule.
