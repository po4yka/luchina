import XCTest

/// Documents, the recovery code and the medical card with synthetic data.
@MainActor
final class RecoveryFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-trustedPeer"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func openFamily() {
        tap(app.tabBars.buttons.element(boundBy: 1))
        XCTAssertFalse(any("family.documents").exists || any("family.recovery").exists)
        tap(app.buttons["private.unlock"])
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !(element.appears(timeout: 4) && element.isHittable) {
            for _ in 0 ..< 12 where !(element.exists && element.isHittable) { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element)", file: file, line: line)
        element.tap()
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func addDocument(_ name: String) {
        tap(any("documents.synthetic"))
        tap(any("document.name"))
        any("document.name").typeText(name)
        tap(any("editor.save"))
        XCTAssertTrue(any("documents.item").appears())
    }

    func testDocumentIsSharedOnlyAfterAConfirmation() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        tap(any("documents.item"))
        XCTAssertTrue(any("document.share").appears())
        capture("document")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(any("documents.share"))
        XCTAssertTrue(any("share.selected").appears())
        XCTAssertFalse(any("share.selected").isEnabled)
        app.switches["share.item"].firstMatch.switches.firstMatch.tap()
        capture("share")
        tap(any("share.selected"))
        XCTAssertTrue(any("share.confirm").appears())
        capture("confirm")
    }

    func testDocumentIsDeletedAfterAConfirmation() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        tap(any("documents.item"))
        tap(any("document.delete"))
        tap(any("document.delete.confirm"))
        XCTAssertTrue(any("documents.item").disappears())
        XCTAssertFalse(any("documents.share").exists)
    }

    func testMedicalCardIsReadableOnlyWhileItIsOn() {
        launch()
        XCTAssertTrue(any("now.safe").appears())
        XCTAssertFalse(any("now.card").exists)
        openCardEditor()
        XCTAssertFalse(any("card.off").exists)
        let entry = any("card.entry.allergies")
        tap(entry)
        entry.typeText("Synthetic allergy")
        app.swipeUp()
        tap(any("card.on"))
        capture("exposure")
        tap(any("card.on.confirm"))
        XCTAssertTrue(any("card.off").appears())
        closeSettings()
        // The plan was never unlocked.
        tap(any("now.card"))
        XCTAssertTrue(any("card.allergies").appears())
        XCTAssertFalse(any("card.blood").exists)
        capture("card")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        openCardEditor()
        tap(any("card.off"))
        tap(any("card.off.confirm"))
        XCTAssertTrue(any("card.off").disappears())
        closeSettings()
        XCTAssertTrue(any("now.safe").appears())
        XCTAssertFalse(any("now.card").exists)
    }

    private func openCardEditor() {
        for _ in 0 ..< 4 where !app.navigationBars.buttons.firstMatch.isHittable { app.swipeDown() }
        tap(app.navigationBars.buttons.firstMatch)
        tap(any("settings.card"))
        XCTAssertTrue(any("card.state").appears())
    }

    private func closeSettings() {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(any("setup.continue"))
    }

    private func checkScreens(_ locale: String, large: Bool = false) {
        launch(locale, large: large)
        openFamily()
        tap(any("family.recovery"))
        tap(any("recovery.create"))
        XCTAssertTrue(any("recovery.code").appears())
        capture("code-\(locale)")
        tap(any("sheet.close"))
        XCTAssertTrue(any("recovery.show").appears())
        capture("recovery-\(locale)")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(any("family.documents"))
        addDocument("Synthetic")
        capture("documents-\(locale)")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.tabBars.buttons.element(boundBy: 0))
        openCardEditor()
        capture("card-\(locale)")
    }

    func testScreensInRussianWithLargeText() { checkScreens("ru-RU", large: true) }
    func testScreensInGermanWithLargeText() { checkScreens("de-DE", large: true) }
    func testScreensInFrench() { checkScreens("fr-FR") }
    func testScreensInSpanish() { checkScreens("es-ES") }
    func testScreensInItalian() { checkScreens("it-IT") }
    func testScreensInPolish() { checkScreens("pl-PL") }
    func testScreensInUkrainian() { checkScreens("uk-UA") }
    func testScreensInGeorgian() { checkScreens("ka-GE") }
}
