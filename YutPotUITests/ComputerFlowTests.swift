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

        let button = app.buttons["throw"], confirm = app.buttons["confirm"], detail = app.staticTexts["detail"]
        // Read once each time round: the words change by themselves on the computer's turn.
        var isComputerTurn = false
        for _ in 0..<60 {
            isComputerTurn = detail.label.contains("컴퓨터")
            if isComputerTurn { break }
            if button.exists, button.isEnabled {
                button.tap()
                XCTAssertFalse(option.exists, "the sides are settled once somebody has thrown")
            } else if confirm.exists, confirm.isEnabled {
                confirm.tap()
            } else if confirm.exists {
                app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'goal-'")).allElementsBoundByIndex.first { $0.isHittable }?.tap()
            }
            usleep(400_000)
        }
        XCTAssertTrue(isComputerTurn, detail.label)
        XCTAssertFalse(button.exists, "a person cannot throw for the computer")
        attach(app, "3 the computer's turn")
        XCTAssertTrue(button.waitForExistence(timeout: 90), "the turn comes back")
        XCTAssertFalse(detail.label.contains("컴퓨터"), detail.label)
        attach(app, "4 the person's turn again")
    }

    @MainActor func testTheComputersChoiceIsShownBeforeItMoves() {
        // Side 0 is on 1 and side 1 on 3, which the gae reaches.
        let app = launch(["-playResults", "do geol | yut gae", "-computerSides", "0 1"])
        let sentBack = NSPredicate(format: "label == '대기 4'")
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
        wait(for: [expectation(for: NSPredicate(format: "label == '대기 3'"), evaluatedWith: app.buttons["waiting-0"])], timeout: 90)
        attach(app, "next match")
    }

    // MARK: Helpers

    @MainActor private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
