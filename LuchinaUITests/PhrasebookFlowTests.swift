import XCTest

@MainActor
final class PhrasebookFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openPhrasebook(_ locale: String, large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.buttons["now.tools"])
        tap(app.buttons["tool.phrasebook"])
    }

    private func text(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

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

    private func select(_ language: String) {
        tap(text("phrases.language"))
        tap(app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", language)).firstMatch)
        XCTAssertTrue(app.navigationBars["Phrasebook"].waitForExistence(timeout: 8))
    }

    func testLockedPhrasebookShowsUrgentPhrases() {
        openPhrasebook("en-GE")
        select("Georgian")
        select("Georgian")
        XCTAssertTrue(text("phrases.unchecked").waitForExistence(timeout: 8))
        capture("list")
        tap(app.buttons["phrase.ambulance"])
        XCTAssertEqual(text("phrase.text").label, "გთხოვთ, გამოიძახეთ სასწრაფო დახმარება.")
        XCTAssertTrue(text("phrases.unchecked").exists)
        let voiceState = app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", ["phrase.play", "phrase.noVoice"])).firstMatch
        XCTAssertTrue(voiceState.waitForExistence(timeout: 8))
        capture("card")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        select("Armenian")
        tap(app.buttons["phrase.station"])
        XCTAssertTrue(text("phrase.text").label.contains("կայարանը"))
        capture("armenian")
    }

    func testGeorgiaFromAnotherRegion() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "en-AM", "-AppleLanguages", "(en)", "-isolatedInventoryTests",
                               "-phrasebookLanguage", "de", "-trip.local.GE", "ka"]
        app.launch()
        tap(app.buttons["now.tools"])
        tap(app.buttons["tool.travel"])
        tap(app.buttons["travel.GE"])
        tap(app.buttons["travel.phrasebook"])
        XCTAssertTrue(text("phrases.language").waitForExistence(timeout: 8))
        tap(app.buttons["phrases.topics"])
        let search = app.searchFields.firstMatch
        tap(search)
        search.typeText("pharmacy")
        tap(app.buttons["phrases.entry.pharmacy.directions"])
        XCTAssertTrue(text("phrase.text").label.contains("აფთიაქი"))
        capture("SearchCard")
    }

    func testGeorgiaTopicsAndRecording() {
        openPhrasebook("en-GE", arguments: ["-phrasebookLanguage", "ka"])
        tap(app.buttons["phrases.topics"])
        capture("Topics")
        tap(app.buttons["phrases.topic.health"])
        capture("Health")
        tap(app.buttons["phrases.entry.hospital.directions"])
        XCTAssertTrue(text("phrase.text").label.contains("საავადმყოფო"))
        XCTAssertTrue(text("phrases.unchecked").exists)
        capture("Playback")
        tap(app.buttons["phrase.play"])
        XCTAssertTrue(app.buttons["phrase.play"].label.contains("Stop"))
        tap(app.buttons["phrase.play"])
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["phrases.placeMap"])
        XCTAssertTrue(text("map.empty").waitForExistence(timeout: 8))
    }

    func testPointAndDraw() {
        openPhrasebook("ru-GE", arguments: ["-phrasebookLanguage", "ka"])
        tap(app.buttons["phrases.board"])
        capture("Board")
        tap(app.buttons["phrases.draw"])
        let canvas = text("phrases.canvas")
        XCTAssertTrue(canvas.waitForExistence(timeout: 5))
        canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.2)).press(forDuration: 0.2, thenDragTo:
            canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.7)))
        XCTAssertTrue(app.buttons["phrases.undo"].isEnabled)
        capture("Drawing")
        tap(app.buttons["phrases.undo"])
        XCTAssertFalse(app.buttons["phrases.clear"].isEnabled)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["phrases.body"])
        capture("Body")
        tap(app.buttons["phrases.pain"])
        XCTAssertTrue(text("phrase.text").label.contains("აქ მტკივა"))
    }

    func testPriceTimeAndAnswer() {
        openPhrasebook("en-GE", arguments: ["-phrasebookLanguage", "ka"])
        tap(app.buttons["phrases.board"])
        tap(app.buttons["phrases.price"])
        let amount = app.textFields["phrases.amount"]
        tap(amount)
        amount.typeText("12")
        XCTAssertTrue(app.buttons["phrases.value"].label.contains("12 GEL"))
        capture("Price")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["phrases.time"])
        tap(app.buttons["phrases.value"])
        XCTAssertTrue(text("phrase.text").label.contains("შევხვდეთ"))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["phrases.icon.no"])
        XCTAssertEqual(text("phrase.text").label, "არა")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["phrases.icon.yes"])
        XCTAssertEqual(text("phrase.text").label, "დიახ")
        capture("Answer")
    }

    func testPhraseAtLargeText() {
        for (locale, language) in [("ru-UZ", "uz"), ("ka-DE", "de")] {
            openPhrasebook(locale, large: true, arguments: ["-phrasebookLanguage", language])
            capture("large-list-\(locale)")
            tap(app.buttons["phrase.station"])
            XCTAssertTrue(text("phrase.text").waitForExistence(timeout: 8))
            capture("large-card-\(locale)")
            app.terminate()
        }
    }
}
