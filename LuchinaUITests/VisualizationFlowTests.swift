import XCTest

@MainActor final class VisualizationFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", "on"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(app.reach(button), id, file: file, line: line)
        button.tap()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testGalleryControlsAndAllTenModels() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        for name in ["height", "flashlight", "compass", "meeting", "backpack", "apartment", "filter", "hand", "body", "pair"] {
            tap("scene.\(name)")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(play.appears())
            XCTAssertEqual(play.label, "Play")
            let slider = app.sliders["scene.progress"]
            XCTAssertTrue(app.reach(slider))
            capture("\(name)-start")
            if name == "height" {
                tap("scene.highlight")
                XCTAssertTrue(app.buttons["scene.highlight"].wait(for: \.isSelected, toEqual: true, timeout: 3))
                capture("height-highlight")
                tap("scene.play")
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
                play.tap()
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
                tap("scene.in")
                tap("scene.reset")
                XCTAssertFalse(app.buttons["scene.highlight"].isSelected)
            }
            slider.adjust(toNormalizedSliderPosition: 0.5)
            capture("\(name)-middle")
            slider.adjust(toNormalizedSliderPosition: 1)
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 4))
            capture("\(name)-end")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testMeetingExampleStaysOnTheCurrentStep() {
        launch("ru-GE", large: true)
        app.openTab(4)
        tap("guide.meeting-point")
        tap("scene.disclosure")
        tap("scene.play")
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
        let reset = app.buttons["scene.reset"]
        XCTAssertTrue(reset.isHittable)
        XCTAssertLessThanOrEqual(reset.frame.maxX, app.frame.maxX - 16)
        capture("meeting-large")
        next.tap()
        XCTAssertTrue(app.buttons["scene.disclosure"].disappears())
        XCTAssertFalse(app.buttons["scene.play"].exists)
        XCTAssertTrue(next.isHittable)
    }

    func testExamplesOpenInsideTools() {
        launch("en-GE")
        tap("now.tools")
        for tool in ["compass", "measure"] {
            tap("tool.\(tool)")
            tap("scene.disclosure")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(app.reach(play))
            XCTAssertEqual(play.label, "Play")
            capture("inline-\(tool)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testCompassExampleControlsWithLargeTextInEveryLanguage() {
        for locale in ["ru-GE", "en-DE", "de-AT", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE"] {
            launch(locale, large: true)
            tap("shortcut.compass")
            tap("scene.disclosure")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(app.reach(play), locale)
            XCTAssertFalse(play.label.isEmpty, locale)
            XCTAssertTrue(app.buttons["scene.reset"].isHittable, locale)
            XCTAssertTrue(app.sliders["scene.progress"].isHittable, locale)
            XCTAssertTrue(app.descendants(matching: .any)["scene.slow"].firstMatch.isHittable, locale)
            capture("controls-\(locale)")
            app.terminate()
        }
    }
}
