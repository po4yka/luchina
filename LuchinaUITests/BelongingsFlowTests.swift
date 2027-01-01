import XCTest

/// The record of belongings with synthetic data.
@MainActor
final class BelongingsFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", large: Bool = false, rooms: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        if rooms { app.launchArguments.append("-sampleRooms") }
        app.launch()
        open()
    }

    private func open() {
        app.openTab(1)
        XCTAssertFalse(any("family.belongings").exists)
        tap(app.buttons["private.unlock"])
        tap(any("family.belongings"))
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    /// The element can be above the visible part of the list.
    private func tapAbove(_ element: XCUIElement) {
        for _ in 0 ..< 8 where !(element.exists && element.isHittable) { app.swipeDown() }
        tap(element)
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func type(_ text: String, in id: String) {
        tap(any(id))
        any(id).typeText(text)
        app.dismissEditorKeyboard()
    }

    private func addPhoto() {
        let photo = any("record.before.synthetic")
        XCTAssertTrue(app.reach(photo, shortDrags: true))
        photo.tap()
        XCTAssertTrue(app.reach(any("record.photo.before"), shortDrags: true))
    }

    /// One room and one thing in it, each with a synthetic photo.
    private func addRoomAndThing(_ locale: String = "en-001") {
        capture("empty-\(locale)")
        tap(any("record.addRoom"))
        type("Synthetic kitchen", in: "room.name")
        addPhoto()
        capture("room-form-\(locale)")
        tap(any("editor.save"))
        XCTAssertTrue(any("record.advice").appears())
        capture("advice-\(locale)")
        tap(any("record.advice.close"))
        XCTAssertTrue(any("record.advice").disappears())
        let room = any("record.room")
        for _ in 0 ..< 8 where !(room.exists && room.isHittable) { app.swipeDown() }
        app.tapVisibleRow(room)
        XCTAssertTrue(any("room.edit").appears(), locale)
        let add = any("room.addThing")
        XCTAssertTrue(app.reach(add, shortDrags: true), locale)
        add.tap()
        type("Synthetic lamp", in: "thing.name")
        addPhoto()
        capture("thing-form-\(locale)")
    }

    func testRecordComparisonAndPreview() {
        launch()
        addRoomAndThing()
        tap(any("thing.readSerial"))
        tap(any("serial.synthetic"))
        // The number is only a suggestion before the confirmation.
        XCTAssertTrue(any("serial.value").appears(timeout: 30))
        capture("serial")
        tap(any("serial.value"))
        let confirm = app.alerts.buttons["Confirm"]
        XCTAssertTrue(confirm.appears())
        confirm.tap()
        let serial = any("thing.serial")
        XCTAssertTrue(app.reach(serial, shortDrags: true))
        let number = NSPredicate(format: "value CONTAINS %@", "12345678")
        expectation(for: number, evaluatedWith: serial)
        waitForExpectations(timeout: 8)
        tap(any("editor.save"))
        XCTAssertTrue(any("record.thing").appears())
        XCTAssertTrue(app.reach(any("record.unpriced")))
        capture("room")
        back()
        tap(any("record.compare"))
        tap(any("comparison.start"))
        type("Synthetic flood", in: "event.name")
        tap(any("editor.save"))
        tap(any("comparison.thing"))
        tap(any("record.after.synthetic"))
        XCTAssertTrue(app.reach(any("record.photo.after")))
        tapAbove(any("comparison.condition"))
        app.buttons["Damaged"].firstMatch.tap()
        app.swipeDown()
        capture("side-by-side")
        tap(any("editor.save"))
        XCTAssertTrue(any("comparison.damaged").appears())
        capture("comparison")
        back()
        tap(any("record.export"))
        capture("report")
        tap(any("report.preview"))
        XCTAssertTrue(any("paper.page").appears(timeout: 20))
        XCTAssertTrue(any("paper.share").exists)
        capture("pdf")
        // A lock closes the open PDF, and the record stays.
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 1).appears())
        XCTAssertFalse(any("paper.page").exists)
        open()
        XCTAssertTrue(any("record.room").appears())
        XCTAssertFalse(any("record.advice").exists)
    }

    /// A room of the record can use a room that the household already has.
    func testRoomPlan() {
        launch(rooms: true)
        tap(any("record.addRoom"))
        type("Synthetic room", in: "room.name")
        tap(any("room.planPicker"))
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Living room'"))
        XCTAssertTrue(options.firstMatch.appears())
        options.firstMatch.tap()
        capture("plan-picker")
        tap(any("editor.save"))
        XCTAssertTrue(any("record.advice.close").appears())
        tap(any("record.advice.close"))
        tapAbove(any("record.room"))
        XCTAssertTrue(app.reach(any("room.plan")))
        capture("room-plan")
        back()
        tap(any("record.export"))
        XCTAssertTrue(app.reach(any("report.plans")))
        XCTAssertTrue(app.reach(any("report.preview")))
        tap(any("report.preview"))
        XCTAssertTrue(any("paper.page").appears(timeout: 20))
        capture("pdf-plan")
        app.sendToBackground()
        app.activate()
        open()
        // The user can delete the plan, and the room stays.
        tap(any("record.room"))
        tap(any("room.edit"))
        tap(any("room.deletePlan"))
        tap(any("room.deletePlan.confirm"))
        XCTAssertTrue(any("room.deletePlan").disappears())
        tap(any("editor.save"))
        XCTAssertFalse(any("room.plan").exists)
    }

    private func look(_ locale: String, large: Bool) {
        launch(locale, large: large)
        addRoomAndThing(locale)
        tap(any("editor.save"))
        back()
        XCTAssertTrue(app.reach(any("record.compare")))
        capture("record-\(locale)")
        tap(any("record.export"))
        capture("report-\(locale)")
        XCTAssertTrue(app.reach(any("report.preview")))
        capture("report-end-\(locale)")
        back()
        tap(any("record.compare"))
        capture("start-\(locale)")
        tap(any("comparison.start"))
        type("Synthetic", in: "event.name")
        tap(any("editor.save"))
        XCTAssertTrue(any("comparison.unknown").appears())
        capture("comparison-\(locale)")
        tap(any("comparison.thing"))
        XCTAssertTrue(any("comparison.before").appears())
        capture("side-by-side-\(locale)")
    }

    func testRussianWithLargeText() { look("ru-RU", large: true) }
    func testGermanWithLargeText() { look("de-DE", large: true) }
    func testGeorgianInGeorgia() { look("ka-GE", large: false) }
}
