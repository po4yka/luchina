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
        // MLX does not run in the simulator, so an answer comes only from the selected stand-in.
        server.publish(TestPackage(id: "model.other", type: "model", files: ["config.json": Data("{}".utf8)], changes: ["name": ["en": "Other model"], "memory": 1]))
        server.publish(TestPackage(id: "model.large", type: "model", files: ["stand-in.txt": Data("STAND-IN".utf8)], changes: ["name": ["en": "Large model"], "memory": 64]))
        let list = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[2]}]}"#.utf8)
        server.publish(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list]))
        server.hold("/guides/1/withdrawals.json", 1)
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
        for id in ["book.valley", "model.other", "model.test"] {
            tap(any("package.\(id)"))
            tap(any("package.download"))
            XCTAssertTrue(any("package.download").disappears(timeout: 30))
            if any("packages.check").exists == false { app.navigationBars.buttons.element(boundBy: 0).tap() }
        }
        for id in ["model.other", "model.test"] {
            tap(any("package.\(id)"))
            XCTAssertTrue(app.reach(any("package.remove")))
            // An earlier run can leave the selection of the first model.
            if id == "model.test" || any("package.select").exists { tap(any("package.select")) }
            XCTAssertTrue(any("package.selected").appears())
            capture("selected \(id)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        tap(any("package.guides"))
        tap(any("package.download"))
        // The search does not need the private plan.
        app.openTab(2)
        XCTAssertTrue(app.buttons["private.unlock"].firstMatch.appears())
        app.openTab(4)
        tap(any("answers.open"))
        ask("How much is a ferry ticket?")
        // The app can miss an emergency, so each question has a way to the urgent guides.
        tap(any("answers.danger.all"))
        tap(any("public.close"))
        XCTAssertTrue(app.reach(any("answers.write")))
        XCTAssertFalse(any("answers.statement").exists)
        tap(any("answers.write"))
        XCTAssertTrue(any("answers.statement").appears())
        XCTAssertTrue(any("answers.statement").label.contains("4 coins"), any("answers.statement").label)
        capture("generated")
        tap(any("answers.source"))
        XCTAssertTrue(app.webViews.staticTexts["Ferry"].firstMatch.appears(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // An urgent question shows the call and its guide before the passages, and never offers a generated text.
        ask("he is not breathing")
        XCTAssertTrue(any("answers.urgent").appears())
        XCTAssertFalse(any("answers.write").exists)
        XCTAssertTrue(any("answers.urgent.guide").appears())
        XCTAssertTrue(any("answers.urgent.guide").label.contains("CPR for an adult"))
        let notice = any("answers.review")
        XCTAssertTrue(notice.appears())
        XCTAssertLessThan(any("answers.urgent").frame.minY, any("answers.urgent.guide").frame.minY)
        XCTAssertLessThan(any("answers.urgent.guide").frame.minY, notice.frame.minY)
        capture("urgent")
        // Related guides can fill the rest of the screen. The notice must precede them.
        let allGuides = any("answers.danger.all")
        XCTAssertTrue(app.reach(allGuides, shortDrags: true))
        let related = any("answers.danger")
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "answers.review").count, 1)
        XCTAssertLessThan(notice.frame.minY, (related.exists ? related : allGuides).frame.minY)
        XCTAssertFalse(any("answers.write").exists)
        // After a signed withdrawal, the app asks the same question again and the guide is not a source.
        ask("Add a primary point, an alternate point and an out-of-town point")
        let withdrawn = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'answers.' AND label CONTAINS 'Agree on a meeting point'")).firstMatch
        XCTAssertTrue(app.reach(withdrawn))
        server.hold("/guides/1/withdrawals.json", nil)
        XCTAssertTrue(withdrawn.disappears(timeout: 30))
    }

    func testAnUrgentAnswerIsVisibleWithTheLargestText() {
        // One number, several numbers, and no number.
        for (locale, question, help) in [("ru-GE", "Папа упал и не дышит", "answers.urgent"), ("ru-KZ", "Папа упал и не дышит", "answers.urgent"),
                                         ("en-001", "My father is not breathing", "answers.urgent.guide")] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            tap(any("answers.open"))
            ask(question)
            // No scroll: the user does not know that there is more below.
            // The region name and each number share the section identifier.
            // Check the actual call control, never the region name.
            let action = help == "answers.urgent" ? app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", help, "112")).firstMatch : any(help)
            XCTAssertTrue(action.becomesHittable(timeout: 10), locale)
            Thread.sleep(forTimeInterval: 1)
            XCTAssertTrue(action.isHittable, locale)
            XCTAssertLessThanOrEqual(action.frame.maxY, app.tabBars.firstMatch.frame.minY + 1, locale)
            capture("urgent large text \(locale)")
            app.terminate()
        }
    }

    /// No person speaks and no language is translated: both come from stand-ins.
    func testTwoPeopleTalk() throws {
        let server = try PackageServer()
        defer { server.stop() }
        server.publish(TestPackage(id: "speech.test", type: "speech", files: ["model.tzf": Data(count: 10), "vad.onnx": Data(count: 10)], changes: ["languages": ["en", "de"]]))
        launch("en-001", ["-translationSource", "en", "-translationTarget", "de", "-translationStandIn", "-speechStandIn",
                          "-packageTest", "ui-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        tap(any("translation.conversation"))
        // One package has both languages, so one download is sufficient.
        tap(app.buttons["speech.download"].firstMatch)
        XCTAssertTrue(app.buttons["speech.start"].firstMatch.appears(timeout: 20))
        let buttons = app.buttons.matching(identifier: "speech.start")
        XCTAssertEqual(buttons.allElementsBoundByIndex.map(\.label), ["Speak, English", "Sprechen, Deutsch"])
        buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["speech.stop"].appears())
        XCTAssertFalse(app.buttons["speech.start"].firstMatch.isEnabled)
        capture("conversation recording")
        app.buttons["speech.stop"].tap()
        // The short utterance can finish while the test reads the text and warning.
        // Observe playback first, then check the persistent rows.
        let voice = app.buttons["conversation.speak"].firstMatch
        XCTAssertTrue(voice.wait(for: \.label, toEqual: "Stop", timeout: 60))
        XCTAssertTrue(app.staticTexts["[de] Where is the station?"].appears())
        XCTAssertTrue(any("conversation.label").label.contains("Machine translation"))
        XCTAssertTrue(any("conversation.label").label.contains("It can contain errors."))
        capture("conversation first")
        buttons.element(boundBy: 1).tap()
        tap(app.buttons["speech.stop"])
        XCTAssertTrue(app.staticTexts["[en] Er kommt um 15:30 Uhr."].appears())
        capture("conversation second")
        XCTAssertTrue(app.reach(app.staticTexts["[de] Where is the station?"]))
        // The screen says that it deletes the conversation.
        app.openTab(4)
        app.openTab(0)
        XCTAssertTrue(app.buttons["speech.start"].firstMatch.appears())
        XCTAssertFalse(any("conversation.translation").exists)
    }

    /// With large text, the list moves to the new translation. The people must still see that no person checked it.
    func testLargeTextShowsTheLabelOfTheTranslation() throws {
        let server = try PackageServer()
        defer { server.stop() }
        server.publish(TestPackage(id: "speech.test", type: "speech", files: ["model.tzf": Data(count: 10), "vad.onnx": Data(count: 10)], changes: ["languages": ["en", "de"]]))
        launch("de-DE", ["-translationSource", "de", "-translationTarget", "en", "-translationStandIn", "-speechStandIn", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL",
                         "-packageTest", "ui-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        tap(any("translation.conversation"))
        tap(app.buttons["speech.download"].firstMatch)
        XCTAssertTrue(app.buttons["speech.start"].firstMatch.appears(timeout: 20))
        app.buttons["speech.start"].firstMatch.tap()
        XCTAssertTrue(app.buttons["speech.stop"].appears())
        capture("conversation large recording")
        app.buttons["speech.stop"].tap()
        // The voice row must have space even while iOS finds voices.
        // testTwoPeopleTalk checks that playback actually starts.
        let translation = app.staticTexts["[en] Er kommt um 15:30 Uhr."]
        let label = any("conversation.label")
        let rows = [translation, label, app.buttons["conversation.speak"].firstMatch]
        let visible = rows.map { expectation(for: NSPredicate(format: "exists == true"), evaluatedWith: $0) }
        wait(for: visible, timeout: 60)
        capture("conversation large")
        XCTAssertGreaterThan(label.frame.minY, translation.frame.maxY)
        XCTAssertLessThan(label.frame.minY + 60, app.tabBars.firstMatch.frame.minY)
    }

    func testTranslationExplainsWhatIsNotPossible() {
        // The simulator supports no pair at all, so this checks only the screen and its message, not the support for Georgian.
        launch("en-001", ["-translationSource", "en", "-translationTarget", "ka"])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        XCTAssertTrue(any("translation.unsupported").appears())
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Georgian")).firstMatch.exists)
        XCTAssertFalse(any("translation.start").exists)
        capture("unsupported pair")
        app.terminate()
        launch("en-001", ["-translationSource", "en", "-translationTarget", "de", "-translationStandIn"])
        tap(any("now.tools"))
        tap(any("tool.translation"))
        tap(any("translation.text"))
        any("translation.text").typeText("Where is the station?")
        tap(any("translation.start"))
        XCTAssertTrue(any("translation.label").appears())
        XCTAssertTrue(any("translation.label").label.contains("Machine translation"))
        capture("result")
        tap(any("translation.text"))
        any("translation.text").typeText(" He is not breathing. ")
        tap(any("translation.start"))
        XCTAssertTrue(app.reach(any("translation.result")))
        XCTAssertTrue(any("translation.result").label.contains("He is not breathing."))
        XCTAssertTrue(any("translation.label").label.contains("It can contain errors."))
        capture("emergency translation")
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
