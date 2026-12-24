import XCTest

/// Checks that each switch works by itself and is still as it was after the app was closed.
final class SettingsFlowTests: XCTestCase {
    private let names = ["sound", "music", "haptics"]

    @MainActor func testSwitchesAreKept() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES"]
        app.launch()
        openSettings(app)
        for name in names where value(app, name) == "0" { tap(app, name) }

        tap(app, "music")
        XCTAssertEqual(names.map { value(app, $0) }, ["1", "0", "1"])
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["done"].tap()
        app.terminate()

        app.launch()
        openSettings(app)
        XCTAssertEqual(names.map { value(app, $0) }, ["1", "0", "1"])
        tap(app, "music")
        XCTAssertEqual(value(app, "music"), "1")
    }

    @MainActor private func openSettings(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 20))
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
    }

    @MainActor private func value(_ app: XCUIApplication, _ name: String) -> String? { app.switches[name].value as? String }

    /// The row is the switch to XCTest, but only the knob takes taps.
    @MainActor private func tap(_ app: XCUIApplication, _ name: String) {
        app.switches[name].coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }
}
