import XCTest

@MainActor
final class QuakeFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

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

    private func enter(_ value: String, in id: String) {
        tap(any(id))
        any(id).typeText(value)
    }

    private func save() {
        let button = app.buttons["editor.save"]
        XCTAssertTrue(button.isEnabled)
        button.tap()
        XCTAssertTrue(button.disappears(timeout: 8))
    }

    /// Opens the check from the Now tab. The plan is locked and empty.
    private func open(_ locale: String, large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(any("now.prepare"))
        tap(any("prepare.quake"))
        XCTAssertFalse(any("quake.addRoom").exists)
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(any("quake.limit").appears(timeout: 12))
    }

    private func addRoom(_ name: String, answers: [String]) {
        tap(any("quake.addRoom"))
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        enter(name, in: "quake.name")
        for answer in answers {
            let row = app.switches["quake.answer.\(answer)"].firstMatch
            XCTAssertTrue(app.reach(row))
            row.switches.firstMatch.tap()
            XCTAssertEqual(row.value as? String, "1")
        }
        capture("Quake answers")
        save()
    }

    func testARoomWithoutAScanKeepsItsMarksAndOwnItems() {
        open("en-GE")
        addRoom("Bedroom", answers: ["tall", "bedTall"])
        tap(any("quake.room"))
        XCTAssertTrue(any("quake.limit").label.contains("does not show that a room"))
        XCTAssertEqual(any("quake.left").label, "Left to look at — 7 of 7")
        capture("Quake list")
        tap(any("quake.item.tall"))
        tap(app.buttons["Done"].firstMatch)
        tap(any("quake.item.waterHeater"))
        tap(app.buttons["Not applicable"].firstMatch)
        tap(any("quake.add"))
        enter("Fish tank", in: "quake.text")
        save()
        XCTAssertTrue(app.reach(any("quake.item.own")))
        XCTAssertTrue(any("quake.item.own").label.contains("Fish tank"))
        capture("Quake own item")
        // The list comes from the plan again.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(any("quake.room").label.contains("6 of 8"))
        tap(any("quake.room"))
        XCTAssertTrue(app.reach(any("quake.item.tall")))
        XCTAssertTrue(any("quake.item.tall").label.contains("Done"))
        XCTAssertTrue(app.buttons["public.urgent"].firstMatch.isHittable)
        tap(any("quake.answers"))
        tap(app.buttons["item.remove"])
        tap(app.buttons["item.confirmRemove"].firstMatch)
        XCTAssertTrue(any("quake.addRoom").appears(timeout: 8))
        XCTAssertFalse(any("quake.room").exists)
    }

    func testAScannedRoomShowsWhatTheScanFound() {
        open("en-GE", arguments: ["-sampleRooms"])
        XCTAssertFalse(any("quake.scan").exists)
        tap(any("quake.room"))
        XCTAssertTrue(app.staticTexts["Found in the scan"].exists)
        // English text still uses the selected region for the decimal separator.
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1)).locale(Locale(identifier: "en-GE"))
        let size = "\(1.2.formatted(format)) m wide. Its top is about \(2.0.formatted(format)) m"
        let item = any("quake.item.tall").label.replacing(/\s+/, with: " ")
        XCTAssertTrue(item.contains(size), item)
        capture("Quake scanned room")
        tap(any("quake.item.tall"))
        tap(app.buttons["Done"].firstMatch)
        XCTAssertTrue(any("quake.item.tall").label.contains("Done"))
        tap(any("quake.answers"))
        XCTAssertTrue(app.switches["quake.answer.fridge"].firstMatch.exists)
        capture("Quake scanned room answers")
        app.buttons["editor.cancel"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // The rules find nothing in the second room. The limits stay on the screen.
        tap(app.descendants(matching: .any).matching(identifier: "quake.room").element(boundBy: 1))
        XCTAssertTrue(any("quake.nothing").appears())
        capture("Quake scanned room without findings")
    }

    func testLanguagesAndLargeText() {
        for (locale, large) in [("ru-GE", true), ("de-DE", false), ("ka-GE", false), ("ka-GE", true)] {
            open(locale, large: large)
            capture("Quake \(locale) \(large) rooms")
            addRoom("Test", answers: ["bedWindow", "door"])
            tap(any("quake.room"))
            for page in 1 ... 14 where !any("quake.add").isHittable {
                capture("Quake \(locale) \(large) \(page)")
                app.swipeUp()
            }
            XCTAssertTrue(any("quake.add").isHittable, locale)
            capture("Quake \(locale) \(large) end")
            app.terminate()
        }
    }

    func testTheRoomOpensItsCheck() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-sampleRooms"]
        app.launch()
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["family.home"])
        tap(app.buttons["home.room"].firstMatch)
        tap(app.buttons["room.quake"])
        XCTAssertTrue(any("quake.limit").appears(timeout: 8))
        XCTAssertTrue(any("quake.item.tall").exists)
        capture("Quake from the room")
    }

    func testTheGuideOpensTheCheck() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        app.launch()
        app.openTab(4)
        let field = app.searchFields.firstMatch
        tap(field)
        field.typeText("Prepare for an earthquake\n")
        tap(any("guide.earthquake-prepare"))
        XCTAssertFalse(any("guide.quakeCheck").exists)
        for _ in 0 ..< 3 { app.buttons["guide.next"].tap() }
        tap(any("guide.quakeCheck"))
        XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
        capture("Quake from the guide")
    }
}
