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
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["setup.continue"].waitForExistence(timeout: 8))
    }

    /// Opens the hidden cards in setup and with a locked plan. It never uses the call link.
    func testUrgentGuides() {
        continueAfterFailure = false
        for (locale, language, running) in [("setup", "en", "Stop the rhythm"), ("en-GE", "en", "Stop the rhythm"), ("ru-GE", "ru", "Выключить ритм"), ("ka-GE", "ka", "რიტმის გამორთვა")] {
            let app = XCUIApplication()
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(\(language))", "-showHiddenGuides",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.waitForExistence(timeout: 12))
            urgent.tap()
            XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
            attach(app, "Urgent-\(locale)")
            let card = app.buttons["guide.cpr-adult"]
            open(card, in: app)
            let next = app.buttons["guide.next"]
            XCTAssertTrue(next.waitForExistence(timeout: 8))
            if locale != "setup" {
                let call = app.links.firstMatch
                XCTAssertTrue(call.exists && call.label.contains("112"))
            }
            attach(app, "CPR-\(locale)")
            for _ in 0 ..< 4 { next.tap() }
            let rhythm = app.buttons["guide.rhythm"]
            XCTAssertTrue(rhythm.waitForExistence(timeout: 4))
            // The button must be on the first screen, also with large text.
            XCTAssertTrue(rhythm.isHittable && rhythm.frame.maxY < next.frame.minY, "\(locale) \(rhythm.frame)")
            rhythm.tap()
            XCTAssertTrue(rhythm.wait(for: \.label, toEqual: running, timeout: 4))
            attach(app, "Rhythm-\(locale)")
            let disclaimer = app.staticTexts["guide.disclaimer"]
            for _ in 0 ..< 6 where !(disclaimer.exists && disclaimer.isHittable) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(disclaimer.isHittable)
            attach(app, "Source-\(locale)")
            app.terminate()
        }
    }

    /// A call sends the app to the background. The same step must open again, and the private plan must be locked.
    func testGuideReturnsAfterACall() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)", "-showHiddenGuides"]
        app.launch()
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.waitForExistence(timeout: 12))
        urgent.tap()
        open(app.buttons["guide.burns"], in: app)
        let timer = app.buttons["guide.timer"]
        open(timer, in: app)
        XCTAssertTrue(app.buttons["Stop the timer"].waitForExistence(timeout: 4))
        app.buttons["guide.next"].tap()
        for _ in 0 ..< 2 {
            XCTAssertTrue(app.navigationBars["Step 2 of 6"].waitForExistence(timeout: 4))
            XCUIDevice.shared.press(.home)
            XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8))
            app.activate()
            XCTAssertTrue(app.navigationBars["Step 2 of 6"].waitForExistence(timeout: 8))
        }
        app.buttons["Previous step"].tap()
        XCTAssertTrue(app.buttons["Stop the timer"].waitForExistence(timeout: 4))
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["now.mode"].waitForExistence(timeout: 8))
        // A closed guide does not come back.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8))
        app.activate()
        XCTAssertTrue(app.buttons["now.mode"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["guide.next"].exists)
    }

    /// The search field, the tab bar and the step buttons cover the bottom of a list.
    private func open(_ button: XCUIElement, in app: XCUIApplication) {
        _ = button.waitForExistence(timeout: 4)
        for _ in 0 ..< 8 where !(button.exists && button.frame.midY < app.frame.height * 0.75) { app.swipeUp(velocity: .slow) }
        button.tap()
    }

    func testRhythmLocksAnOpenPlan() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-001", "-AppleLanguages", "(en)", "-showHiddenGuides", "-isolatedInventoryTests"]
        app.launch()
        let supplies = app.tabBars.buttons["Supplies"]
        let add = app.buttons["inventory.add"]
        for start in ["guides", "batch", "status"] {
            XCTAssertTrue(supplies.waitForExistence(timeout: 12))
            if start == "status" {
                app.tabBars.buttons["Now"].tap()
            } else {
                supplies.tap()
                app.buttons["private.unlock"].tap()
                XCTAssertTrue(app.buttons["private.unlock"].waitForNonExistence(timeout: 8))
            }
            if start != "guides" {
                // The status button also unlocks the plan.
                open(start == "batch" ? add : app.buttons["now.safe"], in: app)
                XCTAssertTrue(app.buttons["editor.cancel"].waitForExistence(timeout: 8))
                app.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.first(where: \.isHittable)?.tap()
            } else {
                app.tabBars.buttons["Guides"].tap()
            }
            let card = app.buttons["guide.cpr-adult"].firstMatch
            open(card, in: app)
            for _ in 0 ..< 4 { app.buttons["guide.next"].tap() }
            let rhythm = app.buttons["guide.rhythm"]
            open(rhythm, in: app)
            // The card must stay open while the rhythm runs.
            XCTAssertTrue(app.buttons["Stop the rhythm"].waitForExistence(timeout: 4))
            if start != "guides" {
                app.navigationBars.buttons.firstMatch.tap()
                XCTAssertTrue(app.buttons["editor.cancel"].waitForNonExistence(timeout: 8))
            }
            supplies.tap()
            XCTAssertTrue(app.buttons["private.unlock"].waitForExistence(timeout: 8))
            XCTAssertFalse(add.exists)
        }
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
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
    }

    private func openTools(_ locale: String = "en-001", arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)"] + arguments
        app.launch()
        let tools = app.buttons["now.tools"]
        XCTAssertTrue(app.buttons["now.mode"].waitForExistence(timeout: 12))
        for _ in 0 ..< 5 where !(tools.exists && tools.isHittable) { app.swipeUp() }
        tools.tap()
        return app
    }

    func testToolsHideMissingHardware() {
        let app = openTools()
        XCTAssertTrue(app.navigationBars["Tools"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["tool.light"].exists)
    }

    func testLockedLightControls() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: [
                "-simulateLight", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL",
            ])
            XCTAssertEqual(app.tabBars.buttons.count, 5)
            let tool = app.buttons["tool.light"]
            XCTAssertTrue(tool.waitForExistence(timeout: 8))
            attach(app, "Tools-\(locale)")
            tool.tap()
            let steady = app.switches["light.steady"].firstMatch
            let sos = app.switches["light.sos"].firstMatch
            XCTAssertTrue(steady.waitForExistence(timeout: 8))
            flip(steady, in: app)
            XCTAssertEqual(steady.value as? String, "1")
            attach(app, "Light-\(locale)")
            flip(sos, in: app)
            XCTAssertEqual(sos.value as? String, "1")
            attach(app, "SOS-\(locale)")
            // The urgent sheet covers the tool and does not stop the signal.
            app.buttons["public.urgent"].firstMatch.tap()
            XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
            app.buttons["public.close"].tap()
            XCTAssertTrue(app.buttons["public.close"].waitForNonExistence(timeout: 8))
            XCTAssertEqual(sos.value as? String, "1")
            flip(sos, in: app)
            XCTAssertEqual(sos.value as? String, "0")
            app.swipeDown()
            XCTAssertEqual(steady.value as? String, "0")
            app.terminate()
        }
    }

    private func flip(_ toggle: XCUIElement, in app: XCUIApplication) {
        for _ in 0 ..< 5 where !(toggle.exists && toggle.isHittable) { app.swipeUp(velocity: .slow) }
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

@MainActor
final class InventoryFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openInventory(_ locale: String = "en-001", large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.tabBars.buttons.element(boundBy: 2))
        tap(app.buttons["private.unlock"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        // waitForExistence takes a second even if the element is on the screen.
        if !(element.exists && element.isHittable),
           !(element.waitForExistence(timeout: 6) && element.wait(for: \.isHittable, toEqual: true, timeout: 1))
        {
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

    private func enterMedicineField(_ value: String, in id: String) {
        let field = app.textFields[id].firstMatch
        // Scroll inside the form above the keyboard. A full swipe can skip a lazy row.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.54))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.27))
        for _ in 0 ..< 8 {
            // The keyboard can still move and cover a field that is visible now.
            if field.exists, field.isHittable, !field.wait(for: \.isHittable, toEqual: false, timeout: 1) { break }
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 4), id)
        field.tap()
        field.typeText(value)
    }

    func testMedicineCabinetSurvivesLockAndSupportsRemoval() {
        openInventory()
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        enter("Sample", in: "medicine.name")
        enter("00123", in: "medicine.code")
        save()
        let record = app.buttons["cabinet.record"].firstMatch
        tap(record)
        XCTAssertTrue(app.staticTexts["00123"].waitForExistence(timeout: 8))
        tap(app.buttons["cabinet.edit"])
        enterMedicineField("0", in: "medicine.quantity")
        save()
        XCTAssertTrue(app.staticTexts["Replenish stock"].waitForExistence(timeout: 8))
        back()
        back()
        tap(app.buttons["Lock"])
        XCTAssertFalse(app.staticTexts["Sample"].exists)
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["cabinet.open"])
        XCTAssertTrue(record.waitForExistence(timeout: 8))
        XCTAssertTrue(record.label.contains("Sample"))
        XCTAssertTrue(record.label.contains("Replenish stock"))
        tap(record)
        tap(app.buttons["cabinet.remove"])
        let confirm = app.sheets.buttons["cabinet.confirmRemove"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        confirm.tap()
        XCTAssertTrue(record.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.buttons["cabinet.add"].waitForExistence(timeout: 8))
    }

    func testLightLocksTheOpenPlan() {
        openInventory(arguments: ["-simulateLight"])
        tap(app.buttons["cabinet.open"])
        XCTAssertTrue(app.buttons["cabinet.add"].waitForExistence(timeout: 8))
        tap(app.tabBars.buttons["Now"])
        tap(app.buttons["now.tools"])
        tap(app.buttons["tool.light"])
        let light = app.switches["light.steady"].firstMatch
        XCTAssertTrue(light.waitForExistence(timeout: 8))
        light.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(light.wait(for: \.isHittable, toEqual: true, timeout: 4))
        XCTAssertEqual(light.value as? String, "1")
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertTrue(app.buttons["private.unlock"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["cabinet.add"].exists)
    }

    func testUnconfirmedGenericNameAndCancelledEdit() {
        openInventory("en-DE")
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        enter("Sample", in: "medicine.name")
        enterMedicineField("Label", in: "medicine.generic")
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        let toggle = app.switches["medicine.confirmGeneric"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 8))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        save()
        tap(app.buttons["cabinet.record"].firstMatch)
        tap(app.buttons["cabinet.edit"])
        enterMedicineField("X", in: "medicine.generic")
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        tap(app.buttons["editor.cancel"])
        XCTAssertTrue(app.buttons["editor.save"].waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Label"].waitForExistence(timeout: 8))
    }

    func testOutageShowsOnlySavedStorageNotes() {
        openInventory()
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        enter("Example", in: "medicine.name")
        enterMedicineField("Test shelf", in: "medicine.storage")
        save()
        tap(app.tabBars.buttons["Now"])
        tap(app.buttons["now.mode"])
        tap(app.buttons["Power outage"])
        tap(app.buttons["cabinet.outage"])
        let row = app.buttons["cabinet.record"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        XCTAssertTrue(row.label.contains("Test shelf"))
    }

    func testMedicineEntryAcrossLanguages() {
        for locale in ["en-001", "ru-GE", "fr-FR", "es-ES", "it-IT", "de-AT", "pl-PL", "uk-UA", "ka-GE"] {
            openInventory(locale, large: true)
            tap(app.buttons["cabinet.open"])
            tap(app.buttons["cabinet.add"])
            let name = app.descendants(matching: .any)["medicine.name"].firstMatch
            XCTAssertTrue(name.waitForExistence(timeout: 8))
            XCTAssertFalse(app.buttons["editor.save"].isEnabled)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Medicine-\(locale)"
            shot.lifetime = .keepAlways
            add(shot)
            enter("Sample", in: "medicine.name")
            save()
            XCTAssertTrue(app.buttons["cabinet.record"].firstMatch.waitForExistence(timeout: 8))
            app.terminate()
        }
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
