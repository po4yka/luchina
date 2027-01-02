import XCTest

@MainActor
final class AlertFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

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

    private func feed() -> Data {
        let now = Date.now
        let time = ISO8601DateFormatter()
        let text = """
        <feed xmlns="http://www.w3.org/2005/Atom"><updated>\(time.string(from: now))</updated><entry><content>
        <alert xmlns="urn:oasis:names:tc:emergency:cap:1.2"><identifier>test-1</identifier><sender>test</sender><sent>\(time.string(from: now))</sent>
        <status>Actual</status><msgType>Alert</msgType><scope>Public</scope><info><language>en-GB</language><event>Wind warning</event>
        <severity>Moderate</severity><eventCode><valueName>test</valueName><value>wind</value></eventCode><expires>\(time.string(from: now + 7200))</expires>
        <headline>Synthetic wind warning</headline><area><areaDesc>Test area</areaDesc></area></info></alert></content></entry></feed>
        """
        return Data(text.utf8)
    }

    func testWarningsNeedConsentAndStayAvailableWithoutTheServer() throws {
        continueAfterFailure = false
        let server = try PackageServer()
        server.set("/alerts", feed())
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-sourceServer", "\"\(server.address)\""]
        app.launch()
        app.tapVisibleRow(element("now.tools"))
        tap(element("tool.alerts"))
        XCTAssertTrue(app.reach(element("alerts.allow")))
        XCTAssertTrue(app.reach(element("alerts.none")))
        XCTAssertEqual(server.connections, 0)
        capture("consent")
        tap(element("alerts.allow"))
        XCTAssertTrue(element("alerts.updated").appears(timeout: 15))
        XCTAssertEqual(server.requests.map(\.path), ["/alerts"])
        server.stop()
        capture("list")
        tap(element("alert.test-1"))
        XCTAssertTrue(app.reach(element("alert.headline")))
        XCTAssertTrue(app.reach(element("alert.guide.strong-wind")))
        capture("detail")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(element("alerts.update"))
        XCTAssertTrue(app.reach(element("alerts.error")))
        XCTAssertTrue(app.reach(element("alert.test-1")))
        tap(element("alerts.stop"))
        XCTAssertTrue(app.reach(element("alerts.allow")))
        XCTAssertTrue(app.reach(element("alert.test-1")))
    }

    func testWarningsWithTheLargestText() throws {
        continueAfterFailure = false
        for locale in ["ru-GE", "fi-FI"] {
            let server = try PackageServer()
            server.set("/alerts", feed())
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-sourceServer", "\"\(server.address)\"",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
            app.launch()
            app.tapVisibleRow(element("now.tools"))
            tap(element("tool.alerts"))
            XCTAssertTrue(app.reach(element("alerts.host")))
            capture("large-consent-" + locale)
            tap(element("alerts.allow"))
            XCTAssertTrue(app.reach(element("alerts.updated")))
            capture("large-list-" + locale)
            tap(element("alert.test-1"))
            XCTAssertTrue(app.reach(element("alert.end")))
            capture("large-detail-" + locale)
            XCTAssertTrue(app.reach(element("alert.guide.strong-wind")))
            app.terminate()
        }
    }
}
