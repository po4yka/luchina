import XCTest

/// Scans synthetic labels. The simulator has no camera, so each scan reads one image file.
@MainActor
final class SupplyFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private let photo = FileManager.default.temporaryDirectory.appending(path: "label-\(UUID().uuidString).jpg")

    override func tearDown() async throws { try? FileManager.default.removeItem(at: photo) }

    private func open(_ locale: String = "en-001", scan: Bool = true, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if scan { app.launchArguments += ["-labelStandIn", photo.path()] }
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        app.tabBars.buttons.element(boundBy: 2).tap()
        tap(app.buttons["private.unlock"])
    }

    private func show(_ lines: [String]) throws { try SyntheticLabel.jpeg(lines).write(to: photo) }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func save() {
        let button = app.buttons["editor.save"]
        button.tap()
        XCTAssertTrue(button.disappears())
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testScanAsksAboutTheDateAndRemembersTheBarcode() throws {
        try show(["Test water", "1.5 L", "EXP 03/04/2027"])
        open()
        tap(app.buttons["inventory.scan"])
        // The stand-in starts at once, as the camera does.
        XCTAssertTrue(any("supply.status").appears(timeout: 30))
        XCTAssertFalse(app.buttons["editor.save"].isEnabled, "A scan must not fill a value")
        capture("scan")
        tap(app.buttons["supply.name"].firstMatch)
        tap(app.buttons["supply.quantity"].firstMatch)
        tap(app.buttons["supply.date"].firstMatch)
        let day = app.alerts.buttons["3 April 2027"]
        XCTAssertTrue(day.appears())
        XCTAssertTrue(app.alerts.buttons["4 March 2027"].exists)
        capture("question")
        day.tap()
        let remember = app.switches["supply.remember"].firstMatch
        XCTAssertTrue(app.reach(remember))
        // The element is the full row, and only the control accepts the tap.
        let control = remember.switches.firstMatch
        if control.exists { control.tap() } else { remember.tap() }
        XCTAssertEqual(remember.value as? String, "1")
        capture("filled")
        save()

        // The next package has another date and no readable name.
        try show(["EXP 25.12.2028"])
        tap(app.buttons["inventory.scan"])
        XCTAssertTrue(any("supply.status").appears(timeout: 30))
        tap(app.buttons["supply.saved"].firstMatch)
        let name = app.textFields["Item"].firstMatch
        XCTAssertTrue(app.reach(name, shortDrags: true))
        XCTAssertEqual(name.value as? String, "Test water")
        let quantity = any("batch.quantity")
        XCTAssertTrue(app.reach(quantity, shortDrags: true))
        XCTAssertEqual(quantity.value as? String, "1.5")
        let dated = app.switches["Has an expiration date"].firstMatch
        XCTAssertTrue(app.reach(dated))
        XCTAssertEqual(dated.value as? String, "0", "An earlier date must not return")
        capture("known")
        tap(app.buttons["supply.date"].firstMatch)
        XCTAssertEqual(dated.value as? String, "1")
        save()

        tap(app.buttons["Items and history"])
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '25 Dec 2028'")).firstMatch.appears())
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '3 Apr 2027'")).firstMatch.exists)

        // An existing value changes only after another confirmation.
        try show(["Other name", "EXP 26.12.2029"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS '25 Dec 2028'")).firstMatch)
        tap(app.buttons["Edit and review"])
        tap(app.buttons["package.scan"])
        XCTAssertTrue(any("supply.status").appears(timeout: 30))
        tap(app.buttons["supply.name"].firstMatch)
        XCTAssertTrue(app.alerts.buttons["Replace"].appears())
        capture("replace")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.reach(name, shortDrags: true))
        XCTAssertEqual(name.value as? String, "Test water")
        app.buttons["editor.cancel"].tap()

        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["inventory.barcodes"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", SyntheticLabel.code)).firstMatch.appears())
        capture("barcodes")
    }

    func testManualEntryWithoutACamera() {
        open(scan: false)
        tap(app.buttons["inventory.scan"])
        XCTAssertTrue(any("package.missing").appears())
        XCTAssertFalse(app.buttons["package.scan"].exists)
        XCTAssertTrue(app.buttons["supply.photo"].exists)
        let quantity = any("batch.quantity")
        tap(quantity)
        quantity.typeText("2")
        save()
    }

    func testEmptyPhotoKeepsManualEntry() throws {
        try SyntheticLabel.jpeg([], code: nil).write(to: photo)
        open()
        tap(app.buttons["inventory.scan"])
        XCTAssertTrue(any("supply.status").appears(timeout: 30))
        XCTAssertTrue(any("supply.status").label.contains("No text or codes found"))
        XCTAssertTrue(app.reach(any("batch.quantity")))
    }

    func testScannerInLargeText() throws {
        try show(["Test water", "0.8 kg", "MFG 01.02.2026", "EXP 03/04/2027"])
        for locale in ["ru-RU", "de-DE", "ka-GE", "fr-FR"] {
            open(locale, large: true)
            tap(app.buttons["inventory.scan"])
            XCTAssertTrue(any("supply.status").appears(timeout: 30))
            capture("large-\(locale)-1")
            if locale == "ka-GE" { XCTAssertTrue(app.reach(any("supply.language"))) } else { XCTAssertFalse(any("supply.language").exists) }
            capture("large-\(locale)-2")
            XCTAssertTrue(app.reach(any("supply.unit")))
            capture("large-\(locale)-3")
            tap(app.buttons["supply.date"].firstMatch)
            XCTAssertTrue(app.alerts.firstMatch.appears())
            capture("large-\(locale)-4")
            app.terminate()
        }
    }
}
