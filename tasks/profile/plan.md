# Plan: profile screen

From [SPEC-profile.md](../../SPEC-profile.md), approved 2026-11-28.

## Approach

- **Core first, test-first on Linux.** `ProfileState` works out every word and number on the screen from `Scoring.score` and `Farm.week`: level card, streak cards, next bonus, the week's bars and spoken lines, badges and the city row. The week's bars reuse the same per-prayer segment type as the farm's chips, so colours match across screens.
- **The app only lays it out.** `ProfileView` replaces the placeholder tab. The city row opens a `CityPickerView`, which is onboarding's step 2 pulled out into its own view so both places share it.
- **Changing the city** goes through `TodayStore.changeCity(_:)`, which saves it and refreshes. The streak and first day stay as they are.

## Order and risks

1. Words and state (tasks 1 and 2). Risk: Arabic plurals for "يوماً / أيام" and points. The existing counted-noun helpers cover them.
2. City picker shared with onboarding (task 3). Risk: breaking onboarding; its UI tests guard it.
3. The screen, its UI test and screenshots (task 4).

## Checkpoints

- After task 2: Linux and macOS jobs green.
- After task 4: Meshari compares the Arabic screenshot with the mockup.
