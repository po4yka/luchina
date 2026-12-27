import XCTest

/// The plan stays locked in all tests. The network check uses only the server in the test process.
@MainActor
final class ConnectivityFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ arguments: [String]) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateBattery", "60"] + arguments
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func type(_ text: String, in id: String) {
        tap(app.textFields[id])
        app.textFields[id].typeText(text)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testNetworkCheckStartsWithATapAndKeepsTheReport() throws {
        let server = try PackageServer()
        // No request gets an answer, so the next step depends on the report of the user.
        for path in ["/signin", "/one", "/two"] { server.answer(path, "") }
        launch(["-probeServer", "\"\(server.address)\""])
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Communication'")).firstMatch)
        XCTAssertTrue(element("network.check").appears(timeout: 8))
        XCTAssertEqual(server.connections, 0)
        tap(element("network.check"))
        XCTAssertTrue(element("network.result").appears(timeout: 15))
        XCTAssertEqual(Set(server.requests.map(\.path)), ["/signin", "/one", "/two"])
        capture("network")
        tap(element("network.report.calls"))
        let yes = app.buttons["Yes"].firstMatch
        XCTAssertTrue(yes.appears(timeout: 5))
        yes.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Your report: Yes'")).firstMatch.appears(timeout: 5))
        // The next step uses the report immediately.
        let step = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'You reported that calls or SMS work'")).firstMatch
        for _ in 0 ..< 6 where !step.exists { app.swipeDown() }
        XCTAssertTrue(step.appears(timeout: 5))
        capture("report")
    }

    func testEnergyBudgetWithAnExternalBatteryWorksWithALockedPlan() {
        launch([])
        tap(app.buttons["now.energy"])
        XCTAssertTrue(app.reach(element("energy.noTime")))
        XCTAssertTrue(app.reach(element("energy.budget")))
        XCTAssertTrue(element("energy.budget").label.contains("20") || "\(element("energy.budget").value ?? "")".contains("20"), element("energy.budget").debugDescription)
        capture("energy")
        tap(app.buttons["energy.add"])
        type("10000", in: "energy.capacity")
        tap(app.buttons["editor.save"])
        tap(app.buttons["energy.phone"])
        type("5000", in: "energy.capacity")
        tap(app.buttons["editor.save"])
        XCTAssertTrue(app.reach(element("energy.external")))
        capture("external")
        XCTAssertTrue(app.reach(element("energy.contact")))
        capture("contact")
    }
}
