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

    /// The app keeps the selected language, so an earlier run can change the first language.
    private func select(_ language: String) {
        tap(text("phrases.language"))
        tap(app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", language)).firstMatch)
        XCTAssertTrue(app.navigationBars["Phrasebook"].waitForExistence(timeout: 8))
    }

    func testLockedPhrasebookHidesUrgentPhrases() {
        openPhrasebook("en-GE")
        select("Georgian")
        // The list must also close if the language is already selected, for example the suggested one.
        select("Georgian")
        XCTAssertTrue(text("phrases.hidden").waitForExistence(timeout: 8))
        XCTAssertTrue(text("phrases.unchecked").exists)
        XCTAssertFalse(app.buttons["phrase.ambulance"].exists || app.buttons["phrase.pharmacy"].exists)
        capture("list")
        tap(app.buttons["phrase.water"])
        XCTAssertEqual(text("phrase.text").label, "სად შემიძლია წყალი ვიშოვო?")
        XCTAssertTrue(text("phrases.unchecked").exists)
        // The result depends on the voices of this simulator. One of the two states must show.
        let voiceState = app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", ["phrase.play", "phrase.noVoice"])).firstMatch
        XCTAssertTrue(voiceState.waitForExistence(timeout: 8))
        capture("card")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        select("Armenian")
        tap(app.buttons["phrase.station"])
        XCTAssertTrue(text("phrase.text").label.contains("կայարանը"))
        capture("armenian")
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
