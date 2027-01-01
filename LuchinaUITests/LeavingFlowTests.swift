import XCTest

@MainActor
final class LeavingFlowTests: XCTestCase {
    private let app = XCUIApplication()

    func testDangerNeedsNoPlanAndNoPreparation() {
        launch("en-GE")
        open()
        XCTAssertTrue(app.buttons["leaving.guide.leave-now"].appears())
        XCTAssertFalse(app.buttons["leaving.next"].exists)
        capture("Leaving, no decision")
        tap(app.buttons["leaving.pace.now"])
        XCTAssertTrue(app.buttons["leaving.next"].appears())
        XCTAssertFalse(app.buttons["leaving.things"].exists)
        capture("Leaving, danger")
        tap(app.buttons["leaving.next"])
        XCTAssertTrue(app.staticTexts["On the way"].appears())
        XCTAssertTrue(app.buttons["leaving.unlock"].exists)
        XCTAssertFalse(app.buttons["leaving.track"].exists)
        capture("Leaving, on the way, locked")
        // The steps stay in each mode until the user finishes them.
        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["now.mode"])
        app.buttons["Normal mode"].tap()
        tap(app.buttons["now.leaving"])
        tap(app.buttons["leaving.back"])
        XCTAssertTrue(app.reach(app.buttons["leaving.cancel"]))
        app.buttons["leaving.cancel"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["now.mode"].appears())
        XCTAssertFalse(app.buttons["now.leaving"].exists)
    }

    func testPreparedFamilyGoesThroughAllSteps() {
        launch("en-GE")
        open()
        tap(app.buttons["leaving.pace.prepared"])
        XCTAssertTrue(app.reach(app.buttons["leaving.things"]))
        capture("Leaving, time to prepare")
        tap(app.buttons["leaving.unlock"])
        XCTAssertTrue(app.reach(app.buttons["leaving.point"]))
        tap(app.buttons["leaving.next"])
        tap(app.buttons["leaving.status"])
        XCTAssertTrue(app.staticTexts["Going to a meeting point"].appears())
        capture("Leaving, status")
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.reach(app.buttons["leaving.track"]))
        capture("Leaving, on the way")
        app.swipeDown(velocity: .fast)
        tap(app.buttons["leaving.next"])
        XCTAssertTrue(app.staticTexts["After you arrive"].appears())
        capture("Leaving, arrived")
        tap(app.buttons["leaving.finish"])
        XCTAssertTrue(app.buttons["leaving.pace.now"].appears())
    }

    func testRussianWithLargeText() {
        launch("ru-GE", large: true)
        tap(app.buttons["now.mode"])
        app.buttons["Эвакуация"].tap()
        tap(app.buttons["now.leaving"])
        capture("Leaving, Russian, large text")
        tap(app.buttons["leaving.pace.now"])
        tap(app.buttons["leaving.next"])
        XCTAssertTrue(app.buttons["leaving.next"].appears())
        capture("Leaving, on the way, Russian, large text")
    }

    private func open() {
        tap(app.buttons["now.mode"])
        app.buttons["Evacuation"].tap()
        tap(app.buttons["now.leaving"])
    }

    private func launch(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
