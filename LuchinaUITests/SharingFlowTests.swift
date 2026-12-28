import XCTest

/// One simulator. The transfer between two iPhones has its own unit tests.
@MainActor
final class SharingFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ arguments: [String], locale: String = "en-001") {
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

    /// The user starts the sharing, leaves the app and learns that it stopped.
    func testSharingStopsInTheBackground() throws {
        let server = try PackageServer()
        let book = try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: "book", withExtension: "zim")))
        server.publish(TestPackage(id: "book.wikivoyage.ru", type: "book", files: ["book.zim": book], changes: ["languages": ["ru"], "redistribution": true]))
        launch(["-packageTest", "sharing-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""], locale: "ru-GE")
        tap(any("now.tools"))
        tap(app.buttons["tool.books"])
        tap(app.buttons["books.choose"])
        tap(app.buttons["books.check"])
        tap(app.buttons["books.download"])
        let row = app.buttons["book.book.wikivoyage.ru"]
        for _ in 0 ..< 12 where !row.waitForExistence(timeout: 5) { app.swipeDown() }
        tap(app.buttons["books.sharing"])
        tap(app.buttons["sharing.start"])
        XCTAssertTrue(any("sharing.on").waitForExistence(timeout: 15))
        XCTAssertTrue(any("sharing.name").exists)
        capture("sharing-on")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        XCTAssertTrue(app.buttons["sharing.notice.ok"].firstMatch.waitForExistence(timeout: 10))
        capture("sharing-stopped")
        app.buttons["sharing.notice.ok"].firstMatch.tap()
        server.stop()
    }

    /// The new screens at the largest text size. Run it also on a small iPhone.
    func testNewScreensWithTheLargestText() {
        launch(["-trustedPeer", "-secondPeer", "-simulateUnfinishedBook", "YES", "-simulateLostFile", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"], locale: "ru-GE")
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        tap(any("family.exchange"))
        XCTAssertTrue(app.reach(app.switches["carrier.permit"]))
        capture("large-carrier")
        tap(any("exchange.files"))
        XCTAssertTrue(app.reach(app.buttons["files.send"]))
        capture("large-files")
        tap(app.buttons["files.receive"])
        XCTAssertTrue(any("files.lost").appears())
        XCTAssertTrue(app.reach(app.buttons["files.stop"]))
        capture("large-lost")
        app.openTab(0)
        tap(any("now.tools"))
        tap(app.buttons["tool.sharing"])
        XCTAssertTrue(app.reach(any("sharing.empty")))
        XCTAssertTrue(app.reach(app.buttons["sharing.unfinished.remove"]))
        capture("large-sharing")
        tap(app.buttons["sharing.files"])
        XCTAssertTrue(app.reach(app.buttons["drive.import"]))
        capture("large-drive")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["sharing.bulletins"])
        XCTAssertTrue(app.reach(app.buttons["bulletins.add"]))
        capture("large-bulletins")
    }

    /// The states of a message that waits for a carrier. No iPhone is near.
    func testMessageWaitsForACarrier() {
        launch(["-trustedPeer", "-secondPeer"])
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        tap(any("family.exchange"))
        tap(any("exchange.peer"))
        tap(any("peer.messages"))
        tap(any("message.entry"))
        any("message.entry").typeText("Synthetic text")
        tap(app.buttons["message.send"])
        XCTAssertTrue(any("delivery.saved").appears())
        tap(any("carrier.choose"))
        tap(app.buttons["Cid"].firstMatch)
        tap(any("carrier.confirm"))
        XCTAssertTrue(any("carrier.waiting").appears())
        XCTAssertFalse(any("carrier.given").exists || any("delivery.received").exists)
        capture("carrier")
        for _ in 0 ..< 2 { app.navigationBars.buttons.element(boundBy: 0).tap() }
        let permit = app.switches["carrier.permit"]
        XCTAssertTrue(app.reach(permit))
        // The label of the row is not the control.
        permit.switches.firstMatch.flip()
        XCTAssertEqual(permit.value as? String, "1")
        capture("permit")
    }
}
