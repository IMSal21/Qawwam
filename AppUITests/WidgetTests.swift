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
        // Asr runs until the sun yellows, under an hour after the scene's 3:20 PM.
        XCTAssertTrue(element(app, containing: "باقي ").exists)
        XCTAssertTrue(element(app, containing: "صُلّيت 2 من 5 صلوات اليوم").exists)
        XCTAssertTrue(element(app, containing: "12 يومًا").exists)
        XCTAssertTrue(element(app, containing: "السابق: العصر").exists)
        XCTAssertTrue(element(app, containing: "التالي: المغرب").exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "صلّيت العصر")).count >= 3)
        XCTAssertTrue(element(app, containing: "مزرعتي").exists)
        XCTAssertTrue(element(app, containing: "15 مثمرة").exists)
        keepScreenshot(app, name: "widgets-ar")
    }

    func testHomeWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        XCTAssertTrue(element(app, containing: "Time for Asr").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "left").exists)
        XCTAssertTrue(element(app, containing: "2 of 5 prayers prayed today").exists)
        XCTAssertTrue(element(app, containing: "12 days").exists)
        XCTAssertTrue(element(app, containing: "Prayed Asr").exists)
        XCTAssertTrue(element(app, containing: "Previous: Asr").exists)
        XCTAssertTrue(element(app, containing: "Next: Maghrib").exists)
        XCTAssertTrue(element(app, containing: "My farm").exists)
        keepScreenshot(app, name: "widgets-en")
    }

    func testLockScreenWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA", page: "lock")
        XCTAssertTrue(element(app, containing: "حان وقت العصر").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "افتح فلاح لتبدأ").exists)
        keepScreenshot(app, name: "widgets-lock-ar")
    }

    func testLockScreenWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA", page: "lock")
        XCTAssertTrue(element(app, containing: "Time for Asr").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "Open Falah to start").exists)
        keepScreenshot(app, name: "widgets-lock-en")
    }
}
