import XCTest

/// Uses a small map of Andorra la Vella from the test server. The plan stays locked.
@MainActor
final class MapFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private var server: PackageServer?

    override func setUp() async throws { continueAfterFailure = false }

    private func open(_ locale: String, large: Bool = false, sensors: String = "on", images: Bool = false, arguments: [String] = []) throws {
        let server = try PackageServer()
        self.server = server
        func sample(_ name: String, _ type: String) throws -> Data {
            try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: type)))
        }
        server.publish(TestPackage(id: "map.andorra", type: "map", files: ["map.pmtiles": try sample("andorra", "pmtiles"), "places.json": try sample("andorra-places", "json"),
                                                           "routes.tar": try (sample("andorra-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data,
                                                           "addresses.sqlite": try sample("andorra-addresses", "sqlite")],
                                   changes: ["attribution": "© OpenStreetMap contributors", "license": "ODbL-1.0", "published": "2026-12-25", "regions": ["AD"]]))
        if images {
            server.publish(TestPackage(id: "images.andorra", type: "images", files: ["images.pmtiles": try sample("andorra-images", "pmtiles")],
                                       changes: ["attribution": "Contains modified Copernicus Sentinel data 2026", "published": "2026-06-30"]))
        }
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", sensors,
                               "-packageTest", "ui-" + UUID().uuidString.lowercased(),
                               "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\"",
                               // A stopped run can leave the images on.
                               "-mapImages", "NO"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", images ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        app.openTab(3)
        XCTAssertTrue(element("map.empty").waitForExistence(timeout: 8))
        capture("empty-\(locale)")
        // The list creates a row only near the visible part. With large text, the last row is below it.
        XCTAssertTrue(app.reach(app.buttons["private.unlock"]))
        let packages = app.buttons["map.packages"]
        // XCTest reports a row behind the navigation bar as hittable, but the bar gets the tap.
        let bar = app.navigationBars.firstMatch
        for _ in 0 ..< 6 where !packages.exists || packages.frame.minY < bar.frame.maxY { app.swipeDown() }
        tap(packages)
        tap(app.buttons["packages.check"])
        if images {
            tap(app.buttons["package.images.andorra"])
            tap(app.buttons["package.download"])
        }
        tap(app.buttons["package.map.andorra"])
        tap(app.buttons["package.download"])
        // The map opens in the tab as soon as the package is installed.
        XCTAssertTrue(app.buttons["map.places"].waitForExistence(timeout: 30) || back(), app.debugDescription)
        XCTAssertTrue(element("map.drawn").waitForExistence(timeout: 30), app.debugDescription)
        if images {
            // With large text, the switch is in the options.
            if large { tap(app.buttons["map.options"]) }
            XCTAssertTrue(app.reach(large ? app.switches["map.options.images"] : app.buttons["map.images"]), app.debugDescription)
            if large { app.navigationBars.buttons.element(boundBy: 0).tap() }
        }
        // The next steps have no server.
        server.stop()
    }

    private func back() -> Bool {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        return app.buttons["map.places"].waitForExistence(timeout: 10)
    }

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

    private func checkImages(_ locale: String, large: Bool = false) throws {
        try open(locale, large: large, images: true)
        XCTAssertFalse(element("map.images.attribution").exists)
        toggleImages(large)
        // The source and the date of the images are always visible with the images.
        let text = element("map.images.attribution")
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        XCTAssertTrue(text.label.contains("Copernicus") && text.label.contains("2026"), text.label)
        XCTAssertFalse(element("map.notice").exists)
        capture("images-\(locale)")
        if large {
            tap(app.buttons["map.places"])
            tap(app.buttons["places.hospital"])
            tap(app.buttons["place.w194554955"])
            tap(app.buttons["place.route"])
            tap(app.buttons["route.show"])
            XCTAssertTrue(app.buttons["map.route"].waitForExistence(timeout: 8))
            capture("images-route-\(locale)")
            // The two texts and the route leave space for the map and its buttons.
            XCTAssertGreaterThanOrEqual(app.buttons["map.zoomIn"].frame.minY, app.navigationBars.firstMatch.frame.maxY)
            XCTAssertLessThanOrEqual(app.buttons["map.zoomOut"].frame.maxY, app.buttons["map.route"].frame.minY)
        }
        toggleImages(large)
        XCTAssertTrue(text.waitForNonExistence(timeout: 5))
    }

    private func toggleImages(_ large: Bool) {
        guard large else { return tap(app.buttons["map.images"]) }
        tap(app.buttons["map.options"])
        let toggle = app.switches["map.options.images"]
        XCTAssertTrue(app.reach(toggle))
        // The row is a switch that contains the switch itself.
        (toggle.switches.firstMatch.exists ? toggle.switches.firstMatch : toggle).flip()
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func testShowsSatelliteImages() throws { try checkImages("en-001") }
    func testShowsSatelliteImagesInRussianWithLargeText() throws { try checkImages("ru-RU", large: true) }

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

    /// The synthetic position goes to the east and comes back.
    func testFindsAnAddressAndStartsTheGuidance() throws {
        try open("ru-GE", sensors: "walk")
        tap(app.buttons["map.places"])
        let field = app.searchFields.firstMatch
        tap(field)
        field.typeText("Carlemany")
        let street = app.buttons["address.14"]
        XCTAssertTrue(app.reach(street), app.debugDescription)
        XCTAssertTrue(street.label.contains("Avinguda Carlemany"), street.label)
        capture("address-search-ru")
        tap(street)
        XCTAssertTrue(element("address.note").waitForExistence(timeout: 8))
        capture("address-street-ru")
        tap(app.buttons["address.show"])
        XCTAssertTrue(app.buttons["map.places"].waitForExistence(timeout: 8))
        capture("address-map-ru")
        tap(app.buttons["map.locate"])
        tap(app.buttons["map.places"])
        tap(app.buttons["places.hospital"])
        tap(app.buttons["place.w194554955"])
        tap(app.buttons["place.route"])
        tap(app.buttons["route.start"])
        XCTAssertTrue(element("guidance.next").waitForExistence(timeout: 8), app.debugDescription)
        // The first position can come some seconds later.
        sleep(4)
        capture("guidance-ru")
        tap(element("guidance.next"))
        XCTAssertTrue(app.navigationBars["Шаги"].waitForExistence(timeout: 8))
        capture("guidance-steps-ru")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["guidance.end"])
        XCTAssertTrue(element("guidance.next").waitForNonExistence(timeout: 8))
    }

    func testRecordsATrackAndGoesBack() throws { try recordTrack("en-001") }
    func testRecordsATrackInGermanWithLargeText() throws { try recordTrack("de-DE", large: true) }

    private func recordTrack(_ locale: String, large: Bool = false) throws {
        try open(locale, large: large, sensors: "walk")
        tap(app.buttons["map.tracks"])
        // A track is a part of the plan.
        capture("tracks-locked-\(locale)")
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(element("track.none").waitForExistence(timeout: 8) || app.buttons["track.record"].exists, app.debugDescription)
        capture("tracks-\(locale)")
        tap(app.buttons["track.record"])
        XCTAssertTrue(app.reach(app.buttons["track.stop"]))
        sleep(12)
        capture("track-recording-\(locale)")
        tap(app.buttons["track.back"])
        XCTAssertTrue(element("back.state").waitForExistence(timeout: 8), app.debugDescription)
        sleep(3)
        capture("track-back-\(locale)")
        tap(app.buttons["back.end"])
        tap(app.buttons["map.tracks"])
        tap(app.buttons["track.saved"])
        XCTAssertTrue(element("track.distance").waitForExistence(timeout: 8))
        capture("track-\(locale)")
        tap(app.buttons["track.delete"])
        tap(app.buttons["track.confirmDelete"].firstMatch)
        XCTAssertTrue(app.buttons["track.saved"].waitForNonExistence(timeout: 8))
    }

    /// Unlocks the plan and adds a synthetic meeting point in the saved area.
    private func addMeetingPoint(_ name: String) {
        tap(app.buttons["map.options"])
        tap(app.buttons["map.points"])
        tap(app.buttons["private.unlock"])
        tap(app.buttons["Add point"])
        for (field, text) in [("point.name", name), ("Latitude", "42.5086"), ("Longitude", "1.5394")] {
            // The title above a field has the same text.
            let fields = app.textFields[field].exists ? app.textFields : app.textViews
            let entry = fields[field].firstMatch
            tap(entry)
            entry.typeText(text)
            guard field == "Latitude" else { continue }
            // On a small screen, the keyboard covers the last field. A swipe from the middle of the screen starts on the keyboard.
            _ = app.keyboards.firstMatch.waitForExistence(timeout: 4)
            for _ in 0 ..< 4 where !fields["Longitude"].firstMatch.isHittable {
                app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.42)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.22)))
            }
        }
        tap(app.buttons["editor.save"])
        XCTAssertTrue(app.buttons["point.row"].waitForExistence(timeout: 8))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(element("map.points").waitForExistence(timeout: 8))
        XCTAssertTrue(back())
    }

    /// The rhythm of a guide above the route hides the plan, and the end of the guide locks it.
    func testARouteToAMeetingPointClosesAfterALock() throws {
        try open("en-001")
        addMeetingPoint("Test square")
        tap(app.buttons["map.locate"])
        for start in ["places", "map"] {
            if start == "map" {
                // The lock closed the plan.
                tap(app.buttons["map.options"])
                tap(app.buttons["map.points"])
                tap(app.buttons["private.unlock"])
                XCTAssertTrue(app.buttons["point.row"].waitForExistence(timeout: 8))
                app.navigationBars.buttons.element(boundBy: 0).tap()
                XCTAssertTrue(element("map.points").waitForExistence(timeout: 8))
                XCTAssertTrue(back())
            }
            tap(app.buttons["map.places"])
            tap(app.buttons["Test square"])
            XCTAssertTrue(element("route.found").waitForExistence(timeout: 15), app.debugDescription)
            if start == "map" {
                tap(app.buttons["route.show"])
                tap(app.buttons["map.route"])
                XCTAssertTrue(element("route.found").waitForExistence(timeout: 8))
            }
            capture("private-route-\(start)")
            app.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.last(where: \.isHittable)?.tap()
            tap(app.buttons["guide.cpr-adult"].firstMatch)
            let rhythm = app.buttons["guide.rhythm"]
            for _ in 0 ..< 8 where !rhythm.waitForExistence(timeout: 1) { app.buttons["guide.next"].tap() }
            tap(rhythm)
            // The guide must stay open while the rhythm runs.
            XCTAssertFalse(app.buttons["Stop the rhythm"].waitForNonExistence(timeout: 3), start)
            // Wait for the end of the animation. Without the wait, a second tap closes Urgent.
            for _ in 0 ..< 3 where !app.buttons["public.close"].appears(timeout: 2) { app.navigationBars.buttons.firstMatch.tap() }
            app.buttons["public.close"].tap()
            XCTAssertTrue(app.buttons["public.close"].waitForNonExistence(timeout: 8))
            _ = app.navigationBars["Test square"].waitForNonExistence(timeout: 5)
            capture("private-route-locked-\(start)")
            XCTAssertFalse(app.navigationBars["Test square"].exists, start)
            XCTAssertFalse(element("route.found").exists, start)
            XCTAssertFalse(app.buttons["map.route"].exists, start)
            // The places stay available.
            tap(app.buttons["map.places"])
            XCTAssertTrue(app.buttons["places.hospital"].waitForExistence(timeout: 8))
            XCTAssertFalse(app.buttons["Test square"].exists)
            tap(app.buttons["places.close"])
        }
    }

    /// The position of the sensor simulation is synthetic and inside the sample map.
    func testAFamilyPositionOpensOnTheMapAndGoesAwayAfterALock() throws {
        try open("en-001", arguments: ["-trustedPeer"])
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["family.members"])
        tap(app.buttons["member.row"].firstMatch)
        let consent = app.switches["member.location"].firstMatch
        XCTAssertTrue(app.reach(consent))
        consent.switches.firstMatch.tap()
        tap(app.buttons["editor.save"])
        XCTAssertTrue(app.buttons["editor.save"].waitForNonExistence(timeout: 8))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["family.addStatus"])
        tap(app.buttons["I’m OK"])
        tap(app.buttons["status.location"])
        XCTAssertTrue(element("location.coordinates").waitForExistence(timeout: 8))
        tap(app.buttons["editor.save"])
        XCTAssertTrue(app.buttons["editor.save"].waitForNonExistence(timeout: 8))
        if app.buttons["sheet.close"].waitForExistence(timeout: 3) { app.buttons["sheet.close"].tap() }
        tap(app.buttons["family.update"].firstMatch)
        tap(app.buttons["location.map"])
        let mark = app.buttons["map.mark"]
        XCTAssertTrue(mark.waitForExistence(timeout: 15), app.debugDescription)
        // The mark has the time, so the position does not look current later.
        XCTAssertTrue(mark.label.contains(" · "), mark.label)
        XCTAssertTrue(element("map.drawn").waitForExistence(timeout: 30))
        XCTAssertFalse(element("map.notice").exists)
        capture("family-position")
        app.openTab(1)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["Lock"])
        app.openTab(3)
        XCTAssertTrue(app.buttons["map.places"].waitForExistence(timeout: 15))
        XCTAssertFalse(mark.exists)
        capture("family-position-locked")
    }

    /// The system makes a picture of the app for the app switcher.
    func testTheAppSwitcherDoesNotShowAMeetingPoint() throws {
        try open("en-001")
        addMeetingPoint("Test square")
        tap(app.buttons["map.places"])
        XCTAssertTrue(app.buttons["Test square"].waitForExistence(timeout: 8))
        let bottom = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.999))
        bottom.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.55)), withVelocity: .slow, thenHoldForDuration: 1)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "app-switcher"
        shot.lifetime = .keepAlways
        add(shot)
        // One cover is above the tabs, but a sheet hides it. The other cover is in the sheet.
        XCTAssertTrue(app.images.matching(identifier: "Luchina is locked").element(boundBy: 1).waitForExistence(timeout: 4), app.debugDescription)
    }
}
