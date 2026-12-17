# Spec: widgets v2 (more widgets, a date on every widget)

Extends [SPEC-widgets.md](SPEC-widgets.md). Status: **approved, 2026-12-17** (Meshari: "الباقي تمام", with no countdown text).

## Asks (Meshari, 2026-12-17)

- More widgets. Widgets are the app's winning card, so they must be better.
- Every widget shows the date.
- No widget counts down in words ("باقي ساعة و49 دقيقة"): too much to read. The next adhan's time takes its place.

## Assumptions

1. "The date" means the Umm al-Qura Hijri date first (as on the today screen: "الثلاثاء 30 جمادى الأولى 1448 هـ") with the Gregorian date beside it ("10 نوفمبر 2026م"). Tiny lock-screen circles show the Hijri day and month only.
2. Arabic first, right to left, Western digits, IBM Plex Sans Arabic and Reem Kufi, the today screen's colours.
3. Every widget reads the same App Group data as today; nothing new is stored, except the farm picture (6).
4. The Prayed button (App Intent) stays on every home-screen widget that has room for it.
5. Prayer windows follow whatever `main` has when this is built (PR 25's Ibn Baz endings only move where the "now" marker sits).
6. The farm widgets show the real 3D farm. Widgets can't run SceneKit, so the app renders a snapshot of the farm into the App Group each time the log changes, and the widget shows that picture. Until a snapshot exists the widget falls back to today's flat plot grid.

## Widgets

| Widget | Sizes | Status | Shows |
|---|---|---|---|
| Next prayer | small, lock rectangular, lock inline | improved | Hijri date + weekday and Gregorian on top, the ring, the due/next prayer, countdown, previous and next adhan, Prayed button. Inline: "الثلاثاء 30 جمادى الأولى · العصر باقي 1:49". |
| Hijri date | small, lock circular | new | Weekday, the big Hijri day, the month and year, Gregorian date, and the next adhan. Deep green. |
| Today's palm | small | new | Today's palm drawn at its stage (0–5 prayers), the five-step growth bar, and a nudge: "صلِّ العصر لتكبر نخلتك". |
| Streak & week | small | new | The streak and the last seven days as five dots each (on time, late, due, upcoming, missed), today framed. |
| Today's prayers | medium, lock circular | improved | A full date line on top, the next prayer and Prayed button beside the five prayers, the due one highlighted. The circle shows the Hijri day under the count. |
| Prayer times | medium, lock rectangular | new | The five adhan times as cards with their status, the day's progress bar with a "now" marker, city, countdown to the next adhan. Deep green. |
| My farm | medium (new), large (improved) | | The 3D farm snapshot, palms and fruiting counts, the streak, today's stage and five prayer chips, the Prayed button. |
| Next adhan | lock circular | new | A gauge from the last adhan to the next, with the next one's name and time and the Hijri day. |

## Testing

- Core: new `WidgetState` fields (date lines, week dots, palm stage and nudge) test-first on Linux, on the mockup scene.
- App: the widget gallery gains every new widget; the UI tests check the date text on each and keep AR and EN screenshots for the PR.

## Boundaries

- Always: the widget writes the log only through `WidgetActions.markPrayed`.
- Ask first: Live Activities, adhkar widgets, interactive configuration (choosing a city per widget).
- Never: network calls from the widget.
