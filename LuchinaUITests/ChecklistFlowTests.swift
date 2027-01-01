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

    func testOwnListIsPrivateAndCanChange() {
        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklists.unlock"])
        let name = app.descendants(matching: .any)["checklists.name"].firstMatch
        tap(name)
        name.typeText("Summer house")
        tap(app.buttons["checklists.create"])
        tap(app.buttons["checklist.own"].firstMatch)
        XCTAssertTrue(app.navigationBars["Summer house"].appears())
        for text in ["Keys", "Water"] {
            let field = app.descendants(matching: .any)["checklist.new"].firstMatch
            tap(field)
            field.typeText(text)
            tap(app.buttons["checklist.add"])
            XCTAssertTrue(app.buttons[text].appears())
        }
        tap(app.buttons["checklist.menu.own"].firstMatch)
        app.buttons["Move down"].tap()
        XCTAssertTrue(app.buttons.matching(identifier: "checklist.item.own").firstMatch.label.hasPrefix("Water"))
        tap(app.buttons["checklist.menu.own"].firstMatch)
        app.buttons["Edit"].tap()
        let text = app.descendants(matching: .any)["checklist.text"].firstMatch
        XCTAssertTrue(text.appears())
        text.tap()
        text.typeText(" 5 L")
        capture("Own list, editor")
        app.buttons["checklist.saveText"].tap()
        XCTAssertTrue(app.buttons["Water 5 L"].appears() || app.buttons[" 5 LWater"].exists)
        capture("Own list")
        tap(app.buttons["checklist.print"])
        capture("Own list, print options")
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears())
        capture("Own list, paper")
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["checklist.delete"])
        app.buttons["checklist.confirmDelete"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["checklists.name"].firstMatch.appears() || app.reach(app.descendants(matching: .any)["checklists.name"].firstMatch))
        XCTAssertFalse(app.buttons["checklist.own"].exists)
    }

    func testReadyListPrintsWithALockedPlan() {
        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklist.power-restored"])
        tap(app.buttons["checklist.item.wiring"])
        tap(app.buttons["checklist.print"])
        XCTAssertTrue(app.switches["paper.marks"].appears())
        XCTAssertFalse(app.switches["paper.own"].exists)
        app.switches["paper.marks"].switches.firstMatch.tap()
        capture("Power is back, print options")
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears())
        capture("Power is back, paper")
    }

    /// The rhythm of a guide locks the plan above the open preview.
    func testPrivatePaperClosesAfterAToolLocksThePlan() {
        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklists.unlock"])
        let name = app.descendants(matching: .any)["checklists.name"].firstMatch
        tap(name)
        name.typeText("Summer house")
        tap(app.buttons["checklists.create"])
        tap(app.buttons["checklist.own"].firstMatch)
        XCTAssertTrue(app.navigationBars["Summer house"].appears())
        tap(app.buttons["checklist.print"])
        tap(app.buttons["paper.preview"])
        lockWithRhythm()
        XCTAssertTrue(app.buttons["paper.print"].disappears())
        XCTAssertFalse(app.navigationBars["Summer house"].exists)
        XCTAssertFalse(app.buttons["Summer house"].exists)
        capture("Own list, paper after a lock")
        app.terminate()

        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklist.storm"])
        tap(app.buttons["checklist.unlock"])
        let item = app.descendants(matching: .any)["checklist.new"].firstMatch
        tap(item)
        item.typeText("Boat")
        tap(app.buttons["checklist.add"])
        XCTAssertTrue(app.buttons["Boat"].appears())
        tap(app.buttons["checklist.print"])
        XCTAssertTrue(app.switches["paper.own"].appears())
        app.switches["paper.own"].switches.firstMatch.tap()
        tap(app.buttons["paper.preview"])
        lockWithRhythm()
        XCTAssertTrue(app.buttons["paper.print"].disappears())
        XCTAssertTrue(app.buttons["paper.preview"].exists)
    }

    private func lockWithRhythm() {
        XCTAssertTrue(app.buttons["paper.print"].appears())
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(app.buttons["public.close"].appears())
        let card = app.buttons["guide.cpr-adult"]
        tap(card)
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.appears())
        XCTAssertTrue(card.disappears())
        for _ in 0 ..< 4 { next.tap() }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].appears())
        app.buttons["guide.rhythm"].tap()
        for _ in 0 ..< 3 where !app.buttons["public.close"].isHittable { app.navigationBars.buttons.firstMatch.tap() }
        app.buttons["public.close"].tap()
    }

    func testRehearsalUsesTheCommonMarks() {
        launch("en-GE")
        tap(app.buttons["now.checklists"])
        tap(app.buttons["checklist.rehearsal"])
        let step = app.buttons["checklist.item.rehearsal.guide"]
        tap(step)
        XCTAssertTrue(step.shows("Done"))
        XCTAssertFalse(app.buttons["rehearsal.finish"].isEnabled)
        XCTAssertFalse(app.buttons["checklist.menu.rehearsal.guide"].exists)
        capture("Rehearsal")
        tap(app.buttons["checklist.clear"])
        XCTAssertTrue(step.shows("Not marked"))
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
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.reach(app.buttons["checklists.unlock"]))
        capture("Own lists locked, large Russian text")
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
