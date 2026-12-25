import XCTest

final class LibraryFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testABookIsLeafedThroughToItsSources() {
        let app = XCUIApplication()
        app.launchArguments = ["-forgetRecords", "YES", "-screen", "library"]
        app.launch()
        let book = app.buttons["book-animals"]
        XCTAssertTrue(book.waitForExistence(timeout: 20))
        book.tap()
        XCTAssertTrue(app.staticTexts["caption-1"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["previous"].isEnabled)
        for scene in 2...4 {
            app.buttons["next page"].tap()
            XCTAssertTrue(app.staticTexts["caption-\(scene)"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        }
        app.swipeLeft()
        XCTAssertTrue(app.links.firstMatch.waitForExistence(timeout: 5), "where it is known from")
        XCTAssertTrue(app.buttons["next page"].wait(for: \.isEnabled, toEqual: false, timeout: 5))
        app.swipeRight()
        XCTAssertTrue(app.staticTexts["caption-4"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(book.waitForExistence(timeout: 5))
    }
}
