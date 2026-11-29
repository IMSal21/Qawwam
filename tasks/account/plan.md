# Plan: account (sign-in and backup)

From [SPEC-account.md](../../SPEC-account.md), approved 2026-11-29.

## Approach

- **Core first, test-first on Linux.** The merge rule, the account types, the `AccountService` protocol and `AccountState` (every word on the save card, the account row and حسابي) live in `QawwamCore`, so they are tested on Linux in about a minute.
- **The app uses a fake service now.** `FakeAccountService` keeps the "cloud" in memory. Tests and the demo scenes use it. The real Apple, Google and Firebase service is a separate task in the last stage, with the Apple account.
- **`TodayStore` owns the account.** Signing in merges the logs and takes the cloud city; every log change saves while signed in; signing out and deleting keep the phone's log.
- **Release builds hide the buttons** until the real service exists (spec assumption 7), behind one flag.

## Order and risks

1. Merge rule and account types (task 1). Risk: losing a prayer when both sides have it; tests cover each case.
2. Words and `AccountState` (task 2). Risk: Arabic wording for "آخر حفظ قبل دقيقتين / ساعة"; the counted-noun helpers cover it.
3. `TodayStore` with the fake service (task 3).
4. Onboarding step 4 (task 4). Risk: breaking onboarding; its UI tests guard it and change from 3 to 4 steps.
5. The profile card, row and حسابي, with screenshots (task 5).
6. Last stage, not now: the real service (task 6).

## Checkpoints

- After task 2: Linux and macOS jobs green.
- After task 5: Meshari compares the screenshots with the design. Then the PR is ready to merge.
- Task 6 starts only with the Apple Developer account, as the last step before TestFlight.
