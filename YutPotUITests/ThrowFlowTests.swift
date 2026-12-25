import XCTest

/// Checks that shake and button really run the whole flow in the app. Rules, detection and
/// physics are tested in YutPotKit.
final class ThrowFlowTests: XCTestCase {
    private let results = ["빽도", "도", "개", "걸", "윷", "모"]

    override func setUp() { continueAfterFailure = false }

    @MainActor func testTwoButtonThrowsMakeAResult() {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-throwInput", "shake"]
        app.launch()
        app.buttons["start"].tap()
        let button = app.buttons["throw"], status = app.staticTexts["status"]
        XCTAssertTrue(button.waitForExistence(timeout: 20))
        attach(app, "1 open")

        button.tap()
        wait(for: button, toBeEnabledWithin: 20)
        let first = status.label
        XCTAssertTrue(first.hasPrefix("첫 번째"), first)
        attach(app, "2 first pair")

        button.tap()
        XCTAssertFalse(button.isEnabled)
        XCTAssertEqual(status.label, first, "the first pair stays up while the second rolls")
        attach(app, "3 second pair rolling")
        wait(for: [expectation(for: NSPredicate(format: "label IN %@", results), evaluatedWith: status)], timeout: 20)
        attach(app, "4 result")
    }

    @MainActor func testTwoShakesMakeAResult() {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-replayShake", "2", "-throwInput", "shake"]
        app.launch()
        app.buttons["start"].tap()
        let status = app.staticTexts["status"]
        let done = expectation(for: NSPredicate(format: "label IN %@", results), evaluatedWith: status)
        wait(for: [done], timeout: 40)
        attach(app, "result by shaking")
    }

    /// The button that opened it goes away when a move is due.
    @MainActor func testTheGuideStaysOpenWhenAResultLands() {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-throwInput", "shake"]
        app.launch()
        app.buttons["start"].tap()
        let button = app.buttons["throw"]
        XCTAssertTrue(button.waitForExistence(timeout: 20))
        button.tap()
        wait(for: button, toBeEnabledWithin: 20)
        button.tap()
        app.buttons["input"].tap()
        XCTAssertTrue(app.buttons["guide start"].waitForExistence(timeout: 5))
        sleep(6)
        XCTAssertTrue(app.buttons["guide start"].isHittable)
        attach(app, "guide after a result")
        app.buttons["close guide"].tap()
        XCTAssertTrue(results.contains(app.staticTexts["status"].label), app.staticTexts["status"].label)
    }

    @MainActor private func wait(for button: XCUIElement, toBeEnabledWithin seconds: Double) {
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: button)], timeout: seconds)
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
