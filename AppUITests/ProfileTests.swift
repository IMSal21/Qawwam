import XCTest

/// Opens ملفي on the mockup's scene, checks it, keeps screenshots, and changes the city.
@MainActor
final class ProfileTests: XCTestCase {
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

    /// Swipes up until `element` can be tapped. The save card makes the page longer than one swipe.
    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable)
    }

    func testProfileInArabicAndChangingTheCity() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()

        XCTAssertTrue(app.staticTexts["مكافأة 30 يومًا بعد 18 يومًا"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["السلسلة"].exists)
        XCTAssertTrue(app.staticTexts["هذا الأسبوع"].exists)
        XCTAssertTrue(app.staticTexts["الأوسمة"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["وسام 3 أيام: حصلت عليه، فتح البئر"].exists)
        keepScreenshot(app, name: "profile-ar")

        let row = app.buttons["city-row"]
        scroll(app, to: app.descendants(matching: .any)["support-row"])
        XCTAssertTrue(app.descendants(matching: .any)["privacy-row"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["support-row"].label.contains("الدعم والتواصل"))
        keepScreenshot(app, name: "profile-settings-ar")
        row.tap()
        XCTAssertTrue(app.staticTexts["أين تسكن؟"].waitForExistence(timeout: 5))
        keepScreenshot(app, name: "city-sheet-ar")
        let search = app.textFields["city-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("جده")
        app.buttons["جدة"].tap()

        XCTAssertTrue(app.buttons["city-row"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["city-row"].label.contains("جدة"))
        app.tabBars.buttons["اليوم"].tap()
        let jeddah = NSPredicate(format: "label CONTAINS %@", "جدة")
        XCTAssertTrue(app.staticTexts.matching(jeddah).firstMatch.waitForExistence(timeout: 5))
    }

    func testProfileInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        XCTAssertTrue(app.tabBars.buttons["Profile"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["30-day bonus in 18 days"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This week"].exists)
        keepScreenshot(app, name: "profile-en")
        scroll(app, to: app.descendants(matching: .any)["support-row"])
        XCTAssertTrue(app.descendants(matching: .any)["privacy-row"].label.contains("Privacy Policy"))
        keepScreenshot(app, name: "profile-settings-en")
        app.buttons["city-row"].tap()
        XCTAssertTrue(app.staticTexts["Where do you live?"].waitForExistence(timeout: 5))
        keepScreenshot(app, name: "city-sheet-en")
    }

    func testSwitchingTheLanguageInTheSettings() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()
        let english = app.buttons["language-en"]
        XCTAssertTrue(english.waitForExistence(timeout: 5))
        scroll(app, to: english)
        XCTAssertTrue(app.buttons["language-ar"].isSelected)
        keepScreenshot(app, name: "lang-settings-ar")

        english.tap()
        XCTAssertTrue(app.tabBars.buttons["Profile"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["language-en"].isSelected)
        XCTAssertTrue(app.buttons["city-row"].label.contains("Riyadh"))
        keepScreenshot(app, name: "lang-settings-en")
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Riyadh")).firstMatch
            .waitForExistence(timeout: 5))

        app.tabBars.buttons["Profile"].tap()
        scroll(app, to: app.buttons["language-ar"])
        app.buttons["language-ar"].tap()
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["language-ar"].isSelected)
    }
}
