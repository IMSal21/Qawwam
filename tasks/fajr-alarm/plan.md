# Plan: Fajr alarm

From [SPEC-fajr-alarm.md](../../SPEC-fajr-alarm.md).

1. Core: `FajrAlarmSettings` and `FajrAlarmPlan` (14 days of alarms from Umm al-Qura Fajr, follow-ups, stable ids,
   the diff against what is scheduled), test-first on Linux CI.
2. Core: Arabic and English words, test-first.
3. App: schedulers (AlarmKit from iOS 26.1, time-sensitive notifications before it), the controller, and the
   «صلّيت» notification action through `MarkPrayedIntent`.
4. App: the settings screen from the profile, rescheduling when the app opens, the city changes, the day changes or
   Fajr is logged.
5. Widgets: the snooze countdown Live Activity AlarmKit needs.
6. Tests: controller tests with a fake scheduler, a UI test with AR and EN screenshots.

Risk: AlarmKit can't be tried in CI; the alarm ringing in silent mode, snooze and the «صلّيت» action need a phone.
