import XCTest

@MainActor
final class SkyFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openSky(_ locale: String = "en-GE", sensors: String = "on", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", sensors]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        let tool = app.buttons["tool.sky"]
        let tools = app.buttons["now.tools"]
        find(tools)
        tools.tap()
        find(tool)
        tool.tap()
    }

    private func find(_ element: XCUIElement) {
        if element.waitForExistence(timeout: 4), element.isHittable { return }
        for _ in 0 ..< 14 {
            app.swipeUp()
            if element.exists, element.isHittable { return }
        }
        XCTFail("\(element)")
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func text(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func testSkyForThePositionAndForCoordinates() {
        openSky()
        find(text("sky.moon"))
        capture("sky")
        find(app.buttons["sky.stars"])
        app.buttons["sky.stars"].tap()
        find(text("stars.follows"))
        capture("stars")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        for _ in 0 ..< 4 { app.swipeDown() }
        let manual = app.switches["sky.manual"].firstMatch
        find(manual)
        manual.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(text("sky.invalid").waitForExistence(timeout: 4))
        for (field, value) in [("sky.latitude", "69.65"), ("sky.longitude", "-120")] {
            find(text(field))
            text(field).tap()
            text(field).typeText(value)
        }
        // The simulator uses the time zone of the Mac or runner, so only the calculation is checked here.
        XCTAssertTrue(text("sky.invalid").waitForNonExistence(timeout: 4))
        app.swipeUp()
        find(app.buttons["sky.stars"])
        app.buttons["sky.stars"].tap()
        find(text("stars.compass"))
        XCTAssertTrue(text("stars.compass").label.contains("another place"))
        XCTAssertFalse(text("stars.selectedTime").exists)
        capture("coordinates")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        for _ in 0 ..< 4 { app.swipeDown() }
        let now = app.switches["sky.now"].firstMatch
        find(now)
        now.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        find(app.buttons["sky.stars"])
        app.buttons["sky.stars"].tap()
        XCTAssertTrue(text("stars.selectedTime").waitForExistence(timeout: 8))
        capture("selected-time")
    }

    func testSkyWithoutLocationAtLargeText() {
        for locale in ["ru-RU", "ka-GE", "de-DE"] {
            openSky(locale, sensors: "denied", large: true)
            find(text("sky.denied"))
            capture("denied-\(locale)")
            app.terminate()
        }
    }
}
