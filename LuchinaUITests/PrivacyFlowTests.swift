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

    /// Opens the app switcher over a private screen, looks for the private text and returns to the app.
    private func checkSwitcher(hides secret: String, keeps question: XCUIElement? = nil, file: StaticString = #filePath, line: UInt = #line, over open: () -> Void) throws {
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        var text = ""
        for _ in 0 ..< 2 {
            launch()
            open()
            XCTAssertTrue(try visibleText().contains(secret), "The text must be visible before the check", file: file, line: line)
            // The app also gets this touch. The system takes it back at once only if it starts in the last row of pixels.
            // Otherwise iOS sees a touch outside the question and closes the question.
            system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1))
                .press(forDuration: 0.05, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)), withVelocity: .slow, thenHoldForDuration: 1)
            for _ in 0 ..< 5 {
                text = try visibleText()
                if text.contains("Luchina") { break }
            }
            if app.state == .runningForeground { break }
            // The gesture opened the Home Screen, which also shows the name of the app. The plan is locked now, so start again.
            text = "The Home Screen is open"
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "switcher"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(text.contains("Luchina"), "The app switcher is not open: \(text)", file: file, line: line)
        XCTAssertFalse(text.contains(secret), text, file: file, line: line)
        if let question { XCTAssertTrue(question.exists, "The question closed before the return", file: file, line: line) }
        // A tap on the picture of the app could reach the app and close its dialog.
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), file: file, line: line)
    }

    func testSwitcherHidesADialogAndKeepsIt() throws {
        try checkSwitcher(hides: "Ben", keeps: any("send.confirm")) {
            tap(any("now.safe"))
            tap(any("editor.save"))
            tap(any("send.peer"))
            XCTAssertTrue(any("send.confirm").appears())
        }
        // The question is still open and works.
        XCTAssertTrue(any("send.confirm").appears(), (try? visibleText()) ?? "")
        tap(any("send.confirm"))
        XCTAssertTrue(any("delivery.saved").appears())
    }

    func testSwitcherHidesAMenu() throws {
        try checkSwitcher(hides: "Ben") {
            app.openTab(1)
            tap(app.buttons["private.unlock"])
            tap(any("family.exchange"))
            tap(any("exchange.invite"))
            XCTAssertTrue(app.buttons["Ben"].appears())
        }
    }

    func testSwitcherKeepsTypedText() throws {
        let field = app.textFields.firstMatch
        try checkSwitcher(hides: "Synthetic place") {
            tap(any("now.safe"))
            tap(field)
            field.typeText("Synthetic place")
        }
        XCTAssertTrue(field.appears())
        XCTAssertEqual(field.value as? String, "Synthetic place")
    }
}
