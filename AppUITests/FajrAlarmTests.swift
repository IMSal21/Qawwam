import XCTest

/// Opens المنبّه والأذان from the profile (and the Fajr streak card) on the mockup's scene, turns it on, picks a time, and keeps screenshots.
@MainActor
final class FajrAlarmTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String, locale: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-FalahNow", "2026-11-10T12:20:00Z", "-FalahScene", "mockup",
        ]
        app.launch()
        return app
    }

    private func keepScreenshot(_ app: XCUIApplication, name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func openAlarm(_ app: XCUIApplication, tab: String) {
        XCTAssertTrue(app.tabBars.buttons[tab].waitForExistence(timeout: 10))
        app.tabBars.buttons[tab].tap()
        let row = app.buttons["fajr-alarm-row"]
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }
        row.tap()
    }

    private func turnOn(_ app: XCUIApplication) {
        let toggle = app.switches["fajr-alarm-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        // The switch itself, at the trailing edge, not the label.
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        XCTAssertTrue(app.descendants(matching: .any)["fajr-alarm-next"].waitForExistence(timeout: 5))
    }

    func testFajrAlarmInArabic() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()
        // The Fajr streak card opens the screen too.
        app.buttons["fajr-streak-card"].tap()
        XCTAssertTrue(app.staticTexts["المنبّه والأذان"].waitForExistence(timeout: 5))
        let adhan = app.switches["adhan-toggle"]
        adhan.switches.firstMatch.exists ? adhan.switches.firstMatch.tap() : adhan.tap()
        XCTAssertEqual(adhan.value as? String, "1")
        app.buttons["fajr-alarm-test"].tap()
        XCTAssertTrue(app.staticTexts["fajr-alarm-test-set"].waitForExistence(timeout: 5))
        turnOn(app)
        XCTAssertTrue(app.descendants(matching: .any)["fajr-alarm-next"].label.contains("المنبّه القادم: الأربعاء"))
        app.buttons["fajr-choice-0"].tap()
        XCTAssertTrue(app.buttons["fajr-choice-0"].isSelected)
        keepScreenshot(app, name: "fajr-alarm-ar")
    }

    func testFajrAlarmInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        openAlarm(app, tab: "Profile")
        XCTAssertTrue(app.staticTexts["Alarm and adhan"].waitForExistence(timeout: 5))
        turnOn(app)
        XCTAssertTrue(app.descendants(matching: .any)["fajr-alarm-next"].label.contains("Next alarm: Wednesday"))
        keepScreenshot(app, name: "fajr-alarm-en")
    }
}
