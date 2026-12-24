import XCTest

/// The AirPods screens with scripted AirPods (`AirPodsReplay`); the simulator has no real ones.
/// What each signal means is tested in YutPotKit.
final class AirPodsFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor private func launch(_ scenario: String, chosen: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-fakeAirPods", scenario, "-throwInput", chosen ? "airPods" : "shake"]
        app.launch()
        app.buttons["start"].tap()
        return app
    }

    @MainActor func testTheGuideLeadsFromPermissionToATossAndThenThrowsYut() {
        let app = launch("new", chosen: false)
        XCTAssertTrue(app.buttons["input"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.staticTexts["trouble"].exists)
        app.buttons["input"].tap()
        XCTAssertTrue(app.buttons["guide start"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["continue"].exists, "no permission before AirPods are chosen")
        attach(app, "guide shake")

        app.segmentedControls.buttons["AirPods"].tap()
        XCTAssertTrue(app.buttons["continue"].waitForExistence(timeout: 5))
        attach(app, "guide 1 permission")
        app.buttons["continue"].tap()
        for (i, done) in ["연결됐어요", "내려놓아도 끊기지 않아요", "찾았어요"].enumerated() {
            XCTAssertTrue(app.staticTexts[done].waitForExistence(timeout: 15), done)
            attach(app, "guide \(i + 1) done")
            app.buttons["next"].tap()
        }
        XCTAssertTrue(app.staticTexts["살짝 던져보기"].waitForExistence(timeout: 5))
        attach(app, "guide 4 waiting")
        // Closes by itself after one toss, and the next one belongs to the game.
        XCTAssertTrue(app.buttons["throw"].wait(for: \.isHittable, toEqual: true, timeout: 15))
        wait(for: [expectation(for: NSPredicate(format: "label BEGINSWITH '첫 번째'"), evaluatedWith: app.staticTexts["status"])], timeout: 20)
        attach(app, "game with airpods")
    }

    @MainActor func testLosingThemMidThrowOffersShaking() {
        let app = launch("lost")
        XCTAssertTrue(app.staticTexts["trouble"].waitForExistence(timeout: 20))
        wait(for: [expectation(for: NSPredicate(format: "label BEGINSWITH '던지기를 읽지 못했어요'"), evaluatedWith: app.staticTexts["detail"])], timeout: 10)
        attach(app, "lost mid throw")
        app.buttons["use shake"].tap()
        XCTAssertTrue(app.staticTexts["trouble"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons["input"].value as? String, "iPhone 흔들기")
        app.buttons["throw"].tap()
        wait(for: [expectation(for: NSPredicate(format: "label BEGINSWITH '첫 번째'"), evaluatedWith: app.staticTexts["status"])], timeout: 20)
    }

    @MainActor func testBeingTakenOpensTheGuideWhereItIsFixed() {
        let app = launch("taken")
        XCTAssertTrue(app.staticTexts["trouble"].waitForExistence(timeout: 20))
        attach(app, "taken")
        app.buttons["show guide"].tap()
        XCTAssertTrue(app.staticTexts["iPhone에 붙잡아 두기"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["guide status"].exists)
        attach(app, "taken guide")
    }

    @MainActor func testEveryOtherTroubleIsExplained() {
        for (scenario, text) in [("denied", "동작 및 피트니스"), ("fitnessOff", "피트니스 추적"), ("notConnected", "케이스에서"),
                                 ("noData", "움직임이 오지"), ("unsupported", "보내지 않아요")] {
            let app = launch(scenario)
            let trouble = app.staticTexts["trouble"]
            XCTAssertTrue(trouble.waitForExistence(timeout: 20), scenario)
            XCTAssertTrue(trouble.label.contains(text), trouble.label)
            app.buttons["show guide"].tap()
            XCTAssertTrue(app.staticTexts["guide status"].firstMatch.waitForExistence(timeout: 5), scenario)
            attach(app, "trouble \(scenario)")
        }
    }

    @MainActor func testATossThatIsTooShortIsToldGentlyInTheGameAndTheGuide() {
        let app = launch("shortTosses"), hint = "조금 짧았어요"
        let detail = app.staticTexts["detail"]
        wait(for: [expectation(for: NSPredicate(format: "label BEGINSWITH %@", hint), evaluatedWith: detail)], timeout: 20)
        XCTAssertEqual(app.staticTexts["status"].label, "호랑이 편 차례", "nothing was thrown")
        attach(app, "short toss")
        app.buttons["input"].tap()
        for _ in 0..<3 { app.buttons["next"].tap(); sleep(1) }
        XCTAssertTrue(app.staticTexts["살짝 던져보기"].waitForExistence(timeout: 5))
        let status = app.staticTexts.matching(NSPredicate(format: "identifier == 'guide status' AND label BEGINSWITH %@", hint)).firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        attach(app, "short toss in the guide")
    }

    /// They land every five seconds, also while the settings are open.
    @MainActor func testNothingIsThrownBehindTheSettings() {
        let app = launch("tosses")
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 20))
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
        attach(app, "settings with AirPods")
        // Whatever rolled already is at rest by then.
        sleep(4)
        let before = [app.staticTexts["status"].label, app.staticTexts["detail"].label]
        sleep(11)
        XCTAssertEqual([app.staticTexts["status"].label, app.staticTexts["detail"].label], before)
        app.buttons["done"].tap()
        wait(for: [expectation(for: NSPredicate(format: "label != %@", before[0]), evaluatedWith: app.staticTexts["status"])], timeout: 20)
    }

    /// The panel for ticket 07's 20 tosses on a real iPhone.
    @MainActor func testTheCheckPanelKeepsCountingThrows() {
        let app = launch("tosses")
        XCTAssertTrue(app.buttons["input"].waitForExistence(timeout: 20))
        app.buttons["input"].tap()
        app.buttons["기기 확인"].tap()
        let count = app.staticTexts["throw count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        for route in ["session", "haptics", "system"] { app.buttons["sound \(route)"].tap() }
        attach(app, "check panel sounds")
        XCTAssertTrue(count.wait(for: \.label, toEqual: "3", timeout: 25), count.label)
        attach(app, "check panel")
    }

    /// Not scripted: the real code, on a machine without AirPods.
    @MainActor func testTheRealAirPodsCodeSurvivesHavingNone() {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-throwInput", "airPods"]
        app.launch()
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["show guide"].waitForExistence(timeout: 20))
        app.buttons["show guide"].tap()
        if app.buttons["continue"].waitForExistence(timeout: 5) { app.buttons["continue"].tap() }
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 5) {
            attach(XCUIApplication(bundleIdentifier: "com.apple.springboard"), "permission question")
            alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
        }
        XCTAssertFalse(app.staticTexts["연결됐어요"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)
        attach(app, "real code without airpods")
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
