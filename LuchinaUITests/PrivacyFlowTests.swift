import Vision
import XCTest

/// Reads the picture of the app switcher, because the cover does not change the elements below it.
@MainActor
final class PrivacyFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "en-001", "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-trustedPeer"]
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.appears() && element.becomesHittable(timeout: 3), "\(element)", file: file, line: line)
        element.tap()
    }

    private func visibleText() throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(data: XCUIScreen.main.screenshot().pngRepresentation).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    /// Opens the app switcher, looks for the private text and returns to the app.
    private func checkSwitcher(hides secret: String, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(try visibleText().contains(secret), "The text must be visible before the check", file: file, line: line)
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.999))
            .press(forDuration: 0.05, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)), withVelocity: .slow, thenHoldForDuration: 1)
        var text = ""
        for _ in 0 ..< 5 {
            text = try visibleText()
            if text.contains("Luchina") { break }
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "switcher"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(text.contains("Luchina"), "The app switcher is not open: \(text)", file: file, line: line)
        XCTAssertFalse(text.contains(secret), text, file: file, line: line)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), file: file, line: line)
    }

    func testSwitcherHidesADialogAndKeepsIt() throws {
        launch()
        tap(any("now.safe"))
        tap(any("editor.save"))
        tap(any("send.peer"))
        XCTAssertTrue(any("send.confirm").appears())
        try checkSwitcher(hides: "Ben")
        // The question is still open and works.
        tap(any("send.confirm"))
        XCTAssertTrue(any("delivery.saved").appears())
    }

    func testSwitcherHidesAMenu() throws {
        launch()
        tap(app.tabBars.buttons.element(boundBy: 1))
        tap(app.buttons["private.unlock"])
        tap(any("family.exchange"))
        tap(any("exchange.invite"))
        XCTAssertTrue(app.buttons["Ben"].appears())
        try checkSwitcher(hides: "Ben")
    }

    func testSwitcherKeepsTypedText() throws {
        launch()
        tap(any("now.safe"))
        let field = app.textFields.firstMatch
        tap(field)
        field.typeText("Synthetic place")
        try checkSwitcher(hides: "Synthetic place")
        XCTAssertTrue(field.appears())
        XCTAssertEqual(field.value as? String, "Synthetic place")
    }
}
