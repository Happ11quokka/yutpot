import XCTest

/// Checks that a match can be played on the screen. The rules are tested in YutPotKit.
final class MatchFlowTests: XCTestCase {
    /// Side 0 brings a piece round to the start by the short cut while side 1 has nothing to move.
    private let toStart = "geol backDo gae backDo geol backDo geol backDo "

    override func setUp() { continueAfterFailure = false }

    @MainActor func testTheLastPieceWinsAndTheMatchStartsOver() {
        // Three pieces are finished and the last stands on the start: any step forward wins.
        let app = launch(after: String(repeating: toStart + "do backDo ", count: 3) + toStart)
        attach(app, "1 last piece on the start")
        let restart = app.buttons["restart"]
        for _ in 0..<12 where !restart.exists { playTurn(app) }
        XCTAssertTrue(restart.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["status"].label, "호랑이 편이 이겼도다!")
        attach(app, "2 won")

        restart.tap()
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["status"].label, "호랑이 편 차례")
        attach(app, "3 new match")
        playTurn(app)
        attach(app, "4 after the first turn of the new match")
    }

    @MainActor func testTheChoiceCanBeChangedUntilItIsConfirmed() {
        // Side 0 has a piece on 1, and a yut and a gae to use.
        let app = launch(after: "do backDo | yut gae")
        let confirm = app.buttons["confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        XCTAssertFalse(confirm.isEnabled, "nothing is chosen yet")
        attach(app, "1 where the pieces can go")

        app.buttons["piece-1"].tap()
        XCTAssertTrue(app.buttons["goal-5"].isSelected)
        attach(app, "2 the piece on the board")
        app.buttons["waiting-0"].tap()
        XCTAssertTrue(app.buttons["goal-4"].isSelected)
        XCTAssertFalse(app.buttons["goal-5"].exists, "only the chosen piece's goal is left")
        app.segmentedControls["results"].buttons["개"].tap()
        XCTAssertFalse(confirm.isEnabled, "another result needs another choice")
        app.buttons["goal-2"].tap()
        attach(app, "3 another result and a waiting piece")
        confirm.tap()

        XCTAssertTrue(app.buttons["piece-2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["piece-1"].exists)
        XCTAssertFalse(app.segmentedControls["results"].exists, "one result is left")
        attach(app, "4 one result left")
    }

    @MainActor func testStackingCapturingAndFinishingShowOnTheScreen() {
        var app = launch(after: "gae backDo | yut gae")
        app.segmentedControls["results"].buttons["개"].tap()
        app.buttons["waiting-0"].tap()
        app.buttons["confirm"].tap()
        let stack = app.buttons["piece-2"]
        wait(for: [expectation(for: NSPredicate(format: "label == '호랑이 편 말 2개'"), evaluatedWith: stack)], timeout: 5)
        stack.tap()
        attach(app, "stack")
        app.buttons["confirm"].tap()
        XCTAssertTrue(app.buttons["piece-6"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["piece-6"].label, "호랑이 편 말 2개")

        app = launch(after: "do | yut do")
        app.segmentedControls["results"].buttons["도"].tap()
        XCTAssertEqual(app.buttons["goal-1"].label, "상대 말을 잡는 자리")
        app.buttons["confirm"].tap()
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 5), "a capture earns a throw")
        XCTAssertEqual(app.staticTexts["status"].label, "잡았다!")
        XCTAssertEqual(app.buttons["waiting-0"].label, "호랑이 편 대기 4")
        attach(app, "captured")

        app = launch(after: toStart + "| geol")
        app.buttons["finish-0"].tap()
        attach(app, "finishing")
        app.buttons["confirm"].tap()
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["finish-0"].label, "호랑이 편 나기 1")
    }

    /// 14 and 24 are both one step before the corner 15.
    @MainActor func testTheChosenOneOfTwoPiecesWithTheSameGoalMoves() {
        for (chosen, other) in [("piece-14", "piece-24"), ("piece-24", "piece-14")] {
            let app = launch(on: [14, 24], with: "do")
            let goal = app.buttons["goal-15"], confirm = app.buttons["confirm"]
            XCTAssertTrue(goal.waitForExistence(timeout: 20))
            XCTAssertFalse(goal.isEnabled, "it does not say which piece goes")
            XCTAssertFalse(confirm.isEnabled)
            attach(app, "\(chosen) 1 shared goal")
            app.buttons[other].tap()
            app.buttons[chosen].tap()
            goal.tap()
            XCTAssertTrue(app.buttons[chosen].isSelected && goal.isSelected)
            XCTAssertFalse(app.buttons[other].isSelected)
            attach(app, "\(chosen) 2 chosen")
            confirm.tap()
            XCTAssertTrue(app.buttons["piece-15"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons[other].exists)
            XCTAssertFalse(app.buttons[chosen].exists)
        }
    }

    @MainActor func testAPieceStandingOnTheGoalOfAnotherCanBeChosen() {
        let app = launch(on: [1, 3], with: "gae")
        let first = app.buttons["piece-1"], second = app.buttons["piece-3"]
        XCTAssertTrue(first.waitForExistence(timeout: 20))
        first.tap()
        XCTAssertTrue(first.isSelected)
        attach(app, "goal under a piece")
        second.tap()
        XCTAssertTrue(second.isSelected && app.buttons["goal-5"].isSelected)
        XCTAssertFalse(first.isSelected)
        app.buttons["confirm"].tap()
        XCTAssertTrue(app.buttons["piece-5"].waitForExistence(timeout: 5))
        XCTAssertTrue(first.exists)
        XCTAssertFalse(second.exists)
    }

    @MainActor func testEachOfTwoPiecesThatCanGoHomeCanBeChosen() {
        for (chosen, other) in [("piece-19", "piece-28"), ("piece-28", "piece-19")] {
            let app = launch(on: [19, 28], with: "geol")
            let home = app.buttons["finish-0"]
            XCTAssertTrue(app.buttons[chosen].waitForExistence(timeout: 20))
            XCTAssertFalse(home.isEnabled, "it does not say which piece goes")
            attach(app, "\(chosen) 1 two can go home")
            app.buttons[chosen].tap()
            XCTAssertTrue(app.buttons[chosen].isSelected && home.isSelected)
            attach(app, "\(chosen) 2 goes home")
            app.buttons["confirm"].tap()
            XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 5))
            XCTAssertEqual(home.label, "호랑이 편 나기 1")
            XCTAssertTrue(app.buttons[other].exists)
            XCTAssertFalse(app.buttons[chosen].exists)
        }
    }

    // MARK: Helpers

    /// Side 0 has pieces on these stations and one result to use.
    @MainActor private func launch(on stations: [Int], with result: String) -> XCUIApplication {
        let own = stations.map { "[\($0)]" } + Array(repeating: #""waiting""#, count: 4 - stations.count)
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES"]
        app.launchEnvironment["match"] = #"{"pieces":[[\#(own.joined(separator: ","))],["waiting","waiting","waiting","waiting"]],"side":0,"#
            + #""unused":["\#(result)"],"throwsOwed":0,"usesBackDo":true}"#
        app.launch()
        return app
    }

    @MainActor private func launch(after results: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-playResults", results]
        app.launch()
        return app
    }

    /// Throws until a move is due, then makes moves until the next throw or the end.
    @MainActor private func playTurn(_ app: XCUIApplication) {
        let button = app.buttons["throw"], confirm = app.buttons["confirm"], restart = app.buttons["restart"]
        let status = app.staticTexts["status"], side = status.label
        for _ in 0..<20 where !confirm.exists {
            guard button.waitForExistence(timeout: 5) else { continue }
            // Asked in one go: the button goes away by itself when the sticks land and a move is due.
            let ready = app.buttons.matching(NSPredicate(format: "identifier == 'throw' AND isEnabled == true")).firstMatch
            if ready.exists { ready.tap() } else { usleep(300_000) }
            // A back-do with nothing on the board has passed the turn.
            if status.label == "빽도", !confirm.waitForExistence(timeout: 2) { return }
        }
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), side)
        for _ in 0..<10 where confirm.exists && !restart.exists {
            if !confirm.isEnabled {
                let piece = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'piece-' OR identifier BEGINSWITH 'waiting-'"))
                    .allElementsBoundByIndex.first { $0.isEnabled && $0.isHittable }
                piece?.tap()
            }
            if confirm.exists, confirm.isEnabled { confirm.tap() }
            usleep(2_500_000)
        }
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
