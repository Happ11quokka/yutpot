import XCTest

/// Runs the fortune from its entry to the share sheet and the list of past ones. Which fortune
/// belongs to which tosses is tested in YutPotKit.
final class FortuneFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testThreeThrowsGiveAFortuneThatIsKeptUntilDeleted() {
        var app = open()
        clearPast(app)
        let button = app.buttons["throw"]
        attach(app, "1 open")
        for i in 1...3 {
            wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: button)], timeout: 30)
            button.tap()
            if i == 2 { attach(app, "2 rolling") }
        }
        let line = app.staticTexts["line"]
        XCTAssertTrue(line.waitForExistence(timeout: 40))
        XCTAssertTrue(app.staticTexts["for fun"].label.contains("재미로 보는 운세"))
        XCTAssertFalse(app.staticTexts["reading"].label.isEmpty)
        XCTAssertFalse(app.staticTexts["hanja"].label.isEmpty)
        let seen = line.label
        sleep(1)
        attach(app, "3 fortune")
        app.buttons["share"].tap()
        sleep(3)
        attach(app, "4 share sheet")

        app = open()
        app.buttons["past"].tap()
        let record = app.buttons["record"].firstMatch
        XCTAssertTrue(record.waitForExistence(timeout: 5), "kept after the app was closed")
        XCTAssertTrue(record.label.contains(seen), record.label)
        attach(app, "5 past fortunes")
        record.tap()
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["line"].label, seen)
        attach(app, "6 past fortune")
        app.navigationBars.buttons.firstMatch.tap()
        record.swipeLeft()
        app.buttons["삭제"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["지난 윷점이 없어요"].waitForExistence(timeout: 5))
        attach(app, "7 no past fortunes")

        app = open()
        app.buttons["past"].tap()
        XCTAssertTrue(app.staticTexts["지난 윷점이 없어요"].waitForExistence(timeout: 5), "deleted for good")
    }

    @MainActor func testThreeShakesGiveAFortune() {
        let app = open("-replayShake", "3")
        let line = app.staticTexts["line"]
        XCTAssertTrue(line.waitForExistence(timeout: 60))
        app.buttons["again"].tap()
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 5))
        XCTAssertFalse(line.exists)
        clearPast(app)
    }

    @MainActor func testThreeAirPodsTossesGiveAFortune() {
        let app = open("-fakeAirPods", "tosses", input: "airPods")
        XCTAssertTrue(app.staticTexts["line"].waitForExistence(timeout: 60))
        clearPast(app)
    }

    // MARK: Helpers

    @MainActor private func open(_ arguments: String..., input: String = "shake") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "fortune", "-throwInput", input] + arguments
        app.launch()
        let entry = app.buttons["fortune"]
        XCTAssertTrue(entry.waitForExistence(timeout: 20))
        attach(app, "0 entry")
        entry.tap()
        XCTAssertTrue(app.buttons["past"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor private func clearPast(_ app: XCUIApplication) {
        app.buttons["past"].tap()
        let all = app.buttons["delete all"]
        if all.waitForExistence(timeout: 2) {
            all.tap()
            app.alerts.buttons["모두 지우기"].tap()
            XCTAssertTrue(app.staticTexts["지난 윷점이 없어요"].waitForExistence(timeout: 5))
        }
        app.buttons["done"].tap()
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
