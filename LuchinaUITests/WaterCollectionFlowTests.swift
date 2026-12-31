import XCTest

@MainActor
final class WaterCollectionFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func open(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        for id in ["now.tools", "tool.waterCollection"] {
            find(app.buttons[id])
            app.buttons[id].tap()
        }
        find(text("collection.warning"))
    }

    private func find(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
    }

    private func text(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func enter(_ value: String, _ id: String) {
        let field = text("collection.\(id)")
        find(field)
        field.tap()
        field.typeText(value)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testRainWithALockedPlan() {
        open("ru-GE")
        XCTAssertFalse(text("collection.volume").exists)
        enter("50", "area")
        enter("10", "rainfall")
        find(text("collection.volume"))
        XCTAssertTrue(text("collection.volume").label.contains("375–450"))
        capture("rain-ru")
        enter("2", "people")
        enter("15", "rate")
        find(text("collection.days"))
        XCTAssertTrue(text("collection.days").label.contains("12–15"))
        capture("days-ru")
        find(text("collection.children"))
        find(text("collection.risks"))
        capture("risks-ru")
        find(app.buttons["collection.guide.safer-water"])
        app.buttons["collection.guide.safer-water"].tap()
        find(text("guide.instruction"))
    }

    func testBathInUSUnitsWithLargeText() {
        open("de-US", large: true)
        capture("top-de")
        app.segmentedControls["collection.source"].buttons.element(boundBy: 1).tap()
        find(text("collection.shape"))
        text("collection.shape").tap()
        app.buttons["Badewanne"].tap()
        enter("60", "length")
        enter("24", "width")
        capture("fields-de")
        enter("12", "depth")
        find(text("collection.volume"))
        XCTAssertTrue(text("collection.volume").label.contains("gal"))
        capture("volume-de")
        find(text("collection.children"))
        capture("children-de")
    }
}
