import XCTest

/// The server has a synthetic book and a stand-in for the language model. No real model runs in these tests.
@MainActor
final class AnswerFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, _ arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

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

    /// The field is at the start of the list.
    private func ask(_ text: String) {
        let field = any("answers.question")
        for _ in 0 ..< 6 where !field.isHittable { app.swipeDown() }
        // The cursor must be after the last letter, or a part of the old question stays.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.95)).tap()
        if let old = field.value as? String, old != field.placeholderValue, !old.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(text + "\n")
    }

    func testAnswersWithSourcesAndGeneratesOnlyOnRequest() throws {
        let server = try PackageServer()
        defer { server.stop() }
        let book = try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: "answers-en", withExtension: "zim")))
        server.publish(TestPackage(id: "book.valley", type: "book", files: ["book.zim": book], changes: ["name": ["en": "Valley handbook"], "languages": ["en"]]))
        server.publish(TestPackage(id: "model.test", type: "model", files: ["stand-in.txt": Data("STAND-IN".utf8)], changes: ["name": ["en": "Stand-in model"], "memory": 1]))
        server.publish(TestPackage(id: "model.large", type: "model", files: ["stand-in.txt": Data("STAND-IN".utf8)], changes: ["name": ["en": "Large model"], "memory": 64]))
        launch("en-001", ["-packageTest", "answers-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""])
        app.openTab(3)
        tap(any("map.packages"))
        tap(any("packages.check"))
        // An iPhone with too little memory cannot download the model.
        tap(any("package.model.large"))
        XCTAssertTrue(app.reach(any("package.unsupported")))
        XCTAssertTrue(app.reach(any("package.download")))
        XCTAssertFalse(any("package.download").isEnabled)
        capture("unsupported model")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        for id in ["book.valley", "model.test"] {
            tap(any("package.\(id)"))
            tap(any("package.download"))
            XCTAssertTrue(any("package.download").disappears(timeout: 30))
            if any("packages.check").exists == false { app.navigationBars.buttons.element(boundBy: 0).tap() }
        }
        app.openTab(4)
        tap(any("answers.open"))
        ask("How much is a ferry ticket?")
        XCTAssertTrue(app.reach(any("answers.write")))
        XCTAssertFalse(any("answers.statement").exists)
        tap(any("answers.write"))
        XCTAssertTrue(any("answers.statement").appears())
        XCTAssertTrue(any("answers.statement").label.contains("4 coins"), any("answers.statement").label)
        capture("generated")
        tap(any("answers.source"))
        XCTAssertTrue(app.webViews.staticTexts["Ferry"].firstMatch.appears(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // An urgent question shows the call first and never offers a generated text.
        ask("he is not breathing")
        XCTAssertTrue(any("answers.urgent").appears())
        XCTAssertFalse(any("answers.write").exists)
        capture("urgent")
    }

    func testTranslationExplainsWhatIsNotPossible() {
        launch("en-001", ["-translationSource", "en", "-translationTarget", "ka"])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        XCTAssertTrue(any("translation.unsupported").appears())
        XCTAssertFalse(any("translation.start").exists)
        capture("georgian")
        app.terminate()
        launch("ru-GE", ["-translationSource", "ru", "-translationTarget", "en"])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        // The result depends on the languages of the device.
        let states = ["translation.text", "translation.download", "translation.unsupported"]
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", states)).firstMatch.appears())
        XCTAssertTrue(app.reach(any("translation.limits")))
        capture("russian")
    }
}
