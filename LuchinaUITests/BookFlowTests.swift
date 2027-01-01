import XCTest

/// The server runs in the test process and has a signed synthetic book.
@MainActor
final class BookFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func open(_ server: PackageServer?, locale: String = "en-001", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        // Without a server, the key is not usable, so the downloads are closed.
        app.launchArguments += ["-packageTest", "books-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(server == nil ? "-" : TestPackage.publicKey)\"",
                                "-packageServer", "\"\(server?.address ?? "https://example.com")\""]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.descendants(matching: .any)["now.tools"].firstMatch)
        tap(app.buttons["tool.books"])
        XCTAssertTrue(app.descendants(matching: .any)["books.notice"].firstMatch.waitForExistence(timeout: 8))
    }

    private func publish(_ server: PackageServer, _ id: String, _ data: Data, language: String = "ru", version: Int = 1) {
        server.publish(TestPackage(id: id, version: version, type: "book", files: ["book.zim": data, "LICENSE.txt": Data("Synthetic license text".utf8)], changes: [
            "name": ["en": "Synthetic \(id)", "ru": "Учебная книга"], "languages": [language], "license": "CC-BY-SA-4.0", "attribution": "Test authors",
        ]))
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    /// The system can start a background download late. A new book is above the other rows, and `reach` scrolls only down.
    /// So wait at the top of the list.
    private func openBook(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let row = app.buttons["book.\(id)"]
        for _ in 0 ..< 12 where !row.waitForExistence(timeout: 5) { app.swipeDown() }
        tap(row, file: file, line: line)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func text(_ part: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func book(_ name: String = "book") throws -> Data { try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "zim"))) }

    func testChooseDownloadReadAndSearch() throws {
        let server = try PackageServer()
        try publish(server, "book.wikivoyage.ru", book())
        try publish(server, "book.wikivoyage.en", book(), language: "en")
        open(server, locale: "ru-GE")
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        // The suggestion is for the language of the interface. The size, license, date and source are visible before the download.
        let offer = app.switches["offer.book.wikivoyage.ru"]
        XCTAssertTrue(offer.waitForExistence(timeout: 10))
        XCTAssertEqual(offer.value as? String, "1")
        XCTAssertFalse(app.switches["offer.book.wikivoyage.en"].exists)
        for part in ["2026-12-26", "CC-BY-SA-4.0", "https://example.com/"] {
            if !text(part).waitForExistence(timeout: 1) { app.swipeUp() }
            XCTAssertTrue(text(part).waitForExistence(timeout: 4), part)
        }
        capture("set")
        tap(app.buttons["books.download"])
        openBook("book.wikivoyage.ru")
        XCTAssertTrue(app.descendants(matching: .any)["book.notice"].firstMatch.waitForExistence(timeout: 10))
        // The book works without the server.
        server.stop()
        tap(app.webViews.links["Старое название"])
        XCTAssertTrue(app.webViews.staticTexts["Горное озеро"].waitForExistence(timeout: 8))
        capture("page")
        tap(app.buttons["book.back"])
        tap(app.webViews.links["Внешний адрес"])
        XCTAssertTrue(text("https://example.com/page?q=1").waitForExistence(timeout: 8))
        capture("address")
        app.alerts.buttons.element(boundBy: 1).tap()
        XCTAssertEqual(app.state, .runningForeground)
        tap(app.searchFields.firstMatch)
        app.searchFields.firstMatch.typeText("фонари")
        let hit = app.buttons.matching(identifier: "book.hit").firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 12))
        XCTAssertEqual(hit.label, "Старый маяк")
        capture("search")
        hit.tap()
        XCTAssertTrue(app.webViews.staticTexts["Старый маяк"].waitForExistence(timeout: 8))
        // The text of the license is in the package, so it is readable without a connection.
        tap(app.buttons["book.info"])
        tap(app.buttons["book.text.LICENSE.txt"])
        XCTAssertTrue(text("Synthetic license text").waitForExistence(timeout: 8))
        capture("license")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.navigationBars.buttons["Закрыть"])
        // Books are not a part of Urgent.
        tap(app.buttons["public.urgent"].firstMatch)
        XCTAssertTrue(app.buttons["public.close"].waitForExistence(timeout: 8))
        XCTAssertFalse(text("Учебная книга").isHittable)
    }

    func testManualIsOnlyOnRequestAndItsCodeCanBeCopied() throws {
        let server = try PackageServer()
        try publish(server, "book.wikivoyage.en", book(), language: "en")
        try publish(server, "book.manual-git.en", book("manual"), language: "en")
        open(server)
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        XCTAssertTrue(app.switches["offer.book.wikivoyage.en"].waitForExistence(timeout: 10))
        let manual = app.switches["offer.book.manual-git.en"]
        XCTAssertFalse(manual.exists)
        let travel = app.switches["offer.book.wikivoyage.en"]
        XCTAssertTrue(app.reach(travel.switches.firstMatch))
        travel.switches.firstMatch.flip()
        // The new value can come after the tap.
        XCTAssertTrue(app.switches.matching(NSPredicate(format: "identifier == 'offer.book.wikivoyage.en' AND value == '0'")).firstMatch.appears())
        if !app.switches["books.manuals"].isHittable { app.swipeDown() }
        // A tap in the middle of a row does not change its switch.
        XCTAssertTrue(app.reach(app.switches["books.manuals"].switches.firstMatch))
        app.switches["books.manuals"].switches.firstMatch.flip()
        XCTAssertTrue(manual.waitForExistence(timeout: 8))
        XCTAssertEqual(manual.value as? String, "1")
        // The book that the user removed does not come back.
        if !travel.exists { app.swipeUp() }
        XCTAssertEqual(travel.value as? String, "0")
        capture("manuals")
        tap(app.buttons["books.download"])
        openBook("book.manual-git.en")
        tap(app.webViews.links["sample-rebase"])
        let code = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'rebase --onto main'")).firstMatch
        XCTAssertTrue(code.waitForExistence(timeout: 8))
        capture("code")
        code.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(CGVector(dx: 40, dy: 8)).press(forDuration: 1.2)
        tap(app.menuItems["Copy"].firstMatch)
        let search = app.searchFields.firstMatch
        tap(search)
        search.press(forDuration: 1.2)
        tap(app.menuItems["Paste"].firstMatch)
        XCTAssertTrue(["git", "rebase"].contains((search.value as? String ?? "").trimmingCharacters(in: .whitespaces)), "\(search.value ?? "")")
    }

    func testAnOpenBookContinuesAfterItsUpdate() throws {
        let server = try PackageServer()
        let id = "book.wikivoyage.en"
        try publish(server, id, book(), language: "en")
        open(server)
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        tap(app.buttons["books.download"])
        XCTAssertTrue(app.buttons["book.\(id)"].waitForExistence(timeout: 10))
        try publish(server, id, book(), language: "en", version: 2)
        let file = "/\(id)/2/book.zim"
        server.hold(file, 1000)
        tap(app.buttons["books.packages"])
        tap(app.buttons["packages.check"])
        // The installed version has the same identifier.
        tap(app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS 'Update available'", "package.\(id)")).firstMatch)
        tap(app.buttons["package.download"])
        XCTAssertTrue(app.buttons["transfer.pause"].waitForExistence(timeout: 8))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["book.\(id)"])
        tap(app.webViews.links["Старое название"])
        XCTAssertTrue(app.webViews.staticTexts["Горное озеро"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["book.back"].isEnabled)
        server.hold(file, nil)
        // The new edition has no reading history, but it shows the same page.
        let reopened = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == false"), object: app.buttons["book.back"])
        XCTAssertEqual(XCTWaiter.wait(for: [reopened], timeout: 20), .completed)
        XCTAssertTrue(app.webViews.staticTexts["Горное озеро"].waitForExistence(timeout: 8))
        tap(app.searchFields.firstMatch)
        app.searchFields.firstMatch.typeText("фонари")
        XCTAssertTrue(app.buttons["book.hit"].firstMatch.waitForExistence(timeout: 12))
    }

    func testDamagedBookShowsAnErrorAndTheAppContinues() throws {
        let server = try PackageServer()
        try publish(server, "book.damaged.en", book().prefix(30000), language: "en")
        open(server, large: true)
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        tap(app.buttons["books.download"])
        openBook("book.damaged.en")
        XCTAssertTrue(app.descendants(matching: .any)["book.damaged"].firstMatch.waitForExistence(timeout: 10))
        capture("damaged")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.descendants(matching: .any)["books.notice"].firstMatch.waitForExistence(timeout: 8))
    }

    func testRemovesABookAfterAConfirmation() throws {
        let server = try PackageServer()
        try publish(server, "book.wikivoyage.en", book(), language: "en")
        open(server)
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        XCTAssertTrue(app.switches["offer.book.wikivoyage.en"].waitForExistence(timeout: 10))
        tap(app.buttons["books.download"])
        let row = app.buttons["book.book.wikivoyage.en"]
        for _ in 0 ..< 12 where !row.waitForExistence(timeout: 5) { app.swipeDown() }
        row.swipeLeft()
        tap(app.buttons["Remove"].firstMatch)
        let confirm = app.buttons["books.remove.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        XCTAssertTrue(row.exists)
        capture("remove")
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 8))
    }

    func testDownloadsAreClosedWithoutKeyInGeorgian() {
        open(nil, locale: "ka-GE", large: true)
        XCTAssertFalse(app.buttons["books.choose"].exists)
        for _ in 0 ..< 4 where !app.descendants(matching: .any)["books.closed"].firstMatch.exists { app.swipeUp() }
        XCTAssertTrue(app.descendants(matching: .any)["books.closed"].firstMatch.exists)
        capture("closed")
    }
}
