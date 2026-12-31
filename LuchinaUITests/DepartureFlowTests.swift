import XCTest

@MainActor
final class DepartureFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openTool(_ locale: String, sensors: String = "on", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", sensors]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        for id in ["now.tools", "tool.departure"] {
            find(app.buttons[id])
            app.buttons[id].tap()
        }
        XCTAssertTrue(text("departure.warning").waitForExistence(timeout: 8))
    }

    private func find(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
    }

    private func text(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func type(_ value: String, in id: String) {
        find(text(id))
        text(id).tap()
        text(id).typeText(value)
    }

    /// Selects an option of a picker that opens a list. The first option is “Not selected”.
    private func select(_ index: Int, in id: String) {
        find(text(id))
        text(id).tap()
        XCTAssertTrue(text(id).waitForNonExistence(timeout: 5))
        app.cells.element(boundBy: index).tap()
        XCTAssertTrue(text(id).waitForExistence(timeout: 5))
    }

    private func enterWalk() {
        type("6", in: "departure.distance")
        app.swipeUp()
        select(2, in: "departure.pace")
    }

    func testDepartureForSunsetAndForAnEnteredTime() {
        openTool("en-GE")
        XCTAssertTrue(text("departure.guide.leave-now").exists && text("departure.guide.evacuation").exists)
        capture("top")
        enterWalk()
        select(1, in: "departure.limit")
        find(text("departure.excludesHeight"))
        capture("time")
        // The present time of the runner decides if the departure is in time.
        find(text("departure.latest"))
        XCTAssertFalse(text("departure.turnaround").exists)
        capture("sunset")
        // The present time is the first value of an entered deadline, so the walk cannot be in time.
        for _ in 0 ..< 3 { app.swipeDown() }
        select(3, in: "departure.limit")
        find(text("departure.past"))
        find(text("departure.guide.forest-night"))
        capture("past")
    }

    func testLargeTextAndDeniedLocation() {
        for locale in ["ru-GE", "de-DE", "ka-GE", "en-US"] {
            openTool(locale, sensors: "denied", large: true)
            capture("\(locale) top")
            enterWalk()
            capture("\(locale) pace")
            select(1, in: "departure.limit")
            find(text("departure.denied"))
            capture("\(locale) denied")
            select(3, in: "departure.limit")
            find(text("departure.time"))
            capture("\(locale) time")
            find(text("departure.latest"))
            capture("\(locale) latest")
            find(text("departure.sources"))
            text("departure.sources").tap()
            capture("\(locale) sources")
            app.terminate()
        }
    }
}
