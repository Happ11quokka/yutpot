import XCTest

/// Opens every screen in other conditions than the flow tests: in English, with the largest
/// text, on the shortest iPhone. Checks that nothing is left in Korean and that everything that
/// can be pressed can be reached. Change the arguments below to look at other conditions.
///
/// With `TEST_RUNNER_AUDIT=1` before `xcodebuild`, `testEnglish` also prints what Apple's
/// accessibility audit finds. It is to be read, not passed: it calls black words on hanji too pale.
final class EveryScreenTests: XCTestCase {
    private static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    /// Also without sound, music and haptics: the way through has to be the same.
    private static let shortScreen = ["-shortScreen", "YES", "-sound", "NO", "-music", "NO", "-haptics", "NO"]

    override func setUp() { continueAfterFailure = true }

    @MainActor func testEnglish() throws { try visit(language: "en", audits: ProcessInfo.processInfo.environment["AUDIT"] != nil) }
    @MainActor func testKoreanOnTheShortestScreen() throws { try visit(language: "ko", Self.shortScreen, audits: false) }
    @MainActor func testEnglishWithTheLargestTextOnTheShortestScreen() throws { try visit(language: "en", Self.shortScreen + Self.largestText, audits: false) }

    // The other languages have the same screens, so a look at the ones with the most words is enough.
    @MainActor func testJapanese() throws { try glance(language: "ja") }
    @MainActor func testSimplifiedChinese() throws { try glance(language: "zh-Hans") }
    @MainActor func testTraditionalChinese() throws { try glance(language: "zh-Hant") }
    @MainActor func testSpanish() throws { try glance(language: "es") }
    @MainActor func testFrench() throws { try glance(language: "fr") }
    @MainActor func testGerman() throws { try glance(language: "de") }
    @MainActor func testVietnamese() throws { try glance(language: "vi") }
    @MainActor func testIndonesian() throws { try glance(language: "id") }

    /// Without looking: what VoiceOver says by itself has to be enough to follow the computer.
    @MainActor func testTheComputersTurnIsTold() {
        // Side 0 stands on 1. The computer may capture it, and then throws again.
        let app = launch(Conditions(language: "en", arguments: [], audits: false), "-forgetRecords", "YES", "-transcript", "YES",
                         "-playResults", "do", "-computerSides", "1")
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 120), "the turn comes back")
        sleep(2)
        let said = app.staticTexts["transcript"].label.components(separatedBy: "\n")
        XCTAssertEqual(said.first, "Magpie’s turn. The dokkaebi throws.")
        XCTAssertTrue(said.contains { $0.hasPrefix("Magpie. ") && $0.contains("space") }, "\(said)")
        XCTAssertEqual(said.last, "Tiger’s turn. Tap the button to throw.")
    }

    // MARK: The way through the app

    private struct Conditions { let language: String, arguments: [String], audits: Bool }

    @MainActor private func visit(language: String, _ arguments: [String] = [], audits: Bool) throws {
        let now = Conditions(language: language, arguments: arguments, audits: audits)
        try setUpAndHistory(now)
        try match(now)
        try toolbox(now)
        try fortune(now)
        try library(now)
        try guide(now)
        try questions(now)
    }

    /// On the shortest iPhone, where long words show first.
    @MainActor private func glance(language: String) throws {
        let now = Conditions(language: language, arguments: Self.shortScreen, audits: false)
        var app = launch(now, "-forgetRecords", "YES")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        try check(app, "\(language) setup", now)
        app.buttons["how to play"].tap()
        try check(app, "\(language) how to play", now)
        app = launch(now, "-forgetRecords", "YES", "-sides", "4", "-playResults", "do geol yut do mo do | yut yut do", "-computerSides", "3")
        XCTAssertTrue(app.buttons["confirm"].waitForExistence(timeout: 20))
        try check(app, "\(language) match", now)
        app = launch(now, "-screen", "toolbox", "-tool", "juryeonggu")
        press(app.buttons["learn more"], app)
        XCTAssertTrue(app.buttons["face-1"].waitForExistence(timeout: 5))
        try check(app, "\(language) juryeonggu", now)
        app = launch(now, "-screen", "library")
        XCTAssertTrue(app.buttons["book-yutnori"].waitForExistence(timeout: 20))
        try check(app, "\(language) library", now)
        app = launch(now, "-screen", "library", "-book", "peaks", "-scene", "2")
        XCTAssertTrue(app.staticTexts["caption-3"].waitForExistence(timeout: 20))
        try check(app, "\(language) book", now)
        app = launch(now, "-screen", "fortune")
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 20))
        try check(app, "\(language) fortune", now)
        app = launch(now, "-forgetRecords", "YES", "-fakeAirPods", "taken", "-throwInput", "airPods")
        app.buttons["start"].tap()
        XCTAssertTrue(app.staticTexts["trouble"].waitForExistence(timeout: 20))
        try check(app, "\(language) trouble", now)
        try questions(now)
    }

    /// About the records of use and the notifications.
    @MainActor private func questions(_ now: Conditions) throws {
        let app = launch(now, "-firstLaunch", "YES", "-asks", "YES")
        XCTAssertTrue(app.buttons["send"].waitForExistence(timeout: 20))
        try check(app, "\(now.language) usage question", now)
        app.buttons["do not send"].tap()
        let home = ["geol", "gae", "geol", "geol"].map { "\($0) backDo " }.joined()
        let end = launch(now, "-firstLaunch", "YES", "-sides", "2", "-pieces", "2", "-playResults", "\(home) do backDo \(home) | geol")
        press(end.buttons["finish-0"], end)
        press(end.buttons["confirm"], end)
        XCTAssertTrue(end.buttons["leave"].waitForExistence(timeout: 10))
        sleep(2)
        end.buttons["leave"].tap()
        XCTAssertTrue(end.buttons["later"].waitForExistence(timeout: 10))
        try check(end, "\(now.language) notice question", now)
        end.buttons["later"].tap()
    }

    @MainActor private func setUpAndHistory(_ now: Conditions) throws {
        var app = launch(now, "-forgetRecords", "YES")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        try check(app, "setup", now)
        app.buttons["how to play"].tap()
        try check(app, "how to play", now)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["history"].tap()
        try check(app, "history empty", now)

        app = launch(now, "-forgetRecords", "YES", "-sides", "4", "-playResults", "do geol gae do | gae", "-computerSides", "3")
        XCTAssertTrue(app.buttons["confirm"].waitForExistence(timeout: 20))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["confirm"].firstMatch.waitForNonExistence(timeout: 2)
        try check(app, "setup with a match", now)
    }

    @MainActor private func match(_ now: Conditions) throws {
        var app = launch(now, "-forgetRecords", "YES", "-playResults", "do geol gae")
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 20))
        try check(app, "match throw", now)
        app.buttons["throw"].tap()
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["throw"])], timeout: 20)
        try check(app, "match first pair", now)

        app = launch(now, "-forgetRecords", "YES", "-playResults", "do geol | yut mo gae")
        XCTAssertTrue(app.buttons["confirm"].waitForExistence(timeout: 20))
        try check(app, "match choose", now)
        press(app.buttons["waiting-0"], app)
        try check(app, "match chosen", now)

        app = launch(now, "-forgetRecords", "YES", "-sides", "4", "-playResults", "do geol yut do mo do | yut yut do", "-computerSides", "0 3")
        XCTAssertTrue(app.buttons["confirm"].waitForExistence(timeout: 20))
        try check(app, "match four sides", now)

        let home = ["geol", "gae", "geol", "geol"].map { "\($0) backDo " }.joined()
        app = launch(now, "-sides", "2", "-pieces", "2", "-playResults", "\(home) do backDo \(home) | geol")
        press(app.buttons["finish-0"], app)
        press(app.buttons["confirm"], app)
        XCTAssertTrue(app.buttons["restart"].waitForExistence(timeout: 10))
        sleep(2)
        try check(app, "victory", now)
        app.buttons["leave"].tap()
        app.buttons["history"].tap()
        try check(app, "history", now)
    }

    @MainActor private func toolbox(_ now: Conditions) throws {
        for tool in ["yut", "dice", "juryeonggu"] {
            let app = launch(now, "-screen", "toolbox", "-tool", tool, "-diceCount", "6")
            XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 20))
            try check(app, "\(tool)", now)
            for _ in 0..<(tool == "yut" ? 2 : 1) {
                app.buttons["throw"].tap()
                wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["throw"])], timeout: 20)
            }
            sleep(1)
            try check(app, "\(tool) result", now)
            if tool == "juryeonggu" {
                app.buttons["learn more"].tap()
                try check(app, "juryeonggu faces", now)
                app.buttons["done"].tap()
                app.buttons["settings"].tap()
                try check(app, "settings", now)
            }
        }
    }

    @MainActor private func fortune(_ now: Conditions) throws {
        let app = launch(now, "-screen", "fortune")
        XCTAssertTrue(app.buttons["throw"].waitForExistence(timeout: 20))
        try check(app, "fortune throw", now)
        for i in 0..<3 {
            wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["throw"])], timeout: 30)
            app.buttons["throw"].tap()
            if i == 1 { sleep(4); try check(app, "fortune two throws", now) }
        }
        XCTAssertTrue(app.staticTexts["line"].waitForExistence(timeout: 40))
        sleep(1)
        try check(app, "fortune", now)
        app.buttons["past"].tap()
        XCTAssertTrue(app.buttons["record"].firstMatch.waitForExistence(timeout: 5))
        try check(app, "past fortunes", now)
        app.buttons["delete all"].tap()
        try check(app, "past fortunes asking", now)
        app.alerts.buttons.element(boundBy: app.alerts.buttons.count - 1).tap()
    }

    @MainActor private func library(_ now: Conditions) throws {
        let app = launch(now, "-screen", "library")
        XCTAssertTrue(app.buttons["book-yutnori"].waitForExistence(timeout: 20))
        try check(app, "library", now)
        for book in ["stars", "sounds"] {
            press(app.buttons["book-\(book)"], app)
            XCTAssertTrue(app.staticTexts["caption-1"].waitForExistence(timeout: 5))
            try check(app, "book \(book)", now)
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(app.buttons["book-\(book)"].waitForExistence(timeout: 5))
        }
    }

    @MainActor private func guide(_ now: Conditions) throws {
        var app = launch(now, "-forgetRecords", "YES", "-fakeAirPods", "new", "-throwInput", "shake")
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["input"].waitForExistence(timeout: 20))
        app.buttons["input"].tap()
        XCTAssertTrue(app.buttons["guide start"].waitForExistence(timeout: 5))
        try check(app, "guide shake", now)
        app.segmentedControls.buttons["AirPods"].tap()
        XCTAssertTrue(app.buttons["continue"].waitForExistence(timeout: 5))
        try check(app, "guide 1", now)
        for i in 2...4 {
            app.buttons["next"].tap()
            sleep(1)
            try check(app, "guide \(i)", now)
        }
        app = launch(now, "-forgetRecords", "YES", "-fakeAirPods", "taken", "-throwInput", "airPods")
        app.buttons["start"].tap()
        XCTAssertTrue(app.staticTexts["trouble"].waitForExistence(timeout: 20))
        try check(app, "match trouble", now)
        app.buttons["show guide"].tap()
        XCTAssertTrue(app.staticTexts["guide status"].firstMatch.waitForExistence(timeout: 5))
        try check(app, "guide taken", now)
    }

    // MARK: Checks

    @MainActor private func check(_ app: XCUIApplication, _ name: String, _ now: Conditions) throws {
        usleep(700_000)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        guard let tree = try? app.snapshot() else { return XCTFail("\(name): nothing to look at") }
        for element in Self.all(in: tree) {
            let words = [element.label, element.value as? String ?? ""].joined(separator: " ")
            // The debug panel is not translated, and what the keyboard or the system says is not ours.
            if now.language != "ko", words != "기기 확인 ", words.unicodeScalars.contains(where: { (0xAC00...0xD7A3).contains($0.value) }) {
                XCTFail("\(name): Korean in \(words)")
            }
        }
        guard now.audits else { return }
        try app.performAccessibilityAudit { issue in
            print("AUDIT", name, issue.auditType.rawValue, issue.compactDescription, issue.element?.label ?? "-", issue.element?.identifier ?? "-", issue.element?.frame ?? .zero)
            return true
        }
    }

    private static func all(in element: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] { [element] + element.children.flatMap(all) }

    // MARK: Helpers

    @MainActor private func launch(_ now: Conditions, _ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(now.language))", "-AppleLocale", now.language == "ko" ? "ko_KR" : now.language,
                               "-throwInput", "shake"] + now.arguments + arguments
        app.launch()
        return app
    }

    /// Scrolls to it first if it has to be.
    @MainActor private func press(_ element: XCUIElement, _ app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        element.tap()
    }
}
