import XCTest

/// The account on ملفي and حسابي, with the cloud kept in memory. Keeps screenshots for the pull request.
@MainActor
final class AccountTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String, locale: String, signedIn: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-QawwamNow", "2026-11-10T12:20:00Z", "-QawwamScene", "mockup",
        ]
        if signedIn { app.launchArguments += ["-QawwamSignedIn", "YES"] }
        app.launch()
        return app
    }

    private func keepScreenshot(_ app: XCUIApplication, name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testSigningInFromTheProfile() {
        let app = launch(language: "ar", locale: "ar_SA", signedIn: false)
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()
        XCTAssertTrue(app.staticTexts["احفظ تقدمك"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["sign-in-apple"].exists)
        XCTAssertFalse(app.buttons["sign-in-google"].exists)

        app.buttons["sign-in-apple"].tap()

        XCTAssertTrue(app.buttons["account-row"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["احفظ تقدمك"].exists)
    }

    func testSignedInProfileAndAccountPageInArabic() {
        let app = launch(language: "ar", locale: "ar_SA", signedIn: true)
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()
        let row = app.buttons["account-row"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["محفوظ · آخر حفظ قبل دقيقتين"].exists)
        keepScreenshot(app, name: "profile-signed-in-ar")

        row.tap()
        XCTAssertTrue(app.staticTexts["حسابي"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["a•••@icloud.com"].exists)
        XCTAssertTrue(app.staticTexts["قبل دقيقتين"].exists)
        keepScreenshot(app, name: "account-ar")

        app.buttons["sign-out"].tap()
        XCTAssertTrue(app.staticTexts["احفظ تقدمك"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["city-row"].exists)
    }

    func testDeletingTheAccountAsksFirst() {
        let app = launch(language: "ar", locale: "ar_SA", signedIn: true)
        XCTAssertTrue(app.tabBars.buttons["ملفي"].waitForExistence(timeout: 10))
        app.tabBars.buttons["ملفي"].tap()
        app.buttons["account-row"].tap()
        XCTAssertTrue(app.buttons["delete-account"].waitForExistence(timeout: 5))

        app.buttons["delete-account"].tap()
        let alert = app.alerts["حذف الحساب؟"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["إلغاء"].tap()
        XCTAssertTrue(app.staticTexts["حسابي"].exists)

        app.buttons["delete-account"].tap()
        app.alerts["حذف الحساب؟"].buttons["حذف"].tap()
        XCTAssertTrue(app.staticTexts["احفظ تقدمك"].waitForExistence(timeout: 5))
    }

    func testSignedInScreensInEnglish() {
        let app = launch(language: "en", locale: "en_SA", signedIn: true)
        XCTAssertTrue(app.tabBars.buttons["Profile"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.buttons["account-row"].waitForExistence(timeout: 5))
        keepScreenshot(app, name: "profile-signed-in-en")
        app.buttons["account-row"].tap()
        XCTAssertTrue(app.staticTexts["My account"].waitForExistence(timeout: 5))
        keepScreenshot(app, name: "account-en")
    }
}
