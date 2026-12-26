import XCTest

/// The two questions, and where their answers can be changed later.
final class SignalFlowTests: XCTestCase {
    /// `-asks YES` shows the question that a release always shows.
    @MainActor func testTheFirstStartAsksAndTheSettingsKnowTheAnswer() {
        continueAfterFailure = false
        for (button, value) in [("do not send", "0"), ("send", "1")] {
            let app = XCUIApplication()
            app.launchArguments = ["-firstLaunch", "YES", "-asks", "YES"]
            app.launch()
            XCTAssertTrue(app.buttons[button].waitForExistence(timeout: 20))
            sleep(1)
            keep(app, "usage question")
            // Neither answer is made to look like the right one.
            let (no, yes) = (app.buttons["do not send"].frame, app.buttons["send"].frame)
            XCTAssertEqual(no.width, yes.width, accuracy: 1)
            XCTAssertEqual(no.height, yes.height, accuracy: 1)
            app.buttons[button].tap()
            XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 10), "the first match is there")
            app.buttons["settings"].tap()
            XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
            app.swipeUp()
            XCTAssertTrue(app.switches["usage"].waitForExistence(timeout: 5))
            app.swipeUp()
            keep(app, "settings")
            XCTAssertEqual(app.switches["usage"].value as? String, value)
            app.terminate()
        }
    }

    @MainActor func testTheEndOfAMatchOffersNotifications() {
        continueAfterFailure = false
        let home = ["geol", "gae", "geol", "geol"].map { "\($0) backDo " }.joined()
        let app = XCUIApplication()
        app.launchArguments = ["-firstLaunch", "YES", "-sides", "2", "-pieces", "2", "-playResults", "\(home) do backDo \(home) | geol"]
        app.launch()
        XCTAssertTrue(app.buttons["finish-0"].waitForExistence(timeout: 20))
        app.buttons["finish-0"].tap()
        app.buttons["confirm"].tap()
        XCTAssertTrue(app.buttons["leave"].waitForExistence(timeout: 10))
        sleep(2)
        XCTAssertFalse(app.buttons["get notices"].exists, "not over the victory")
        app.buttons["leave"].tap()
        XCTAssertTrue(app.buttons["get notices"].waitForExistence(timeout: 10))
        sleep(1)
        keep(app, "notice question")
        app.buttons["get notices"].tap()
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 5) { alert.buttons.element(boundBy: alert.buttons.count - 1).tap() }
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 10))
        app.tabBars.buttons.element(boundBy: 1).tap()
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertEqual(["news", "match", "fortune"].map { app.switches["notice-\($0)"].value as? String }, ["1", "1", "0"])
        app.switches["notice-fortune"].coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertTrue(app.datePickers["notice time"].waitForExistence(timeout: 5))
        keep(app, "settings with notices")
    }

    @MainActor private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
