import XCTest

/// One field finds a guide, a place, a page of a book and a record of the plan. All data is synthetic, except the map of Andorra.
@MainActor
final class SearchFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, _ arguments: [String]) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func openTab(_ index: Int) {
        let tab = app.tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(tab.appears())
        tab.tap()
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    /// Replaces the text of the field.
    private func search(_ text: String) {
        let field = app.searchFields.firstMatch
        tap(field)
        if let old = field.value as? String, old != field.placeholderValue, !old.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        // The Return key also closes the keyboard, which covers the results.
        field.typeText(text + "\n")
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func sample(_ name: String, _ type: String) throws -> Data {
        try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: type)))
    }

    func testFindsPublicSourcesWithALockedPlan() throws {
        let server = try PackageServer()
        defer { server.stop() }
        try server.publish(TestPackage(id: "map.andorra", files: ["map.pmtiles": sample("andorra", "pmtiles"), "places.json": sample("andorra-places", "json")],
                                       changes: ["attribution": "© OpenStreetMap contributors", "license": "ODbL-1.0", "published": "2026-12-25", "regions": ["AD"]]))
        try server.publish(TestPackage(id: "book.test", type: "book", files: ["book.zim": sample("book", "zim")], changes: ["languages": ["ru"]]))
        launch("ru-GE", ["-packageTest", "search-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""])
        openTab(3)
        tap(any("map.packages"))
        tap(any("packages.check"))
        for id in ["map.andorra", "book.test"] {
            tap(any("package.\(id)"))
            tap(any("package.download"))
            XCTAssertTrue(any("package.download").disappears(timeout: 30))
            if any("packages.check").exists == false { app.navigationBars.buttons.element(boundBy: 0).tap() }
        }
        openTab(4)
        // A spelling error. No specific guide has an approval, so the emergency call is first.
        search("пожрр")
        XCTAssertTrue(any("guide.emergency-call").appears())
        XCTAssertTrue(app.reach(any("search.locked")))
        capture("urgent")
        search("фонари")
        XCTAssertTrue(app.reach(any("search.page")))
        XCTAssertTrue(any("search.page").label.contains("2026"), any("search.page").label)
        XCTAssertTrue(any("search.books.note").exists)
        capture("book")
        tap(any("search.page"))
        XCTAssertTrue(app.webViews.staticTexts["Старый маяк"].firstMatch.appears(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        search("meritxell")
        let place = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'search.place.'")).firstMatch
        XCTAssertTrue(app.reach(place))
        capture("place")
        tap(place)
        tap(any("place.show"))
        XCTAssertTrue(any("map.drawn").appears(timeout: 20))
        capture("map")
    }

    func testARecordDisappearsAfterALock() {
        launch("en-001", ["-trustedPeer"])
        openTab(1)
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        openTab(4)
        search("ben")
        XCTAssertTrue(app.reach(any("search.plan")))
        capture("record")
        tap(any("search.plan"))
        // The cover of the record keeps the way to the emergency guides.
        tap(app.buttons["public.urgent"].firstMatch)
        tap(any("public.close"))
        capture("record-open")
        tap(any("search.close"))
        app.sendToBackground()
        app.activate()
        // The lock closes the screen and removes the text.
        openTab(4)
        search("ben")
        XCTAssertTrue(app.reach(any("search.locked")))
        XCTAssertFalse(any("search.plan").exists)
        capture("locked")
    }
}
