import XCTest

/// Opens the widget gallery on the mockup's scene (Tuesday 10 Nov 2026, 3:20 PM in Riyadh, Fajr on time,
/// Dhuhr late, Asr due), checks what the widgets say, and keeps a screenshot for the pull request.
@MainActor
final class WidgetTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String, locale: String, page: String = "home") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-FalahNow", "2026-11-10T12:20:00Z", "-FalahScene", "mockup", "-FalahWidgets", page,
        ]
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func keepScreenshot(_ app: XCUIApplication, name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testHomeWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(element(app, containing: "حان وقت العصر").waitForExistence(timeout: 10))
        // Every widget shows the date, and how long since the last adhan and until the next.
        XCTAssertTrue(element(app, containing: "30 جمادى الأولى").exists)
        XCTAssertTrue(element(app, containing: "10 نوفمبر").exists)
        XCTAssertTrue(element(app, containing: "صُلّيت 2 من 5 صلوات اليوم").exists)
        XCTAssertTrue(element(app, containing: "12 يومًا").exists)
        XCTAssertTrue(element(app, containing: "مضى على العصر").exists)
        XCTAssertTrue(element(app, containing: "باقي على المغرب").exists)
        XCTAssertTrue(element(app, containing: "نخلة اليوم").exists)
        XCTAssertTrue(element(app, containing: "صلِّ العصر لتكبر نخلتك").exists)
        XCTAssertTrue(element(app, containing: "بلا صلاة فائتة").exists)
        XCTAssertTrue(element(app, containing: "1448 هـ").exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "صلّيت العصر")).count >= 2)
        keepScreenshot(app, name: "widgets-ar")
    }

    func testHomeWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        XCTAssertTrue(element(app, containing: "Time for Asr").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "30 Jumada al-Ula").exists)
        XCTAssertTrue(element(app, containing: "10 Nov").exists)
        XCTAssertTrue(element(app, containing: "2 of 5 prayers prayed today").exists)
        XCTAssertTrue(element(app, containing: "12 days").exists)
        XCTAssertTrue(element(app, containing: "Prayed Asr").exists)
        XCTAssertTrue(element(app, containing: "Since Asr").exists)
        XCTAssertTrue(element(app, containing: "Until Maghrib").exists)
        XCTAssertTrue(element(app, containing: "Pray Asr to grow your palm").exists)
        keepScreenshot(app, name: "widgets-en")
    }

    func testFarmWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA", page: "farm")
        XCTAssertTrue(element(app, containing: "مزرعتي").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "15 مثمرة").exists)
        XCTAssertTrue(element(app, containing: "الثلاثاء 30 جمادى الأولى").exists)
        // Give the 3D farm picture time to render.
        sleep(3)
        keepScreenshot(app, name: "widgets-farm-ar")
    }

    func testFarmWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA", page: "farm")
        XCTAssertTrue(element(app, containing: "My farm").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "Tuesday 30 Jumada al-Ula").exists)
        sleep(3)
        keepScreenshot(app, name: "widgets-farm-en")
    }

    func testLockScreenWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA", page: "lock")
        XCTAssertTrue(element(app, containing: "30 جمادى الأولى · المغرب بعد").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "افتح فلاح لتبدأ").exists)
        keepScreenshot(app, name: "widgets-lock-ar")
    }

    func testMoreLockScreenWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA", page: "lock-more")
        XCTAssertTrue(element(app, containing: "باقي على المغرب").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "المرحلة 2 من 5").exists)
        XCTAssertTrue(element(app, containing: "12 يومًا").exists)
        keepScreenshot(app, name: "widgets-lock-more-ar")
    }

    func testMoreLockScreenWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA", page: "lock-more")
        XCTAssertTrue(element(app, containing: "Until Maghrib").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "Stage 2 of 5").exists)
        XCTAssertTrue(element(app, containing: "12 days").exists)
        keepScreenshot(app, name: "widgets-lock-more-en")
    }

    func testLockScreenWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA", page: "lock")
        XCTAssertTrue(element(app, containing: "30 Jumada al-Ula · Maghrib in").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "Open Falah to start").exists)
        keepScreenshot(app, name: "widgets-lock-en")
    }
}
