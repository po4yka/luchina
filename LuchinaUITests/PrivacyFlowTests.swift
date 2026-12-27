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
            system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.999))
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
        // On the CI runner the question was closed after the return. This check shows if the gesture closes it.
        if let question { XCTAssertTrue(question.exists, "The question closed before the return", file: file, line: line) }
        // A tap on the picture of the app could reach the app and close its dialog.
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), file: file, line: line)
    }

    private func probe(_ hold: Double, _ dy: Double, _ speed: XCUIGestureVelocity = .slow, _ end: Double = 0.6) {
        launch()
        tap(any("now.safe"))
        tap(any("editor.save"))
        tap(any("send.peer"))
        XCTAssertTrue(any("send.confirm").appears())
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: dy))
            .press(forDuration: hold, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)), withVelocity: speed, thenHoldForDuration: 1)
        let open = any("send.confirm").exists, state = app.state.rawValue
        let text = (try? visibleText())?.replacingOccurrences(of: "\n", with: "|") ?? ""
        app.activate()
        _ = app.wait(for: .runningForeground, timeout: 10)
        let after = any("send.confirm").appears(), sheet = any("send.peer").exists
        XCTFail("PROBE hold \(hold) dy \(dy) speed \(speed.rawValue) end \(end) state \(state) open \(open) after \(after) sheet \(sheet) text \(text)")
    }
    func testProbeA() { probe(0.05, 0.999) }
    func testProbeB() { probe(0.5, 0.999) }
    func testProbeC() { probe(1.0, 0.999) }
    func testProbeD() { probe(0.05, 1.0) }
    func testProbeE() { probe(0.5, 1.0) }
    func testProbeF() { probe(0.5, 0.999, .default) }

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
