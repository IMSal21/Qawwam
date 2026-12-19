import XCTest

/// Opens the app on the mockup's scene (Tuesday 10 Nov 2026, 3:20 PM in Riyadh, Fajr on time, Dhuhr late,
/// Asr due), checks the main screen with its farm, and keeps a screenshot for the pull request.
@MainActor
final class ScreenshotTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String, locale: String, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-FalahNow", "2026-11-10T12:20:00Z", "-FalahScene", "mockup",
        ] + extra
        app.launch()
        return app
    }

    private func keepScreenshot(_ app: XCUIApplication, name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// A prayer's status as the strip reads it out.
    private func status(_ app: XCUIApplication, _ id: String) -> String {
        // Drop the bidi isolate marks (U+2066 to U+2069) that newer SwiftUI can put around values in Arabic.
        let value = app.buttons[id].value as? String ?? ""
        return value.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) }.map(String.init).joined()
    }

    /// Fails when `element` ends under the floating tab bar, which hides it on a shorter phone.
    private func assertClearsTabBar(_ app: XCUIApplication, _ element: XCUIElement, file: StaticString = #filePath,
                                    line: UInt = #line) {
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.exists, file: file, line: line)
        XCTAssertLessThanOrEqual(element.frame.maxY, bar.frame.minY, "\(element) is under the tab bar",
                                 file: file, line: line)
    }

    func testTodayInArabic() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.staticTexts["حان وقت العصر"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["تكبر نخلتك للمرحلة 3 · +10"].exists)
        XCTAssertTrue(app.staticTexts["12 يومًا"].exists)
        XCTAssertTrue(app.staticTexts["12 يومًا متتالية"].exists)
        XCTAssertTrue(app.staticTexts["الفناء بعد 18 يومًا"].exists)
        XCTAssertTrue(app.buttons["صلّيت"].exists)
        XCTAssertFalse(app.tabBars.buttons["المزرعة"].exists)
        assertClearsTabBar(app, app.staticTexts["الفناء بعد 18 يومًا"])
        sleep(5)  // let the 3D farm render and its palms grow in
        keepScreenshot(app, name: "today-ar")
    }

    func testTodayInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        XCTAssertTrue(app.staticTexts["Time for Asr"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Grows to stage 3 · +10"].exists)
        XCTAssertTrue(app.staticTexts["12 days in a row"].exists)
        XCTAssertTrue(app.buttons["Prayed"].exists)
        sleep(3)
        keepScreenshot(app, name: "today-en")
    }

    func testPrayingAsrGrowsTodaysPalm() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.buttons["صلّيت"].waitForExistence(timeout: 10))
        XCTAssertTrue(status(app, "prayer-asr").hasPrefix("حان وقتها"))

        app.buttons["صلّيت"].tap()

        // The farm rebuilds as the palm grows, which can hold the main thread for a moment on a slow simulator.
        XCTAssertTrue(app.staticTexts["نمت نخلتك! المرحلة 3 من 5"].waitForExistence(timeout: 5))
        keepScreenshot(app, name: "today-ar-after")
        XCTAssertTrue(app.staticTexts["التالي: المغرب"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["صلاتان وتكتمل نخلة اليوم"].exists)
        XCTAssertEqual(status(app, "prayer-asr"), "في وقتها")
        XCTAssertFalse(app.buttons["صلّيت"].exists)
    }

    func testTappingAPrayerOpensItsSheet() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.buttons["prayer-fajr"].waitForExistence(timeout: 10))

        app.buttons["prayer-fajr"].tap()

        let undo = app.buttons["تراجع عن تسجيل الفجر"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        keepScreenshot(app, name: "prayer-sheet-ar")
        undo.tap()
        XCTAssertTrue(app.buttons["prayer-fajr"].waitForExistence(timeout: 5))
        XCTAssertTrue(status(app, "prayer-fajr").hasPrefix("لم تُسجَّل"))
    }

    func testUpcomingPrayersCantBeOpened() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.buttons["prayer-maghrib"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["prayer-maghrib"].isEnabled)
    }

    func testTappingAPalmZoomsInOnIt() {
        for (language, locale, status, dayCardButton) in [
            ("ar", "ar_SA", "نبتة تنمو · المرحلة 2 من 5", "صلّيت العصر"),
            ("en", "en_SA", "Growing · stage 2 of 5", "Prayed Asr"),
        ] {
            let app = launch(language: language, locale: locale, extra: ["-FalahFocus", "today"])
            XCTAssertTrue(app.staticTexts[status].waitForExistence(timeout: 10))
            // The summary has no pray button of its own; the action card below is the one place to log.
            XCTAssertFalse(app.buttons[dayCardButton].exists)
            sleep(2)  // let the camera finish its flight
            // The hero grows while a palm is open, but never pushes the prayers' times under the tab bar.
            assertClearsTabBar(app, app.buttons["prayer-isha"])
            keepScreenshot(app, name: "palm-zoom-\(language)")
            app.terminate()
        }
    }
}
