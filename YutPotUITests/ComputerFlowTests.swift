import XCTest

/// Checks that the computer takes its turns on the screen by itself. What it picks is tested
/// in YutPotKit.
final class ComputerFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testAPersonPlaysAgainstTheComputer() {
        let app = launch([])
        let option = app.descendants(matching: .any)["computer-1"].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 20))
        attach(app, "1 option")
        option.tap()
        attach(app, "2 against the computer")
        // A computer's row can come and go.
        app.segmentedControls["sideCount"].buttons["3편"].tap()
        app.descendants(matching: .any)["computer-2"].firstMatch.tap()
        app.segmentedControls["sideCount"].buttons["2편"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["computer-2"].waitForNonExistence(timeout: 5))
        app.buttons["start"].tap()

        let button = app.buttons["throw"], confirm = app.buttons["confirm"], detail = app.staticTexts["detail"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        // Read once each time round: the words change by themselves on the computer's turn.
        var isComputerTurn = false
        for _ in 0..<60 {
            isComputerTurn = detail.label.contains("도깨비")
            if isComputerTurn { break }
            // Asked in one go: the button may be gone by a second question.
            if app.buttons.matching(NSPredicate(format: "identifier == 'throw' AND enabled == true")).firstMatch.exists {
                button.tap()
            } else if app.buttons.matching(NSPredicate(format: "identifier == 'confirm' AND enabled == true")).firstMatch.exists {
                confirm.tap()
            } else if confirm.exists {
                app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'piece-' OR identifier BEGINSWITH 'waiting-'"))
                    .allElementsBoundByIndex.first { $0.isEnabled && $0.isHittable }?.tap()
            }
            usleep(400_000)
        }
        XCTAssertTrue(isComputerTurn, detail.label)
        XCTAssertFalse(button.exists, "a person cannot throw for the computer")
        attach(app, "3 the computer's turn")
        waitForThePerson(app)
        attach(app, "4 the person's turn again")
    }

    @MainActor func testGivingAllOtherSeatsToTheComputerIsStillPlayingTogether() {
        let app = launch([])
        let option = app.descendants(matching: .any)["computer-1"].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 20))
        app.segmentedControls["mode"].buttons["홀로 겨루기"].tap()
        app.segmentedControls["mode"].buttons["둘러앉아 놀기"].tap()
        option.tap()
        app.buttons["start"].tap()
        XCTAssertTrue(app.staticTexts["status"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.segmentedControls["mode"].buttons["둘러앉아 놀기"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.segmentedControls["mode"].buttons["둘러앉아 놀기"].isSelected)
        XCTAssertTrue(option.exists)
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.segmentedControls["mode"].buttons["둘러앉아 놀기"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.segmentedControls["mode"].buttons["둘러앉아 놀기"].isSelected, "also after the app was killed")
    }

    @MainActor func testTheComputerGoesOnAfterTheAppWasKilled() {
        // Side 1 is the computer and throws first thing.
        let app = launch(["-playResults", "do", "-computerSides", "1"])
        let status = app.staticTexts["status"]
        wait(for: [expectation(for: NSPredicate(format: "label BEGINSWITH '첫 번째'"), evaluatedWith: status)], timeout: 20)
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 20))
        app.buttons["resume"].tap()
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["throw"].exists)
        attach(app, "resumed")
        waitForThePerson(app)
        attach(app, "the person's turn after resuming")
    }

    @MainActor func testTheComputersChoiceIsShownBeforeItMoves() {
        // Side 0 is on 1 and side 1 on 3, which the gae reaches.
        let app = launch(["-playResults", "do geol | yut gae", "-computerSides", "0 1"])
        let sentBack = NSPredicate(format: "label == '까치 편 대기 4'")
        wait(for: [expectation(for: sentBack, evaluatedWith: app.buttons["waiting-1"])], timeout: 20)
        attach(app, "captured")

        // The choice stays up for a moment only, so look at everything in one snapshot. If it
        // slipped away, there is another one next turn.
        let goal = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'goal-'")).firstMatch
        for _ in 0..<5 {
            guard goal.waitForExistence(timeout: 60), let shown = try? goal.snapshot() else { continue }
            attach(app, "choice")
            XCTAssertTrue(shown.isSelected)
            XCTAssertFalse(shown.isEnabled, "a person cannot move for the computer")
            return
        }
        XCTFail("no choice was shown")
    }

    @MainActor func testComputersFinishAMatchByThemselves() {
        // The last piece of side 0 stands on the start: any step forward wins.
        let toStart = "geol backDo gae backDo geol backDo geol backDo "
        let results = String(repeating: toStart + "do backDo ", count: 3) + toStart
        let app = launch(["-playResults", results, "-computerSides", "0 1"])
        let restart = app.buttons["restart"]
        XCTAssertTrue(restart.waitForExistence(timeout: 180))
        attach(app, "won")
        restart.tap()
        wait(for: [expectation(for: NSPredicate(format: "label == '호랑이 편 대기 3'"), evaluatedWith: app.buttons["waiting-0"])], timeout: 90)
        attach(app, "next match")
    }

    // MARK: Helpers

    @MainActor private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES"] + arguments
        app.launch()
        return app
    }

    /// The computer's turn ends without anybody touching the screen.
    @MainActor private func waitForThePerson(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 120), "the turn comes back")
        XCTAssertFalse(app.staticTexts["detail"].label.contains("도깨비"))
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
