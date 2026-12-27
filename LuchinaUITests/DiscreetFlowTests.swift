import notify
import XCTest

/// Another person can pick up the phone. The argument `-discreetGuide` marks one bundled guide in a Debug simulator build.
@MainActor
final class DiscreetFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private var start: XCUIElement { app.buttons["now.mode"] }
    private var quickClose: XCUIElement { app.buttons["guide.quickClose"] }

    private func launch(_ locale: String = "en-GE", language: String = "en", large: Bool = false, setup: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", setup ? "" : locale, "-AppleLanguages", "(\(language))", "-isolatedInventoryTests", "-showHiddenGuides", "-discreetGuide", "burns"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func openUrgent() {
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.appears(timeout: 12))
        urgent.tap()
        XCTAssertTrue(app.buttons["public.close"].appears())
    }

    private func search(_ word: String) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.appears() && field.becomesHittable(timeout: 6))
        field.tap()
        field.typeText(word + "\n")
    }

    private func checkStart(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(start.appears() && start.becomesHittable(timeout: 6), file: file, line: line)
        XCTAssertFalse(app.buttons["public.close"].exists || app.buttons["guide.next"].exists || quickClose.exists, file: file, line: line)
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    func testADiscreetGuideDoesNotReturnFromTheBackground() {
        launch()
        openUrgent()
        tap(app.buttons["guide.burns"].firstMatch)
        app.buttons["guide.next"].tap()
        XCTAssertTrue(app.navigationBars["Step 2 of 6"].appears())
        app.sendToBackground()
        app.activate()
        checkStart()
        // The request for Urgent does not bring it back either.
        openUrgent()
        tap(app.buttons["guide.burns"].firstMatch)
        XCTAssertTrue(app.navigationBars["Step 1 of 6"].appears())
        app.sendToBackground()
        notify_post("luchina.function.urgent")
        app.activate()
        XCTAssertTrue(app.navigationBars["Urgent"].appears(timeout: 12))
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        checkStart()
    }

    func testQuickCloseIsOnEachStepAndRemovesTheSearch() {
        launch()
        app.tabBars.buttons["Guides"].tap()
        search("burn")
        tap(app.buttons["guide.burns"].firstMatch)
        for step in 1 ... 6 {
            XCTAssertTrue(app.navigationBars["Step \(step) of 6"].appears())
            XCTAssertTrue(quickClose.becomesHittable(timeout: 4), "\(step)")
            XCTAssertTrue(app.staticTexts["guide.callNote"].isHittable, "\(step)")
            XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable, "\(step)")
            if step < 6 { app.buttons["guide.next"].tap() }
        }
        quickClose.tap()
        checkStart()
        app.tabBars.buttons["Guides"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.appears())
        XCTAssertFalse((field.value as? String ?? "").contains("burn"))
        XCTAssertFalse(app.buttons["guide.next"].exists)
    }

    func testQuickCloseLocksThePlan() {
        launch()
        app.tabBars.buttons["Family"].tap()
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        openUrgent()
        tap(app.buttons["guide.burns"].firstMatch)
        XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
        quickClose.tap()
        checkStart()
        app.tabBars.buttons["Family"].tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())
    }

    /// The lock keeps Settings and the tour open, also with Urgent above them.
    func testTheBackgroundClosesAGuideAboveSettings() {
        launch()
        app.navigationBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].appears())
        tap(app.descendants(matching: .any)["settings.tour"].firstMatch)
        XCTAssertTrue(app.buttons["tour.skip"].appears())
        openUrgent()
        tap(app.buttons["guide.burns"].firstMatch)
        XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
        app.sendToBackground()
        app.activate()
        checkStart()
        XCTAssertFalse(app.navigationBars["Settings"].exists || app.buttons["tour.skip"].exists)
    }

    /// A tool from a widget is above the tabs, and Urgent is above the tool.
    func testQuickCloseClosesATool() {
        launch(arguments: ["-simulateLight"])
        XCTAssertTrue(start.appears(timeout: 12))
        notify_post("luchina.function.light")
        XCTAssertTrue(app.buttons["function.close"].appears(timeout: 12))
        openUrgent()
        tap(app.buttons["guide.burns"].firstMatch)
        XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
        quickClose.tap()
        checkStart()
        XCTAssertFalse(app.buttons["function.close"].exists)
    }

    /// An ordinary guide waits below Urgent and opens again after Urgent closes. The quick close must not show it.
    func testQuickCloseDoesNotOpenAnotherGuide() {
        launch()
        openUrgent()
        tap(app.buttons["guide.cpr-adult"].firstMatch)
        app.buttons["guide.next"].tap()
        XCTAssertFalse(quickClose.exists || app.staticTexts["guide.callNote"].exists)
        app.sendToBackground()
        notify_post("luchina.function.urgent")
        app.activate()
        XCTAssertTrue(app.navigationBars["Urgent"].appears(timeout: 12))
        tap(app.buttons["guide.burns"].firstMatch)
        XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
        quickClose.tap()
        checkStart()
        XCTAssertFalse(app.buttons["guide.next"].appears(timeout: 3))
    }

    /// The setup has no session and no lock.
    func testSetupClosesADiscreetGuide() {
        launch(setup: true)
        for background in [false, true] {
            openUrgent()
            tap(app.buttons["guide.burns"].firstMatch)
            XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
            if background {
                app.sendToBackground()
                app.activate()
            } else {
                quickClose.tap()
            }
            XCTAssertTrue(app.buttons["public.close"].disappears())
            XCTAssertFalse(quickClose.exists)
            XCTAssertTrue(app.buttons["public.urgent"].firstMatch.becomesHittable(timeout: 6))
        }
    }

    func testReadingAsksAndLargeTextKeepsTheControls() {
        for (locale, language) in [("en-GE", "en"), ("ru-GE", "ru"), ("ru-DE", "ru")] {
            launch(locale, language: language, large: true)
            openUrgent()
            tap(app.buttons["guide.burns"].firstMatch)
            XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
            XCTAssertTrue(app.staticTexts["guide.callNote"].isHittable && app.buttons["guide.next"].isHittable)
            capture("Discreet-\(locale)-top")
            tap(app.buttons["guide.read"])
            let confirm = app.buttons["guide.confirmRead"].firstMatch
            XCTAssertTrue(confirm.appears())
            capture("Discreet-\(locale)-question")
            confirm.tap()
            XCTAssertTrue(confirm.disappears())
            tap(app.buttons["guide.read"])
            let close = app.buttons["guide.questionClose"].firstMatch
            XCTAssertTrue(close.appears() && close.becomesHittable(timeout: 4))
            close.tap()
            checkStart()
            openUrgent()
            tap(app.buttons["guide.burns"].firstMatch)
            XCTAssertTrue(app.reach(app.staticTexts["guide.supportDisclaimer"]))
            XCTAssertTrue(app.staticTexts["guide.disclaimer"].exists)
            capture("Discreet-\(locale)-disclaimer")
            quickClose.tap()
            checkStart()
            capture("Discreet-\(locale)-closed")
        }
    }
}
