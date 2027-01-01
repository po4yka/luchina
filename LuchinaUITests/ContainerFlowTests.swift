import XCTest

/// Measures a container by hand, saves the water and checks where it counts.
@MainActor
final class ContainerFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func openTool() {
        tap(app.buttons["now.tools"])
        tap(app.buttons["tool.container"])
        XCTAssertTrue(any("container.printed.note").appears())
    }

    private func enter(_ value: String, in id: String) {
        tap(any(id))
        any(id).typeText(value)
    }

    private func select(_ picker: String, _ option: String) {
        tap(any(picker))
        let button = app.buttons[option].firstMatch
        XCTAssertTrue(button.appears())
        button.tap()
        XCTAssertTrue(any(picker).appears())
    }

    private func attach(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// The tool calculates with a locked plan. Only the save asks for the plan.
    func testMeasureByHandAndSaveBothUses() {
        launch()
        openTool()
        enter("40", in: "container.length")
        enter("30", in: "container.width")
        enter("50", in: "container.height")
        XCTAssertFalse(any("container.result").exists)
        select("container.fill", "Partly filled")
        enter("20", in: "container.water")
        XCTAssertTrue(app.reach(any("container.range")))
        XCTAssertTrue(any("container.range").label.contains("21–27 L") || any("container.range").value as? String == "21–27 L", any("container.range").debugDescription)
        attach("Container-result")

        tap(app.buttons["container.save"])
        tap(app.buttons["private.unlock"])
        let quantity = any("container.quantity")
        XCTAssertTrue(quantity.appears())
        // The low end, so that the supply is not too high.
        XCTAssertEqual(quantity.value as? String, "21")
        let save = app.buttons["editor.save"]
        XCTAssertFalse(save.isEnabled)
        attach("Container-save")
        tap(any("container.use.other"))
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(save.disappears())
        XCTAssertTrue(app.reach(any("container.saved")))

        // Leave the tool so its numeric keyboard does not cover the tabs.
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.disappears())
        app.tabBars.buttons["Supplies"].tap()
        let water = app.buttons["inventory.category.water"]
        XCTAssertTrue(water.appears())
        tap(water)
        enter("2", in: "rate.person.0")
        save.tap()
        XCTAssertTrue(save.disappears())
        // The water for other uses does not count.
        XCTAssertTrue(water.label.contains("Add batch"), water.label)

        tap(app.buttons["inventory.container"])
        tap(app.buttons["container.printed"])
        XCTAssertTrue(quantity.appears())
        tap(any("container.use.drinking"))
        XCTAssertFalse(save.isEnabled)
        enter("10", in: "container.quantity")
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(save.disappears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(water.appears())
        XCTAssertTrue(water.label.contains("5 d"), water.label)
        tap(app.buttons["Items and history"])
        XCTAssertTrue(app.staticTexts["Water, not for drinking"].firstMatch.appears() || app.buttons.matching(NSPredicate(format: "label CONTAINS 'Water, not for drinking'")).firstMatch.appears())
        attach("Container-batches")
    }

    func testCameraStatesKeepManualEntry() {
        launch(arguments: ["-simulateSensors", "denied"])
        openTool()
        tap(app.buttons["container.camera"])
        XCTAssertTrue(any("container.camera.problem").appears())
        attach("Container-camera-denied")
        tap(app.buttons["container.camera.manual"])
        XCTAssertTrue(any("container.length").appears())
        app.terminate()

        // The simulator has no world tracking.
        launch()
        openTool()
        tap(app.buttons["container.camera"])
        XCTAssertTrue(any("container.camera.problem").appears())
        XCTAssertTrue(app.buttons["container.camera.manual"].exists)
        app.terminate()

        launch(arguments: ["-simulateSensors", "on"])
        openTool()
        tap(app.buttons["container.camera"])
        for size in 0 ..< 3 {
            let place = app.buttons["container.camera.place"]
            XCTAssertTrue(place.appears())
            place.tap()
            place.tap()
            if size == 0 { attach("Container-camera") }
            app.buttons["container.camera.use"].tap()
        }
        XCTAssertTrue(any("container.height").appears())
        XCTAssertTrue(app.reach(any("container.height")))
        XCTAssertEqual(any("container.height").value as? String, "30")

        // The iPhone locks while the user measures.
        app.sendToBackground()
        app.activate()
        openTool()
        XCTAssertTrue(app.reach(any("container.length")))
        XCTAssertEqual(any("container.length").value as? String, "30")
        tap(app.buttons["container.clear"])
        XCTAssertTrue(app.buttons["container.clear"].disappears())
    }

    /// Pictures for the check of the text. Each step must stay reachable with large text.
    func testLanguagesWithLargeText() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL", "-simulateSensors", "on"]
        for (locale, full) in [("ru-GE", "Полная до верха"), ("de-DE", "Bis oben voll"), ("fr-FR", "Rempli jusqu’en haut"), ("ka-GE", "ბოლომდე სავსე")] {
            launch(locale, arguments: large)
            openTool()
            attach("Container-top-\(locale)")
            tap(app.buttons["container.camera"])
            for size in 0 ..< 3 {
                let place = app.buttons["container.camera.place"]
                XCTAssertTrue(place.appears() && place.isHittable, locale)
                if size == 0 { attach("Container-camera-\(locale)") }
                place.tap()
                place.tap()
                XCTAssertTrue(app.buttons["container.camera.use"].isHittable, locale)
                app.buttons["container.camera.use"].tap()
            }
            select("container.fill", full)
            attach("Container-level-\(locale)")
            XCTAssertTrue(app.reach(any("container.range")), locale)
            attach("Container-result-\(locale)")
            tap(app.buttons["container.save"])
            tap(app.buttons["private.unlock"])
            XCTAssertTrue(any("container.quantity").appears())
            attach("Container-save-\(locale)")
            XCTAssertTrue(app.reach(any("container.use.other")), locale)
            attach("Container-use-\(locale)")
            app.terminate()
        }
    }
}
