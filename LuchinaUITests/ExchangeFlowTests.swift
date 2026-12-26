import XCTest

/// One simulator with a synthetic trusted iPhone that is never near.
@MainActor
final class ExchangeFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", large: Bool = false, trusted: Bool = true) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + (trusted ? ["-trustedPeer"] : [])
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func openFamily() {
        tap(app.tabBars.buttons.element(boundBy: 1))
        XCTAssertFalse(any("family.exchange").exists)
        tap(app.buttons["private.unlock"])
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !(element.waitForExistence(timeout: 4) && element.isHittable) {
            for _ in 0 ..< 12 where !(element.exists && element.isHittable) { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element)", file: file, line: line)
        element.tap()
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testStatusGoesOnlyToTheConfirmedIPhone() {
        launch()
        tap(any("now.safe"))
        tap(any("editor.save"))
        let peer = any("send.peer")
        XCTAssertTrue(peer.waitForExistence(timeout: 8))
        XCTAssertFalse(any("delivery.saved").exists)
        capture("send")
        tap(peer)
        tap(any("send.confirm"))
        XCTAssertTrue(peer.waitForNonExistence(timeout: 8))
        XCTAssertTrue(any("delivery.saved").waitForExistence(timeout: 8))
        XCTAssertFalse(any("delivery.sent").exists || any("delivery.received").exists)
        capture("saved")
    }

    func testMessageStateAndRemoval() {
        launch()
        openFamily()
        tap(any("family.exchange"))
        tap(any("exchange.peer"))
        tap(any("peer.messages"))
        XCTAssertFalse(app.buttons["message.send"].isEnabled)
        tap(any("message.entry"))
        any("message.entry").typeText("Synthetic text")
        tap(app.buttons["message.send"])
        XCTAssertTrue(any("delivery.saved").waitForExistence(timeout: 8))
        capture("message")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(any("peer.remove"))
        tap(any("peer.remove.confirm"))
        XCTAssertTrue(any("peer.remove").waitForNonExistence(timeout: 8))
        XCTAssertFalse(any("peer.messages").exists)
        capture("removed")
    }

    private func checkScreens(_ locale: String, large: Bool) {
        launch(locale, large: large)
        openFamily()
        tap(any("family.exchange"))
        capture("exchange-\(locale)")
        tap(any("exchange.invite"))
        tap(app.buttons["Ben"].firstMatch)
        XCTAssertTrue(any("code.image").waitForExistence(timeout: 8))
        capture("invite-\(locale)")
        tap(any("sheet.close"))
        tap(any("exchange.scan"))
        XCTAssertTrue(any("sheet.close").waitForExistence(timeout: 8))
        capture("scan-\(locale)")
        tap(any("sheet.close"))
        for _ in 0 ..< 6 where !(any("exchange.peer").exists && any("exchange.peer").isHittable) { app.swipeDown() }
        tap(any("exchange.peer"))
        capture("peer-\(locale)")
        tap(any("peer.codes"))
        XCTAssertTrue(any("code.image").waitForExistence(timeout: 8))
        capture("codes-\(locale)")
    }

    func testScreensInRussianWithLargeText() { checkScreens("ru-RU", large: true) }
    func testScreensInGerman() { checkScreens("de-GE", large: false) }
    func testScreensInGeorgian() { checkScreens("ka-GE", large: false) }
}
