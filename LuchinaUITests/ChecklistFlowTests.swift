import XCTest

@MainActor
final class ChecklistFlowTests: XCTestCase {
    private let app = XCUIApplication()

    func testLeavingHomeWorksWithALockedPlan() {
        launch("en-GE")
        tap(app.buttons["now.mode"])
        app.buttons["Evacuation"].tap()
        tap(app.buttons["now.things"])
        XCTAssertTrue(app.staticTexts["Items left — 12"].appears())
        let first = app.buttons["checklist.item.people"]
        XCTAssertEqual(first.value as? String, "Not marked")
        tap(first)
        XCTAssertTrue(first.shows("Done"))
        XCTAssertTrue(app.staticTexts["Items left — 11"].appears())
        tap(app.buttons["checklist.menu.pets"])
        app.buttons["Not needed"].tap()
        XCTAssertTrue(app.buttons["checklist.item.pets"].shows("Not needed"))
        capture("Leaving home, locked")
        app.navigationBars.buttons["public.urgent"].tap()
        XCTAssertTrue(app.buttons["public.close"].appears())
        app.buttons["public.close"].tap()
        tap(app.buttons["checklist.clear"])
        app.buttons["checklist.confirmClear"].firstMatch.tap()
        XCTAssertTrue(app.reach(app.buttons["checklist.clear"], shortDrags: true) || app.buttons["checklist.clear"].exists)
        XCTAssertFalse(app.buttons["checklist.clear"].isEnabled)
    }

    func testPrivateListKeepsMarksAndOwnItems() {
        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklist.family-communication"])
        XCTAssertFalse(app.buttons["checklist.item.remote-contact"].isEnabled)
        capture("Family communication, locked")
        tap(app.buttons["checklist.unlock"])
        XCTAssertTrue(app.staticTexts["Items left — 10"].appears())
        XCTAssertTrue(app.buttons["checklist.item.remote-contact"].label.hasSuffix("Not in the plan"))
        tap(app.buttons["checklist.item.remote-contact"])
        XCTAssertTrue(app.buttons["checklist.item.remote-contact"].shows("Done"))
        let field = app.descendants(matching: .any)["checklist.new"].firstMatch
        tap(field)
        field.typeText("Call Ben")
        tap(app.buttons["checklist.add"])
        XCTAssertTrue(app.buttons["Call Ben"].appears())
        XCTAssertTrue(app.reach(app.buttons["checklist.clear"]))
        XCTAssertFalse(app.buttons["checklist.finish"].isEnabled)
        capture("Family communication, own item")
        // Back in the list of lists, the count includes the own item.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["checklist.family-communication"].label.contains("Items left — 10"))
    }

    func testPreparationOpensTheThreatListsAndShopping() {
        launch("en-GE")
        tap(app.buttons["now.mode"])
        app.buttons["Preparation"].tap()
        tap(app.buttons["now.checklist.power-cut"])
        XCTAssertTrue(app.reach(app.buttons["checklist.urgentGuide"]))
        capture("Power cut, locked")
        tap(app.buttons["checklist.unlock"])
        XCTAssertTrue(app.staticTexts["Items left — 15"].appears())
        tap(app.buttons["checklist.shop"])
        XCTAssertTrue(app.buttons["Add to the shopping list — 0"].appears())
        capture("Power cut, shopping and next check")
        tap(app.buttons["checklist.shopping"])
        XCTAssertTrue(app.reach(app.buttons["purchase.saved"].firstMatch))
        capture("Shopping list from a checklist")
        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["checklist.interval"])
        app.buttons["90 d"].tap()
        capture("Power cut, own interval")
    }

    func testListsInRussianWithLargeText() {
        launch("ru-GE", large: true)
        tap(app.buttons["now.checklists"])
        capture("Lists, large Russian text")
        tap(app.buttons["checklist.leaving-home"])
        XCTAssertTrue(app.descendants(matching: .any)["checklist.note"].firstMatch.appears())
        capture("Leaving home, large Russian text")
        tap(app.buttons["checklist.item.people"])
        XCTAssertTrue(app.buttons["checklist.item.people"].shows("Готово"))
        capture("Leaving home, large Russian items")
        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["checklist.storm"])
        XCTAssertTrue(app.descendants(matching: .any)["checklist.note"].firstMatch.appears())
        capture("Storm, large Russian text")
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
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
