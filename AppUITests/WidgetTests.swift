import XCTest

/// Opens the widget gallery on the mockup's scene (Tuesday 10 Nov 2026, 3:20 PM in Riyadh, Fajr on time,
/// Dhuhr late, Asr due), checks what the widgets say, and keeps a screenshot for the pull request.
@MainActor
final class WidgetTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String, locale: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-QawwamNow", "2026-11-10T12:20:00Z", "-QawwamScene", "mockup", "-QawwamWidgets", "YES",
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

    func testWidgetsInArabic() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(element(app, containing: "حان وقت العصر").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "باقي ساعة و").exists)
        XCTAssertTrue(element(app, containing: "صُلّيت 2 من 5 صلوات اليوم").exists)
        XCTAssertTrue(element(app, containing: "12 يومًا").exists)
        XCTAssertTrue(element(app, containing: "المغرب").exists)
        XCTAssertTrue(element(app, containing: "افتح فلاح لتبدأ").exists)
        keepScreenshot(app, name: "widgets-ar")
    }

    func testWidgetsInEnglish() {
        let app = launch(language: "en", locale: "en_SA")
        XCTAssertTrue(element(app, containing: "Time for Asr").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, containing: "left").exists)
        XCTAssertTrue(element(app, containing: "2 of 5 prayers prayed today").exists)
        XCTAssertTrue(element(app, containing: "12 days").exists)
        XCTAssertTrue(element(app, containing: "Open Falah to start").exists)
        keepScreenshot(app, name: "widgets-en")
    }
}
