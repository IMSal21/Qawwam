# cloud-build tasks

Each task is verified in CI on the PR: the Linux core job and the new macOS job must both pass.

## Task 1: App skeleton and macOS build
- [x] `project.yml` (XcodeGen) with an iPhone app target `Falah` (bundle ID `com.imsal21.falah`, iOS 17) that depends on the local `FalahCore` package
- [x] `App/`: a SwiftUI app with an Arabic-first today screen listing today's five prayer times for Riyadh, using `PrayerTimesCalculator` and `Words`
- [x] `.github/workflows/ios.yml` on `macos-15`: install XcodeGen, generate, and build for the iOS Simulator without signing
- Files: `project.yml`, `App/FalahApp.swift`, `App/TodayView.swift`, `.github/workflows/ios.yml`, `.gitignore`
- Depends on: none

## Task 2: App tests
- [x] `AppTests` target with a test for the today screen's data (five rows, Arabic names, Riyadh times, الجمعة on a Friday)
- [x] The macOS job runs `xcodebuild test` on an iPhone simulator
- Files: `project.yml`, `App/TodayModel.swift`, `AppTests/TodayModelTests.swift`, `ios.yml`
- Depends on: 1

## Task 3: Screenshots on pull requests
- [x] `AppUITests` launches the app in Arabic and in English and attaches a screenshot of each main screen
- [x] The workflow exports the screenshots, pushes them to the `screenshots` branch, and comments them on the PR
- Files: `project.yml`, `AppUITests/ScreenshotTests.swift`, `ios.yml`
- Depends on: 2

## Checkpoint: Meshari checks screenshots from his phone
- [x] Both jobs green; Arabic and English screenshots visible in the PR comment

## Task 4: Widget extension and App Group
- [x] Empty widget extension target `FalahWidgets` (`com.imsal21.falah.widgets`) with one placeholder widget
- [x] App Group `group.com.imsal21.falah` declared on both targets
- Files: `project.yml`, `Widgets/FalahWidgets.swift`, entitlements files
- Depends on: 1

## Task 5: TestFlight (workflow written; first real run needs Meshari's account and secrets)
- [x] Signed release build with cloud-managed signing and the App Store Connect key from GitHub secrets (`testflight.yml`)
- [x] Upload to TestFlight on merge to main or by hand; skips with a notice until the secrets exist
- [ ] First build opens on Meshari's iPhone

## Task 6: Xcode 26 (Apple's upload rule since 28 April 2026)
- [x] Both macOS jobs on `macos-26` (Xcode 26); Firebase 13.3.0; screenshots on the 6.9-inch iPhone 17 Pro Max
- Files: `.github/workflows/testflight.yml`
- Depends on: 1–4 and Meshari's account and secrets
