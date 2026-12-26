import XCTest

/// Uses a small map of Andorra la Vella from the test server. The plan stays locked.
@MainActor
final class MapFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private var server: PackageServer?

    override func setUp() async throws { continueAfterFailure = false }

    private func open(_ locale: String, large: Bool = false, sensors: String = "on") throws {
        let server = try PackageServer()
        self.server = server
        func sample(_ name: String, _ type: String) throws -> Data {
            try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: type)))
        }
        server.publish(TestPackage(id: "map.andorra", files: ["map.pmtiles": try sample("andorra", "pmtiles"), "places.json": try sample("andorra-places", "json"),
                                                           "routes.tar": try (sample("andorra-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data],
                                   changes: ["attribution": "© OpenStreetMap contributors", "license": "ODbL-1.0", "published": "2026-12-25", "regions": ["AD"]]))
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", sensors,
                               "-packageTest", "ui-" + UUID().uuidString.lowercased(),
                               "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.tabBars.buttons.element(boundBy: 3))
        XCTAssertTrue(element("map.empty").waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["private.unlock"].exists)
        capture("empty-\(locale)")
        tap(app.buttons["map.packages"])
        tap(app.buttons["packages.check"])
        tap(app.buttons["package.map.andorra"])
        tap(app.buttons["package.download"])
        // The map opens in the tab as soon as the package is installed.
        XCTAssertTrue(app.buttons["map.places"].waitForExistence(timeout: 30) || back(), app.debugDescription)
        XCTAssertTrue(element("map.drawn").waitForExistence(timeout: 30), app.debugDescription)
        // The next steps have no server.
        server.stop()
    }

    private func back() -> Bool {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        return app.buttons["map.places"].waitForExistence(timeout: 10)
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: 4) || !element.isHittable {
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

    func testFindsTheNearestHospitalWithALockedPlan() throws {
        try open("en-001")
        XCTAssertTrue(element("map.attribution").label.contains("OpenStreetMap"))
        XCTAssertTrue(element("map.attribution").label.contains("2026"))
        capture("map")
        // The distances start from the middle of the saved area, which is 3 km wide.
        tap(app.buttons["map.places"])
        let nearest = app.buttons["places.hospital"]
        XCTAssertTrue(nearest.waitForExistence(timeout: 8))
        XCTAssertNotNil(nearest.label.firstMatch(of: /\b([0-9]{1,3} m|[01]\.[0-9]+ km)/), nearest.label)
        tap(app.buttons["places.close"])
        tap(app.buttons["map.zoomIn"])
        tap(app.buttons["map.locate"])
        tap(app.buttons["map.places"])
        XCTAssertTrue(element("places.origin").label.contains("±12"))
        tap(app.buttons["places.close"])
        XCTAssertFalse(element("map.notice").exists)
        capture("position")
        tap(app.buttons["map.places"])
        tap(app.buttons["places.hospital"])
        let hospital = app.buttons["place.w194554955"]
        XCTAssertTrue(hospital.waitForExistence(timeout: 8))
        XCTAssertTrue(hospital.label.contains("Hospital of Our Lady of Meritxell"), hospital.label)
        XCTAssertNotNil(hospital.label.firstMatch(of: /[0-9.]+ (km|m)/), hospital.label)
        capture("hospitals")
        tap(hospital)
        XCTAssertTrue(element("places.origin").waitForExistence(timeout: 8))
        capture("hospital")
        tap(app.buttons["place.show"])
        XCTAssertTrue(app.buttons["map.places"].waitForExistence(timeout: 8))
        XCTAssertTrue(element("map.drawn").exists)
        capture("hospital-on-map")
    }

    func testWaterHasAWarningInRussianWithLargeText() throws {
        try open("ru-GE", large: true, sensors: "denied")
        capture("map-ru")
        tap(app.buttons["map.places"])
        tap(app.buttons["places.locate"])
        XCTAssertTrue(element("places.denied").waitForExistence(timeout: 8))
        tap(app.buttons["places.water"])
        XCTAssertTrue(element("places.water.warning").waitForExistence(timeout: 8))
        capture("water-ru")
    }

    func testSearchAndMeetingPointsInGeorgian() throws {
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        try open("ka-GE")
        capture("map-dark-ka")
        tap(app.buttons["map.places"])
        let field = app.searchFields.firstMatch
        tap(field)
        field.typeText("Meritxell")
        XCTAssertTrue(app.buttons["place.w194554955"].waitForExistence(timeout: 8))
        capture("search-ka")
        field.typeText("zzz")
        XCTAssertTrue(element("places.none").waitForExistence(timeout: 8))
        // The first button ends the search.
        if !app.buttons["places.close"].exists { tap(app.buttons["Close"].firstMatch) }
        tap(app.buttons["places.close"])
        tap(app.buttons["map.options"])
        tap(app.buttons["map.points"])
        // The meeting points are a part of the locked plan.
        XCTAssertTrue(app.buttons["private.unlock"].waitForExistence(timeout: 8))
        capture("points-locked-ka")
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].waitForNonExistence(timeout: 8))
    }

    func testFindsARouteOnFootAndByCar() throws {
        try open("de-CH")
        tap(app.buttons["map.locate"])
        tap(app.buttons["map.places"])
        tap(app.buttons["places.hospital"])
        tap(app.buttons["place.w194554955"])
        tap(app.buttons["place.route"])
        XCTAssertTrue(element("route.found").waitForExistence(timeout: 15), app.debugDescription)
        let walk = element("route.found").label
        XCTAssertTrue(element("route.warning").exists)
        capture("route-walk-de")
        app.segmentedControls["route.mode"].buttons.element(boundBy: 1).tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label != %@", walk), object: element("route.found"))
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 15), .completed)
        capture("route-drive-de")
        tap(app.buttons["route.show"])
        XCTAssertTrue(app.buttons["map.route"].waitForExistence(timeout: 8))
        capture("route-map-de")
        tap(app.buttons["map.route.remove"])
        XCTAssertTrue(app.buttons["map.route"].waitForNonExistence(timeout: 8))
    }
}
