# Plan: home-screen widgets

From [SPEC-widgets.md](../../SPEC-widgets.md).

## Approach

- Core first: `WidgetState` (all wording) and the timeline dates, test-first on Linux. Shared names for the App Group, log file and first-day key move into `QawwamCore` so the app and the widget can't drift apart.
- Shared SwiftUI: `Theme` and the ring move to `Shared/`, compiled into both the app and the widget extension. The widget extension bundles the fonts too.
- Widget extension: one timeline provider that loads the log and settings from the App Group, two widgets (next prayer, today).
- App: reload widget timelines when the log or city changes; a debug-only gallery screen for screenshots.

## Order and risks

1. Core state and tests (Linux CI).
2. Shared views and widget extension (macOS CI build).
3. Gallery, UI test and screenshots.
Risk: fonts not registering in the extension; the screenshots come from the app, so check on a phone after signing.
