import XCTest

/// Checks setting up, leaving, being killed and looking back on the screen. The rules and the
/// saving itself are tested in YutPotKit.
final class SetupFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testTheVeryFirstLaunchIsReadyToShake() {
        let app = launch(["-firstLaunch", "YES", "-throwInput", "shake", "-replayShake", "1"])
        let status = app.staticTexts["status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20))
        attach(app, "very first launch")
        waitUntil(status, "label BEGINSWITH '첫 번째'")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 5))
        attach(app, "back on the setup")

        // A newcomer plays against the computer, and can seat others instead.
        XCTAssertTrue(app.segmentedControls["mode"].buttons["홀로 겨루기"].isSelected)
        XCTAssertTrue(app.descendants(matching: .any)["player-1"].firstMatch.exists)
        app.segmentedControls["sideCount"].buttons["3편"].tap()
        XCTAssertEqual(app.descendants(matching: .any)["player-2"].firstMatch.label.contains("도깨비"), true)
        app.segmentedControls["mode"].buttons["둘러앉아 놀기"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["computer-2"].firstMatch.waitForExistence(timeout: 5))
        attach(app, "together")

        // Leaving without a throw saves no match, and is no first launch any more either.
        let next = launch(["-firstLaunch", "YES", "-throwInput", "shake"])
        XCTAssertTrue(next.buttons["throw"].waitForExistence(timeout: 20))
        relaunch(next)
        XCTAssertFalse(next.buttons["resume"].exists)
    }

    @MainActor func testAKilledAppGoesOnWhereItWas() {
        let app = launch(["-forgetRecords", "YES"])
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["resume"].exists)
        attach(app, "1 first launch")
        app.buttons["start"].tap()
        let status = app.staticTexts["status"], button = app.buttons["throw"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        XCTAssertEqual(status.label, "호랑이 편 차례")

        // Half a throw.
        button.tap()
        waitUntil(button, "isEnabled == true")
        let firstPair = status.label
        XCTAssertTrue(firstPair.hasPrefix("첫 번째"), firstPair)
        attach(app, "2 first pair before")
        relaunch(app)
        attach(app, "3 offer to go on")
        app.buttons["resume"].tap()
        waitUntil(status, "label == '\(firstPair)'")
        attach(app, "4 first pair after")

        // The sticks may say yut or mo, so throw until the throwing is over.
        for _ in 0..<20 where !app.buttons["confirm"].exists && status.label != "빽도" {
            if button.exists, button.isEnabled { button.tap() }
            _ = app.buttons["confirm"].waitForExistence(timeout: 2)
        }
        let result = status.label, detail = app.staticTexts["detail"].label
        relaunch(app)
        app.buttons["resume"].tap()
        if result == "빽도" {
            waitUntil(status, "label == '까치 편 차례'")
        } else {
            waitUntil(status, "label == '\(result)'")
            XCTAssertEqual(app.staticTexts["detail"].label, detail)
        }
        attach(app, "5 result after")
    }

    @MainActor func testAThrowOwedAndAConfirmedMoveSurviveBeingKilled() {
        let app = launch(["-forgetRecords", "YES", "-playResults", "do | yut do"])
        app.segmentedControls["results"].buttons["도"].tap()
        app.buttons["confirm"].tap()
        // Killed while the piece still walks.
        relaunch(app)
        app.buttons["resume"].tap()
        let status = app.staticTexts["status"]
        waitUntil(status, "label == '윷'")
        XCTAssertEqual(app.staticTexts["detail"].label, "까치 편이 한 번 더 던지세요")
        XCTAssertTrue(app.buttons["throw"].isEnabled)
        XCTAssertEqual(app.buttons["waiting-0"].label, "호랑이 편 대기 4")
        XCTAssertEqual(app.buttons["waiting-1"].label, "까치 편 대기 3")
        attach(app, "owed throw after")
    }

    @MainActor func testWithoutBackDoTheScreenSaysDo() {
        let app = launch(["-forgetRecords", "YES", "-noBackDo", "YES", "-playResults", "| backDo"])
        waitUntil(app.staticTexts["status"], "label == '도'")
        XCTAssertTrue(app.buttons["goal-1"].isSelected)
    }

    @MainActor func testSettingUpFourSidesAndReplacingThem() {
        let app = launch(["-forgetRecords", "YES"])
        app.segmentedControls["sideCount"].buttons["4편"].tap()
        app.segmentedControls["piecesPerSide"].buttons["2개 · 빠른 판"].tap()
        app.buttons["animal-0"].tap()
        app.buttons["거북"].firstMatch.tap()
        waitUntil(app.buttons["animal-3"], "label CONTAINS '호랑이' OR value CONTAINS '호랑이'")
        let backDo = app.switches["backDo"]
        // Scroll it clear of the start button, which floats above the form.
        if backDo.frame.maxY > app.buttons["start"].frame.minY { app.swipeUp() }
        backDo.switches.firstMatch.tap()
        attach(app, "1 four sides set up")
        app.buttons["start"].tap()

        let status = app.staticTexts["status"], button = app.buttons["throw"]
        waitUntil(status, "label == '거북 편 차례'")
        for (side, name) in ["거북", "까치", "토끼", "호랑이"].enumerated() { XCTAssertEqual(app.buttons["waiting-\(side)"].label, "\(name) 편 대기 2") }
        attach(app, "2 four sides playing")
        button.tap()
        waitUntil(button, "isEnabled == true")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 5))
        app.buttons["start"].tap()
        attach(app, "3 asking")
        app.buttons["지우고 새 판 벌이기"].firstMatch.tap()
        waitUntil(status, "label == '거북 편 차례'")
        // The settings are remembered, and an untouched match is not worth offering.
        relaunch(app)
        XCTAssertFalse(app.buttons["resume"].exists)
        XCTAssertTrue(app.segmentedControls["sideCount"].buttons["4편"].isSelected)
    }

    @MainActor func testMatchesOfTwoToFourSidesEndUpInTheHistory() {
        for sides in 2...4 {
            // The first piece is home and the last one passes the start with a geol.
            let pass = String(repeating: "backDo ", count: sides - 1)
            let home = ["geol", "gae", "geol", "geol"].map { "\($0) \(pass)" }.joined()
            let app = launch((sides == 2 ? ["-forgetRecords", "YES"] : [])
                + ["-sides", "\(sides)", "-pieces", "2", "-playResults", "\(home) do \(pass) \(home) | geol"])
            app.buttons["finish-0"].tap()
            attach(app, "\(sides) sides, last move")
            app.buttons["confirm"].tap()
            waitUntil(app.staticTexts["status"], "label == '호랑이 편이 이겼도다!'")
            XCTAssertTrue(app.buttons["restart"].waitForExistence(timeout: 5))
            if sides == 4 { attach(app, "4 sides, won") }
            relaunch(app)
            XCTAssertFalse(app.buttons["resume"].exists, "it is over")
        }

        // The same animal, played by the computer.
        let home = "geol backDo gae backDo geol backDo geol backDo "
        let computers = launch(["-sides", "2", "-pieces", "2", "-computerSides", "0", "-playResults", "\(home) do backDo \(home) | geol"])
        XCTAssertTrue(computers.buttons["restart"].waitForExistence(timeout: 120))
        relaunch(computers)

        let app = XCUIApplication()
        app.buttons["history"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["wins-tiger-computer"].firstMatch.waitForExistence(timeout: 5), "counted apart")
        XCTAssertTrue(app.staticTexts["1번"].exists || app.otherElements["wins-tiger-computer"].label.contains("1번"))
        XCTAssertTrue(app.staticTexts["3번"].waitForExistence(timeout: 5) || app.otherElements["wins-tiger"].label.contains("3번"))
        attach(app, "history")
        let rows = app.descendants(matching: .any).matching(identifier: "finished")
        let before = rows.count
        rows.firstMatch.swipeLeft()
        let delete = app.buttons["Delete"].exists ? app.buttons["Delete"] : app.buttons["삭제"]
        if delete.waitForExistence(timeout: 2) { delete.tap() }
        wait(for: [expectation(for: NSPredicate { _, _ in rows.count < before }, evaluatedWith: nil)], timeout: 5)
        app.buttons["removeAll"].tap()
        app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "모두 지우기", "removeAll")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["아직 끝난 판이 없어요"].waitForExistence(timeout: 5))
        relaunch(app)
        app.buttons["history"].tap()
        XCTAssertTrue(app.staticTexts["아직 끝난 판이 없어요"].waitForExistence(timeout: 5))
        attach(app, "history empty")
    }

    // MARK: Helpers

    @MainActor private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    /// Kills the app and opens it like a player would.
    @MainActor private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
    }

    @MainActor private func waitUntil(_ element: XCUIElement, _ condition: String) {
        wait(for: [expectation(for: NSPredicate(format: condition), evaluatedWith: element)], timeout: 20)
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
