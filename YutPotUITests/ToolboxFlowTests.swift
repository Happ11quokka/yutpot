import XCTest

/// Runs each tool of the toolbox once. How often each face comes up is tested in YutPotKit.
final class ToolboxFlowTests: XCTestCase {
    private let yutResults = ["빽도", "도", "개", "걸", "윷", "모"]

    override func setUp() { continueAfterFailure = false }

    @MainActor func testYutTakesTwoThrowsAndIsKeptAmongTheRecentOnes() {
        let app = open("yut")
        attach(app, "yut 1 open")
        let status = app.staticTexts["status"]
        throwOnce(app)
        XCTAssertTrue(status.label.hasPrefix("첫 번째"), status.label)
        throwOnce(app)
        XCTAssertTrue(yutResults.contains(status.label), status.label)
        XCTAssertTrue(app.scrollViews["recent"].staticTexts[status.label].exists)
        attach(app, "yut 2 result")
    }

    @MainActor func testDiceShowTheirSum() {
        let app = open("yut")
        app.segmentedControls["tool"].buttons["주사위"].tap()
        let counts = app.segmentedControls["diceCount"]
        XCTAssertTrue(counts.waitForExistence(timeout: 5), "one tap from one tool to the next")
        for count in [2, 6, 1] {
            counts.buttons["\(count)개"].tap()
            sleep(1)
            attach(app, "dice \(count) a laid out")
            throwOnce(app)
            let values = count == 1 ? [app.staticTexts["status"].label] : app.descendants(matching: .any)["values"].firstMatch.label.components(separatedBy: ", ")
            let numbers = values.compactMap { Int($0) }
            XCTAssertEqual(numbers.count, count, "\(values)")
            XCTAssertTrue(numbers.allSatisfy((1...6).contains))
            if count > 1 { XCTAssertEqual(app.staticTexts["status"].label, "합계 \(numbers.reduce(0, +))") }
            attach(app, "dice \(count) b result")
        }
    }

    @MainActor func testTheJuryeongguGivesAForfeitAndExplainsIt() {
        let app = open("juryeonggu")
        attach(app, "jury 1 open")
        app.buttons["throw"].tap()
        usleep(700_000)
        attach(app, "jury 2 rolling")
        let reading = app.staticTexts["reading"]
        XCTAssertTrue(reading.waitForExistence(timeout: 20))
        sleep(1)
        let forfeit = app.staticTexts["status"].label
        attach(app, "jury 3 forfeit")
        XCTAssertFalse(app.staticTexts["meaning"].label.isEmpty)
        XCTAssertTrue(app.scrollViews["recent"].buttons[reading.label].exists)

        app.buttons["learn more"].tap()
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'face-' AND label CONTAINS %@", forfeit)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "opens at the face that came up")
        sleep(1)
        attach(app, "jury 4 its face")
        XCTAssertTrue(row.isSelected)
        XCTAssertEqual(app.staticTexts["open forfeit"].label, forfeit)
        let other = app.buttons["face-\(row.identifier == "face-1" ? 2 : 1)"]
        for _ in 0..<4 where !other.isHittable { app.swipeUp() }
        other.tap()
        XCTAssertTrue(other.isSelected && !row.isSelected)
        XCTAssertNotEqual(app.staticTexts["open forfeit"].label, forfeit)
        let story = app.buttons["story"]
        for _ in 0..<4 where !story.isHittable { app.swipeUp() }
        story.tap()
        XCTAssertTrue(app.staticTexts["book title"].waitForExistence(timeout: 5))
        attach(app, "jury 5 story")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["done"].waitForExistence(timeout: 5))
        app.buttons["done"].tap()
        // Eight of the fourteen are disputed.
        for _ in 0..<15 where !app.staticTexts["disputed"].exists { throwOnce(app) }
        XCTAssertTrue(app.staticTexts["disputed"].exists)
        sleep(1)
        attach(app, "jury 6 disputed")
    }

    @MainActor func testShakesThrowTheDice() {
        let app = open("dice", "-diceCount", "3", "-replayShake", "1")
        XCTAssertTrue(app.descendants(matching: .any)["values"].firstMatch.waitForExistence(timeout: 30))
    }

    @MainActor func testAirPodsThrowTheDice() {
        let app = open("dice", "-diceCount", "3", "-fakeAirPods", "tosses", input: "airPods")
        XCTAssertTrue(app.descendants(matching: .any)["values"].firstMatch.waitForExistence(timeout: 30))
        attach(app, "dice by AirPods")
    }

    /// Only the tool that can be seen may listen.
    @MainActor func testAToolLeftWhileItRollsGoesOnLater() {
        let app = open("dice", "-diceCount", "6")
        app.buttons["throw"].tap()
        let tools = app.segmentedControls["tool"]
        tools.buttons["윷"].tap()
        XCTAssertEqual(app.staticTexts["status"].label, "윷 던지기")
        throwOnce(app)
        tools.buttons["주사위"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["values"].firstMatch.waitForExistence(timeout: 20))
        app.tabBars.buttons["윷점"].tap()
        checkSettings(app)
        app.tabBars.buttons["놀이 보따리"].tap()
        checkSettings(app)
        throwOnce(app)
        XCTAssertTrue(app.descendants(matching: .any)["values"].firstMatch.exists)
    }

    // MARK: Helpers

    @MainActor private func open(_ tool: String, _ arguments: String..., input: String = "shake") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "toolbox", "-tool", tool, "-throwInput", input] + arguments
        app.launch()
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 20))
        sleep(2)
        return app
    }

    @MainActor private func checkSettings(_ app: XCUIApplication) {
        app.buttons["settings"].firstMatch.tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
        app.buttons["done"].tap()
        XCTAssertTrue(app.switches["sound"].waitForNonExistence(timeout: 5))
    }

    @MainActor private func throwOnce(_ app: XCUIApplication) {
        let button = app.buttons["throw"]
        button.tap()
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: button)], timeout: 20)
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
