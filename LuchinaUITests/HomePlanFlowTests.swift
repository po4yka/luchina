import XCTest

@MainActor
final class HomePlanFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func open(_ locale: String = "en-001", size: String? = nil, arguments: [String] = [], home: Bool = true) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
        guard home else { return }
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["family.home"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func save() {
        let button = app.buttons["editor.save"]
        XCTAssertTrue(button.appears() && button.isEnabled)
        button.tap()
        XCTAssertTrue(button.disappears())
    }

    private func enter(_ value: String, in id: String) {
        let field = app.descendants(matching: .any)[id].firstMatch
        tap(field)
        field.typeText(value)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testDrawnRoomWithTwoWaysOut() {
        open()
        capture("empty")
        tap(app.buttons["home.draw"])
        enter("Studio", in: "room.name")
        for kind in ["Door", "Window"] {
            tap(app.buttons["room.addOpening"])
            tap(app.buttons[kind])
            XCTAssertTrue(app.buttons[kind].disappears())
        }
        app.dismissEditorKeyboard()
        let ways = app.switches.matching(identifier: "room.way")
        XCTAssertTrue(app.reach(ways.element(boundBy: 0), shortDrags: true))
        ways.element(boundBy: 0).flip()
        let warning = app.staticTexts["No second way out is marked."]
        XCTAssertTrue(app.reach(warning, shortDrags: true))
        XCTAssertTrue(app.reach(ways.element(boundBy: 1)))
        ways.element(boundBy: 1).flip()
        XCTAssertTrue(warning.disappears())
        save()
        let room = app.buttons["home.room"].firstMatch
        XCTAssertTrue(app.reach(room))
        XCTAssertTrue(room.label.contains("Studio") && room.label.contains("Ways out: 1 · Door, ") && room.label.contains("; 2 · Window, "), room.label)
        XCTAssertFalse(app.buttons["home.missingWay"].exists)

        tap(app.buttons["home.addMark"])
        tap(app.buttons["Gas shutoff"])
        enter("Under the sink", in: "mark.note")
        capture("mark")
        save()
        let mark = app.buttons["home.mark"].firstMatch
        XCTAssertTrue(app.reach(mark))
        XCTAssertTrue(mark.label.contains("Gas shutoff") && mark.label.contains("Studio — Near: 1 · Door, ") && mark.label.contains(" — Under the sink"), mark.label)

        tap(app.buttons["home.paper"])
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears() && app.buttons["paper.share"].isHittable)
        capture("paper")
    }

    func testOutlineAndRemoval() {
        open(arguments: ["-sampleRooms"])
        tap(app.buttons["home.draw"])
        tap(app.buttons["room.outline"])
        enter("6", in: "outline.width")
        enter("5", in: "outline.length")
        tap(app.buttons["outline.rectangle"])
        capture("outline")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Area: 30 m²'")).firstMatch.appears())
        save()
        let rooms = app.buttons.matching(identifier: "home.room")
        XCTAssertTrue(app.reach(rooms.element(boundBy: 2)))
        rooms.element(boundBy: 2).tap()
        tap(app.buttons["item.remove"])
        tap(app.buttons["item.confirmRemove"].firstMatch)
        XCTAssertTrue(app.buttons["editor.save"].disappears())
        XCTAssertTrue(rooms.element(boundBy: 2).disappears())
    }

    /// The simulator has no LiDAR, so this also checks an iPhone without it.
    func testScanWithoutLiDARLeadsToTheDrawing() {
        open()
        tap(app.buttons["home.scan"])
        XCTAssertTrue(app.staticTexts["This iPhone cannot scan rooms"].appears())
        capture("no-lidar")
        tap(app.buttons["scan.draw"])
        XCTAssertTrue(app.descendants(matching: .any)["room.name"].firstMatch.appears())
    }

    func testGuideOpensThePlanAfterTheIdentityCheck() {
        open(arguments: ["-sampleRooms"], home: false)
        app.openTab(4)
        let search = app.searchFields.firstMatch
        tap(search)
        search.typeText("escape plan")
        tap(app.buttons.containing(NSPredicate(format: "label CONTAINS 'Home fire safety and escape plan'")).firstMatch)
        tap(app.buttons["guide.homePlan"])
        tap(app.buttons["private.unlock"])
        tap(app.buttons["home.paper"])
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears())
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.buttons["paper.print"].disappears())
        XCTAssertFalse(app.buttons["home.paper"].exists)
    }

    /// A lock keeps Settings and the urgent guides above it. A private screen must not open there.
    func testUrgentGuideAboveSettingsHasNoLinkToThePlan() throws {
        open(home: false)
        app.navigationBars.buttons["Settings"].tap()
        tap(app.buttons["settings.packages"])
        XCTAssertTrue(app.navigationBars["Settings"].disappears())
        let urgent = app.navigationBars.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.last { $0.isHittable }
        try XCTUnwrap(urgent).tap()
        let search = app.searchFields.firstMatch
        tap(search)
        search.typeText("escape plan")
        tap(app.buttons.containing(NSPredicate(format: "label CONTAINS 'Home fire safety and escape plan'")).firstMatch)
        XCTAssertTrue(app.buttons["guide.read"].firstMatch.appears())
        XCTAssertFalse(app.buttons["guide.homePlan"].exists)
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.buttons["guide.read"].firstMatch.appears())
        XCTAssertFalse(app.buttons["guide.homePlan"].waitForExistence(timeout: 3))
    }

    private func look(_ locale: String, _ size: String? = nil) {
        open(locale, size: size, arguments: ["-sampleRooms"])
        XCTAssertTrue(app.buttons["home.arrange"].appears())
        capture("plan-\(locale)")
        tap(app.buttons["home.arrange"])
        XCTAssertTrue(app.reach(app.buttons["arrange.turn"]))
        capture("arrange-\(locale)")
        app.buttons["arrange.turn"].tap()
        save()
        let room = app.buttons["home.room"].firstMatch
        XCTAssertTrue(app.reach(room, shortDrags: true))
        capture("rooms-\(locale)")
        app.tapVisibleRow(room)
        XCTAssertTrue(app.buttons["editor.save"].appears())
        XCTAssertTrue(app.reach(app.switches["room.way"].firstMatch, shortDrags: true))
        capture("room-\(locale)")
    }

    func testRussianWithLargeText() { look("ru-GE", "UICTContentSizeCategoryAccessibilityXXXL") }
    func testGermanWithLargeText() { look("de-DE", "UICTContentSizeCategoryAccessibilityXL") }
    func testGeorgian() { look("ka-GE") }
}
