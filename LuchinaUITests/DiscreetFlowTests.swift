import notify
import XCTest

/// Another person can pick up the phone. The argument `-discreetGuide` marks one bundled guide in a Debug simulator build.
@MainActor
final class DiscreetFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private var start: XCUIElement { app.buttons["now.mode"] }
    private var quickClose: XCUIElement { app.buttons["guide.quickClose"] }

    func testQuickCloseFromDigitalSearchAndRelatedGuide() {
        launch()
        openUrgent()
        search("AirTag")
        tap(app.buttons["search.quickClose"].firstMatch)
        checkStart()
        openUrgent()
        search("AirTag")
        tap(app.buttons["guide.hidden-tracker"].firstMatch)
        tap(app.buttons["related.phone-surveillance"].firstMatch)
        XCTAssertTrue(app.staticTexts["guide.instruction"].appears())
        tap(quickClose)
        checkStart()
    }

    private func launch(_ locale: String = "en-GE", language: String = "en", large: Bool = false, setup: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", setup ? "" : locale, "-AppleLanguages", "(\(language))", "-isolatedInventoryTests", "-discreetGuide", "burns"] + arguments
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
        // A slow simulator can lose the first tap.
        if !app.keyboards.firstMatch.waitForExistence(timeout: 5) { field.tap() }
        // Text that comes while the keyboard still opens can leave a keyboard without a field on the screen.
        Thread.sleep(forTimeInterval: 2)
        field.typeText(word)
        Thread.sleep(forTimeInterval: 1)
        field.typeText("\n")
    }

    private func checkStart(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(start.appears() && start.becomesHittable(timeout: 6), file: file, line: line)
        XCTAssertFalse(app.buttons["public.close"].exists || app.buttons["guide.next"].exists || quickClose.exists, file: file, line: line)
        XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: 4), file: file, line: line)
    }

    /// A new text can change the number of steps, so read it from the title of the first step.
    private func stepCount(file: StaticString = #filePath, line: UInt = #line) throws -> Int {
        let title = app.navigationBars.matching(NSPredicate(format: "identifier MATCHES %@", "(Step 1 of|Шаг 1 из) [0-9]+")).firstMatch
        XCTAssertTrue(title.appears(), "No title with the number of steps", file: file, line: line)
        return try XCTUnwrap(title.identifier.split(separator: " ").last.flatMap { Int($0) }, file: file, line: line)
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    func testADiscreetGuideDoesNotReturnFromTheBackground() throws {
        launch()
        openBurns()
        let count = try stepCount()
        app.buttons["guide.next"].tap()
        XCTAssertTrue(app.navigationBars["Step 2 of \(count)"].appears())
        app.sendToBackground()
        app.activate()
        checkStart()
        // The request for Urgent does not bring it back either.
        openBurns()
        XCTAssertTrue(app.navigationBars["Step 1 of \(count)"].appears())
        app.sendToBackground()
        notify_post("luchina.function.urgent")
        app.activate()
        XCTAssertTrue(app.navigationBars["Urgent"].appears(timeout: 12))
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        checkStart()
    }

    func testQuickCloseIsOnEachStepAndRemovesTheSearch() throws {
        launch()
        app.tabBars.buttons["Guides"].tap()
        search("burn")
        tap(app.buttons["guide.burns"].firstMatch)
        let count = try stepCount()
        for step in 1 ... count {
            XCTAssertTrue(app.navigationBars["Step \(step) of \(count)"].appears())
            XCTAssertTrue(quickClose.becomesHittable(timeout: 4), "\(step)")
            XCTAssertTrue(app.staticTexts["guide.callNote"].isHittable, "\(step)")
            XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable, "\(step)")
            if step < count { app.buttons["guide.next"].tap() }
        }
        quickClose.tap()
        checkStart()
        app.tabBars.buttons["Guides"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.appears())
        XCTAssertFalse((field.value as? String ?? "").contains("burn"))
        XCTAssertFalse(app.buttons["guide.next"].exists)
    }

    func testCloseBeforeOpeningAGuideAndAfterFollowingALink() {
        launch()
        openUrgent()
        search("he choked me")
        tap(app.buttons["search.quickClose"])
        checkStart()
        openUrgent()
        search("he choked me")
        tap(app.buttons["guide.after-strangulation"].firstMatch)
        tap(app.buttons["guide.related.cannot-call-safely"].firstMatch)
        XCTAssertTrue(app.reach(app.descendants(matching: .any)["guide.textService.GE"].firstMatch))
        quickClose.tap()
        checkStart()
    }

    func testQuickCloseLocksThePlan() {
        launch()
        app.tabBars.buttons["Family"].tap()
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        openBurns()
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
        openBurns()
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
        openBurns()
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
        XCTAssertTrue(app.secondStep.appears())
        XCTAssertFalse(quickClose.exists || app.staticTexts["guide.callNote"].exists)
        app.sendToBackground()
        XCTAssertEqual(notify_post("luchina.function.urgent"), 0)
        app.activate()
        XCTAssertTrue(app.navigationBars["Urgent"].appears(timeout: 12))
        XCTAssertFalse(app.secondStep.exists || app.alerts.firstMatch.exists)
        search("burns")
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
            openBurns()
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

    /// With large text, a full swipe can jump over a button. A short drag cannot.
    private func pull(to element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)), to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
        func isVisible() -> Bool { element.exists && element.isHittable && element.frame.midY < quickClose.frame.minY }
        for _ in 0 ..< 40 where !isVisible() {
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(isVisible(), "\(element)", file: file, line: line)
        return element
    }

    /// The list is long and its order can change, so the search finds the guide.
    private func openBurns(_ language: String = "en") {
        openUrgent()
        search(language == "ru" ? "ожоги" : "burns")
        tap(app.buttons["guide.burns"].firstMatch)
    }

    func testReadingAsksAndLargeTextKeepsTheControls() {
        for (locale, language) in [("en-GE", "en"), ("ru-GE", "ru"), ("ru-DE", "ru")] {
            launch(locale, language: language, large: true)
            openBurns(language)
            XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
            XCTAssertTrue(app.staticTexts["guide.callNote"].isHittable && app.buttons["guide.next"].isHittable)
            capture("Discreet-\(locale)-top")
            pull(to: app.buttons["guide.read"]).tap()
            let confirm = app.alerts.buttons[language == "ru" ? "Прочитать вслух" : "Read aloud"].firstMatch
            XCTAssertTrue(confirm.appears())
            capture("Discreet-\(locale)-question")
            confirm.tap()
            XCTAssertTrue(confirm.disappears())
            pull(to: app.buttons["guide.read"]).tap()
            let close = app.alerts.buttons[language == "ru" ? "Быстро закрыть" : "Quick close"].firstMatch
            XCTAssertTrue(close.appears() && close.becomesHittable(timeout: 4))
            close.tap()
            checkStart()
            openBurns(language)
            _ = pull(to: app.staticTexts["guide.supportDisclaimer"])
            XCTAssertTrue(app.staticTexts["guide.disclaimer"].exists)
            capture("Discreet-\(locale)-disclaimer")
            quickClose.tap()
            checkStart()
            capture("Discreet-\(locale)-closed")
        }
    }

    /// A landscape screen has one row for all buttons. The instruction must be there without a scroll.
    func testDiscreetGuideFitsInLandscape() throws {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        for (locale, language) in [("en-GE", "en"), ("ru-GE", "ru")] {
            launch(locale, language: language)
            openBurns(language)
            let count = try stepCount()
            XCUIDevice.shared.orientation = .landscapeLeft
            // The frames are wrong while the screen turns.
            let turned = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in MainActor.assumeIsolated { self.app.frame.width > self.app.frame.height } }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [turned], timeout: 8), .completed)
            XCTAssertTrue(quickClose.becomesHittable(timeout: 6))
            app.buttons["guide.next"].tap()
            XCTAssertTrue(app.navigationBars[language == "ru" ? "Шаг 2 из \(count)" : "Step 2 of \(count)"].appears())
            let instruction = app.staticTexts["guide.instruction"].firstMatch
            XCTAssertTrue(instruction.appears() && quickClose.becomesHittable(timeout: 6))
            XCTAssertLessThanOrEqual(min(instruction.frame.maxY, instruction.frame.minY + 60), quickClose.frame.minY, locale)
            XCTAssertTrue(app.staticTexts["guide.callNote"].isHittable && app.buttons["guide.next"].isHittable)
            capture("Discreet-\(locale)-landscape")
            quickClose.tap()
            checkStart()
            XCUIDevice.shared.orientation = .portrait
        }
    }
}
