import XCTest

@MainActor
final class ExperienceFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Each step has a way out, and Urgent opens above the tour and returns to it.
    func testTourKeepsUrgentAndSkipOnEachStep() {
        launch("ru-GE", large: true, arguments: ["-showTour"])
        XCTAssertTrue(any("tour.title").appears(timeout: 12))
        tap(app.buttons["public.urgent"].firstMatch)
        XCTAssertTrue(app.buttons["public.close"].appears())
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        var steps = 1
        while app.buttons["tour.next"].exists, steps < 10 {
            XCTAssertTrue(app.buttons["tour.skip"].isHittable && app.buttons["public.urgent"].firstMatch.isHittable, "\(steps)")
            capture("Tour-\(steps)")
            app.buttons["tour.next"].tap()
            steps += 1
        }
        XCTAssertGreaterThanOrEqual(steps, 5)
        // The last step opens the optional setup without a household entry.
        app.buttons["tour.setup"].tap()
        XCTAssertTrue(any("prepare.household").appears())
        capture("Preparation")
        back()
        app.buttons["Настройки"].firstMatch.tap()
        tap(any("settings.tour"))
        XCTAssertTrue(app.buttons["tour.skip"].appears())
        app.buttons["tour.skip"].tap()
        XCTAssertTrue(any("settings.tour").appears())
    }

    /// A locked plan shows only public lines in the mode that the user selected. The simple view keeps Urgent and asks to unlock for the plan.
    func testLockedModeAndSimpleView() {
        launch("en-GE")
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        app.buttons["now.declineNext"].tap()
        XCTAssertTrue(app.buttons["now.next"].disappears())
        app.buttons["now.mode"].tap()
        tap(app.buttons["Evacuation"])
        XCTAssertTrue(app.buttons["now.next"].appears())
        XCTAssertTrue(app.reach(app.buttons["now.unlock"]))
        capture("Evacuation-locked")
        for id in ["now.gathering", "now.route", "now.documents", "now.things", "now.member"] { XCTAssertFalse(any(id).exists, id) }
        tap(app.buttons["now.simple"])
        XCTAssertTrue(any("simple.call").appears())
        capture("Simple")
        any("simple.point").tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        back()
        tap(any("simple.urgent"))
        XCTAssertTrue(app.navigationBars["Urgent"].appears())
        back()
        tap(any("simple.off"))
        tap(app.buttons["now.mode"])
        XCTAssertTrue(app.buttons["Evacuation"].appears())
    }
}
