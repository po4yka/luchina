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
        XCTAssertTrue(app.reach(element, shortDrags: !app.keyboards.firstMatch.exists), "\(element)", file: file, line: line)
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
        let option = app.cells.element(boundBy: index)
        XCTAssertTrue(option.appears())
        option.tap()
        XCTAssertTrue(text(id).waitForExistence(timeout: 5))
    }

    private func enterWalk() {
        type("6", in: "departure.distance")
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
        // The present time is not an entered time.
        for _ in 0 ..< 3 { app.swipeDown() }
        select(3, in: "departure.limit")
        find(text("departure.noDeadline"))
        XCTAssertFalse(text("departure.latest").exists)
        capture("no deadline")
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
            // The limit is above the permission message. The next search scrolls down.
            let limit = text("departure.limit")
            // XCTest can report a button under the status bar as hittable. A tap there
            // scrolls the form to the top instead of opening the picker.
            let top = app.navigationBars.firstMatch.frame.maxY
            for _ in 0 ..< 8 {
                if limit.exists && limit.frame.midY > top { break }
                app.swipeDown()
            }
            select(2, in: "departure.limit")
            type("0", in: "departure.latitude")
            type("44.8", in: "departure.longitude")
            find(text("departure.time"))
            capture("\(locale) time")
            find(text("departure.latest"))
            capture("\(locale) latest")
            find(text("departure.sources"))
            capture("\(locale) end")
            text("departure.sources").tap()
            capture("\(locale) sources")
            app.terminate()
        }
    }
}
