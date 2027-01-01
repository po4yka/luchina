import XCTest

/// One simulator with a synthetic trusted iPhone that is never near.
@MainActor
final class ExchangeFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String = "en-001", large: Bool = false, trusted: Bool = true, sensors: String? = nil) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + (trusted ? ["-trustedPeer"] : [])
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        if let sensors { app.launchArguments += ["-simulateSensors", sensors] }
        app.launch()
    }

    private func openFamily() {
        app.openTab(1)
        XCTAssertFalse(any("family.exchange").exists)
        tap(app.buttons["private.unlock"])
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

    func testStatusGoesOnlyToTheConfirmedIPhone() {
        launch()
        tap(any("now.safe"))
        XCTAssertTrue(any("editor.save").appears())
        // The consent is off by default.
        XCTAssertFalse(any("status.location").exists)
        tap(any("editor.save"))
        let peer = any("send.peer")
        XCTAssertTrue(peer.appears())
        XCTAssertFalse(any("delivery.saved").exists)
        capture("send")
        tap(peer)
        tap(any("send.confirm"))
        XCTAssertTrue(peer.disappears())
        XCTAssertTrue(any("delivery.saved").appears())
        XCTAssertFalse(any("delivery.sent").exists || any("delivery.received").exists)
        capture("saved")
    }

    private func allowLocation() {
        openFamily()
        tap(any("family.members"))
        tap(any("member.row"))
        let consent = app.switches["member.location"].firstMatch
        XCTAssertTrue(app.reach(consent))
        XCTAssertEqual(consent.value as? String, "0")
        consent.switches.firstMatch.tap()
        XCTAssertEqual(consent.value as? String, "1")
        tap(any("editor.save"))
        XCTAssertTrue(any("editor.save").disappears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.openTab(0)
    }

    /// The sensor simulation gives a synthetic position, so the screenshots have no real one.
    func testLocationIsOptionalForEachStatus() {
        launch(sensors: "on")
        allowLocation()
        tap(any("now.safe"))
        tap(any("status.location"))
        XCTAssertTrue(any("location.coordinates").appears())
        for id in ["location.accuracy", "location.time", "status.location.again"] { XCTAssertTrue(app.reach(any(id)), id) }
        tap(any("status.location.remove"))
        XCTAssertTrue(any("location.coordinates").disappears())
        tap(any("status.location"))
        capture("location")
        tap(any("editor.save"))
        let include = app.switches["send.location"].firstMatch
        XCTAssertTrue(app.reach(include))
        XCTAssertEqual(include.value as? String, "1")
        include.switches.firstMatch.tap()
        XCTAssertEqual(include.value as? String, "0")
        let text = any("sms.text")
        XCTAssertTrue(app.reach(text))
        XCTAssertFalse(text.label.contains("42.50630"))
        tap(any("sheet.close"))
        openReport()
        for id in ["location.coordinates", "location.accuracy", "location.time", "location.noMap"] { XCTAssertTrue(app.reach(any(id)), id) }
        XCTAssertFalse(any("location.distance").exists)
        tap(any("location.measure"))
        XCTAssertTrue(app.reach(any("location.distance")))
        capture("report")
    }

    private func openReport() {
        app.openTab(1)
        tap(any("family.update"))
    }

    func testLocationFitsWithLargeRussianText() {
        launch("ru-RU", large: true, sensors: "on")
        allowLocation()
        tap(any("now.safe"))
        tap(any("status.location"))
        XCTAssertTrue(app.reach(any("status.location.remove")))
        capture("location-ru")
        tap(any("editor.save"))
        XCTAssertTrue(app.reach(app.switches["send.location"].firstMatch))
        capture("send-ru")
        tap(any("sheet.close"))
        openReport()
        XCTAssertTrue(app.reach(any("location.coordinates")))
        capture("report-ru")
        tap(any("location.measure"))
        XCTAssertTrue(app.reach(any("location.distance")))
        capture("distance-ru")
    }

    func testRefusedLocationHasAClearResult() {
        launch(sensors: "denied")
        allowLocation()
        tap(any("now.safe"))
        tap(any("status.location"))
        XCTAssertTrue(app.reach(any("location.denied")))
        XCTAssertTrue(any("editor.save").isEnabled)
        capture("denied")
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
        XCTAssertTrue(any("delivery.saved").appears())
        capture("message")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(any("peer.remove"))
        tap(any("peer.remove.confirm"))
        XCTAssertTrue(any("peer.remove").disappears())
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
        XCTAssertTrue(any("code.image").appears())
        capture("invite-\(locale)")
        tap(any("sheet.close"))
        tap(any("exchange.scan"))
        XCTAssertTrue(any("sheet.close").appears())
        capture("scan-\(locale)")
        tap(any("sheet.close"))
        for _ in 0 ..< 6 where !(any("exchange.peer").exists && any("exchange.peer").isHittable) { app.swipeDown() }
        tap(any("exchange.peer"))
        capture("peer-\(locale)")
        tap(any("peer.codes"))
        XCTAssertTrue(any("code.image").appears())
        capture("codes-\(locale)")
    }

    func testScreensInRussianWithLargeText() { checkScreens("ru-RU", large: true) }
    func testScreensInGerman() { checkScreens("de-GE", large: false) }
    func testScreensInGeorgian() { checkScreens("ka-GE", large: false) }
}
