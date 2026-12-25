import XCTest

@MainActor
final class AccessTests: XCTestCase {
    func testUrgentBeforeSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "setup", "-AppleLanguages", "(en)"]
        app.launch()
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.waitForExistence(timeout: 12))
        urgent.tap()
        XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["setup.continue"].waitForExistence(timeout: 8))
    }

    func testLockedSuppliesAndUrgentAccess() {
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-001", "-AppleLanguages", "(en)"]
        app.launch()
        let supplies = app.tabBars.buttons["Supplies"]
        XCTAssertTrue(supplies.waitForExistence(timeout: 12))
        supplies.tap()
        XCTAssertTrue(app.buttons["private.unlock"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
    }
}

@MainActor
final class InventoryFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openInventory(_ locale: String = "en-001", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.tabBars.buttons.element(boundBy: 2))
        tap(app.buttons["private.unlock"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: 6) || !element.isHittable {
            for _ in 0 ..< 3 {
                app.swipeUp()
                if element.exists && element.isHittable { break }
            }
        }
        XCTAssertTrue(element.exists, file: file, line: line)
        XCTAssertTrue(element.isHittable, file: file, line: line)
        element.tap()
    }

    private func enter(_ value: String, in id: String) {
        let field = app.descendants(matching: .any)[id].firstMatch
        tap(field)
        field.typeText(value)
    }

    private func save() {
        let button = app.buttons["editor.save"]
        tap(button)
        XCTAssertTrue(button.waitForNonExistence(timeout: 8))
    }

    private func back() {
        tap(app.navigationBars.buttons.element(boundBy: 0))
    }

    func testInventoryPurchaseAndReopen() {
        openInventory()
        let water = app.buttons["inventory.category.water"]
        tap(water)
        enter("2", in: "rate.person.0")
        save()
        XCTAssertTrue(water.label.contains("Add batch"))
        tap(water)
        enter("0", in: "batch.quantity")
        save()
        tap(app.buttons["Shopping list"])
        let suggestion = app.buttons["purchase.suggestion"]
        tap(suggestion)
        enter("5", in: "purchase.cost")
        save()
        back()
        tap(app.buttons["Set target"])
        tap(app.buttons["target.7"])
        save()
        tap(app.buttons["Shopping list"])
        XCTAssertTrue(suggestion.waitForExistence(timeout: 8))
        XCTAssertTrue(suggestion.label.contains("8 L"))
        XCTAssertTrue(app.buttons["purchase.saved"].label.contains("6 L"))
        tap(app.buttons["Share list"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '6 L' AND label CONTAINS '8 L'")).firstMatch.waitForExistence(timeout: 8))
        back()
        tap(app.buttons["Mark as bought"].firstMatch)
        tap(app.buttons["Add to inventory"])
        save()
        XCTAssertTrue(suggestion.waitForExistence(timeout: 8))
        XCTAssertTrue(suggestion.label.contains("8 L"))
        back()
        tap(app.buttons["Lock"])
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertFalse(water.exists)
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(water.waitForExistence(timeout: 8))
        XCTAssertTrue(water.label.contains("8 L"))
        tap(app.buttons["Items and history"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS '6 L'")).firstMatch)
        tap(app.buttons["Use or discard"])
        enter("1", in: "withdraw.quantity")
        save()
        XCTAssertTrue(app.descendants(matching: .any)["movement.use"].firstMatch.waitForExistence(timeout: 8))
        back()
        back()
        XCTAssertTrue(water.label.contains("9 L"))
    }

    func testFoodBatchOpensWithCorrectUnit() {
        openInventory()
        let food = app.buttons["inventory.category.food"]
        tap(food)
        enter("3", in: "rate.person.0")
        save()
        tap(food)
        XCTAssertTrue(app.navigationBars["Add batch"].waitForExistence(timeout: 8))
        let field = app.descendants(matching: .any)["batch.quantity"].firstMatch
        XCTAssertTrue(field.label.contains("servings"))
        enter("4", in: "batch.quantity")
        save()
        XCTAssertTrue(food.label.contains("5 servings"))
    }

    func testBackupAndRestoreControls() {
        openInventory()
        tap(app.buttons["Backup and restore"])
        let verify = app.buttons["Choose and verify file"]
        XCTAssertTrue(verify.waitForExistence(timeout: 8))
        XCTAssertFalse(verify.isEnabled)
        tap(app.buttons["Create backup"])
        let export = app.buttons["Save encrypted file"]
        XCTAssertTrue(export.waitForExistence(timeout: 8))
        XCTAssertFalse(export.isEnabled)
        tap(app.buttons["Cancel"])
        XCTAssertTrue(app.buttons["Create backup"].waitForExistence(timeout: 8))
        XCTAssertFalse(export.exists)
        XCTAssertFalse(app.buttons["Replace plan"].exists)
    }

    func testLargeTextBatchEntryAcrossLanguages() {
        for locale in ["ru-GE", "en-DE", "fr-FR", "es-ES", "it-IT", "de-AT", "pl-PL", "uk-UA", "ka-GE"] {
            openInventory(locale, large: true)
            let water = app.buttons["inventory.category.water"]
            XCTAssertTrue(app.buttons["private.unlock"].waitForNonExistence(timeout: 8))
            if !water.exists || water.frame.midY > app.frame.height * 0.75 {
                app.swipeUp(velocity: .slow)
            }
            tap(water)
            enter("1", in: "rate.person.0")
            save()
            tap(water)
            let field = app.descendants(matching: .any)["batch.quantity"].firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 8))
            XCTAssertFalse(app.buttons["editor.save"].isEnabled)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Batch-\(locale)"
            shot.lifetime = .keepAlways
            add(shot)
            enter("1", in: "batch.quantity")
            save()
            XCTAssertTrue(water.waitForExistence(timeout: 8))
            app.terminate()
        }
    }
}
