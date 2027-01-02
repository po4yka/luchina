import XCTest

@MainActor
final class CameraTranslationFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func open(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        app.buttons["now.tools"].tap()
        let tool = app.buttons["tool.cameraTranslation"]
        XCTAssertTrue(app.reach(tool))
        tool.tap()
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testGeorgianSign() {
        open("ru-GE")
        let example = app.buttons["cameraTranslation.example"]
        XCTAssertTrue(example.waitForExistence(timeout: 8))
        capture("CameraSetup")
        example.tap()
        let row = app.buttons["cameraTranslation.row.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        XCTAssertTrue(row.label.contains("Тбилиси"))
        capture("CameraOverlay")
        let original = app.switches["cameraTranslation.original"].firstMatch
        XCTAssertTrue(original.exists)
        original.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(original.value as? String, "1")
        capture("CameraOriginal")
        app.sliders["cameraTranslation.zoom"].adjust(toNormalizedSliderPosition: 0.4)
        capture("CameraZoom")
        XCTAssertTrue(app.reach(row))
        row.tap()
        XCTAssertTrue(app.buttons["translation.compare"].waitForExistence(timeout: 8))
        capture("CameraLine")
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertFalse(row.exists)
    }

    func testLargeTextAndMissingCamera() {
        open("en-GE", large: true)
        let start = app.buttons["cameraTranslation.start"]
        XCTAssertTrue(app.reach(start))
        capture("CameraLarge")
        #if targetEnvironment(simulator)
        start.tap()
        XCTAssertTrue(app.staticTexts["cameraTranslation.unavailable"].waitForExistence(timeout: 10))
        capture("CameraUnavailable")
        app.buttons["cameraTranslation.close"].tap()
        #endif
        let example = app.buttons["cameraTranslation.example"]
        XCTAssertTrue(app.reach(example))
        example.tap()
        let row = app.buttons["cameraTranslation.row.1"]
        XCTAssertTrue(app.reach(row))
        XCTAssertTrue(row.label.contains("Platform 12"))
        capture("CameraLargeLines")
    }
}
