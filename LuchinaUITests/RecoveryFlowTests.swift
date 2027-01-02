import XCTest

@MainActor
final class RecoveryFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", large: Bool = false, _ arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-trustedPeer"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func openFamily() {
        app.openTab(1)
        XCTAssertFalse(any("family.documents").exists || any("family.recovery").exists)
        tap(app.buttons["private.unlock"])
    }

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

    private func addDocument(_ name: String) {
        tap(any("documents.synthetic"))
        tap(any("document.name"))
        any("document.name").typeText(name)
        tap(any("editor.save"))
        XCTAssertTrue(any("documents.item").appears(timeout: 2) || scrollUp(to: any("documents.item")))
    }

    private func scrollUp(to element: XCUIElement) -> Bool {
        for _ in 0 ..< 6 where !element.exists { app.swipeDown() }
        return element.exists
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
        app.switches["share.item"].firstMatch.switches.firstMatch.flip()
        capture("share")
        tap(any("share.selected"))
        XCTAssertTrue(any("share.confirm").appears())
        capture("confirm")
    }

    private func lock(_ closed: XCUIElement...) {
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 1).appears())
        for element in closed { XCTAssertFalse(element.exists, "\(element)") }
        capture("after-lock")
    }

    private var documentName: XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Synthetic")).firstMatch }

    private func openShareConfirmation() {
        tap(any("family.documents"))
        tap(any("documents.item"))
        tap(any("document.share"))
        tap(any("share.selected"))
        XCTAssertTrue(any("share.confirm").appears())
    }

    func testLockClosesADocument() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        tap(any("documents.item"))
        XCTAssertTrue(any("paper.page").appears())
        lock(any("paper.page"), any("document.share"), documentName)
        openFamily()
        tap(any("family.documents"))
        XCTAssertTrue(documentName.appears())
    }

    private func readDocument() {
        tap(any("documents.item"))
        tap(any("document.read"))
        XCTAssertTrue(any("document.preview").appears(timeout: 90))
    }

    private func lockWithRhythm() {
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(any("public.close").appears())
        tap(app.buttons["guide.cpr-adult"])
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.appears())
        for _ in 0 ..< 4 { next.tap() }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].appears())
        app.buttons["guide.rhythm"].tap()
        for _ in 0 ..< 3 where !any("public.close").isHittable { app.navigationBars.buttons.firstMatch.tap() }
        XCTAssertTrue(any("public.close").becomesHittable(timeout: 8))
        any("public.close").tap()
        XCTAssertTrue(any("public.urgent").becomesHittable(timeout: 8))
    }

    private func checkReaderIsClosed() {
        capture("reader-after-lock")
        XCTAssertFalse(any("document.preview").exists)
        XCTAssertFalse(any("document.page").exists)
        XCTAssertFalse(any("document.ocr").exists)
    }

    func testBackgroundClosesTheDocumentReaderAndItsPhoto() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        readDocument()
        any("document.preview").tap()
        XCTAssertTrue(any("notice.closePhoto").appears())
        lock(any("notice.closePhoto"), any("document.preview"), any("document.page"), documentName)
    }

    func testRhythmClosesTheDocumentReaderInTheFamilyTab() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        readDocument()
        lockWithRhythm()
        checkReaderIsClosed()
    }

    private func openReaderInTheNowTab(_ arguments: [String] = []) {
        launch("en-001", arguments)
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        app.openTab(0)
        tap(any("now.mode"))
        app.buttons["Evacuation"].tap()
        tap(any("now.leaving"))
        tap(any("leaving.pace.prepared"))
        tap(any("leaving.documents"))
        readDocument()
    }

    func testRhythmClosesTheDocumentReaderInTheNowTab() {
        openReaderInTheNowTab()
        lockWithRhythm()
        XCTAssertTrue(any("private.unlock").appears())
        checkReaderIsClosed()
        tap(any("private.unlock"))
        XCTAssertTrue(any("document.read").appears())
    }

    func testRhythmClosesTheTranslationOfADocument() {
        openReaderInTheNowTab()
        tap(app.buttons["Translation"].firstMatch)
        XCTAssertTrue(app.navigationBars["Translation"].appears())
        capture("translation")
        lockWithRhythm()
        XCTAssertTrue(any("private.unlock").appears())
        XCTAssertFalse(app.navigationBars["Translation"].exists)
        checkReaderIsClosed()
    }

    func testRhythmClosesTheComparisonOfADocument() {
        openReaderInTheNowTab(["-translationStandIn"])
        tap(app.buttons["Translation"].firstMatch)
        tap(any("translation.target"))
        tap(app.buttons["German"].firstMatch)
        tap(any("translation.start"))
        tap(any("translation.compare"))
        XCTAssertTrue(any("comparison.warning").appears())
        capture("comparison")
        lockWithRhythm()
        XCTAssertTrue(any("private.unlock").appears())
        XCTAssertFalse(any("comparison.warning").exists)
        XCTAssertFalse(app.navigationBars["Translation"].exists)
        checkReaderIsClosed()
    }

    func testLockClosesTheShareSheet() {
        launch()
        openFamily()
        tap(any("family.documents"))
        addDocument("Synthetic policy")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        openShareConfirmation()
        lock(any("share.confirm"), any("share.selected"), documentName)
        openFamily()
        openShareConfirmation()
        any("share.confirm").tap()
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.appears(timeout: 15), app.debugDescription)
        capture("share-sheet")
        lock(sheet, any("share.selected"), documentName)
        openFamily()
        tap(any("family.documents"))
        XCTAssertTrue(documentName.appears())
    }

    func testLockRemovesUnsavedCardText() {
        launch()
        openCardEditor()
        let entry = any("card.entry.allergies")
        tap(entry)
        entry.typeText("Synthetic allergy")
        XCTAssertEqual(entry.value as? String, "Synthetic allergy")
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(entry.appears())
        XCTAssertNotEqual(entry.value as? String, "Synthetic allergy")
        XCTAssertFalse(any("card.off").exists)
        closeSettings()
        XCTAssertFalse(any("now.card").exists)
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
        app.navigationBars["Medical card"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Settings"].appears())
        app.navigationBars["Settings"].buttons.element(boundBy: 0).tap()
    }

    private func checkRecovery(_ locale: String) {
        tap(any("family.recovery"))
        tap(any("recovery.create"))
        XCTAssertTrue(any("recovery.code").appears())
        capture("code-\(locale)")
        tap(any("sheet.close"))
        XCTAssertTrue(any("recovery.show").appears())
        capture("recovery-\(locale)")
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    private func checkDocuments(_ locale: String) {
        tap(any("family.documents"))
        addDocument("Synthetic")
        capture("documents-\(locale)")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.openTab(0)
        openCardEditor()
        capture("card-\(locale)")
    }

    func testRecoveryInRussianWithLargeText() {
        launch("ru-RU", large: true)
        openFamily()
        checkRecovery("ru-RU")
    }

    func testDocumentsInRussianWithLargeText() {
        launch("ru-RU", large: true)
        openFamily()
        checkDocuments("ru-RU")
    }

    func testScreensInGeorgian() {
        launch("ka-GE")
        openFamily()
        checkRecovery("ka-GE")
        checkDocuments("ka-GE")
    }
}
