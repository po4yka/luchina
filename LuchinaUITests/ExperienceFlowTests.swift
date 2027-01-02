import notify
import XCTest

@MainActor
final class ExperienceFlowTests: XCTestCase {
    private let app = XCUIApplication()

    func testASystemRequestLocksThePlanAndClosesSettings() throws {
        launch("en-GE", arguments: ["-simulateLight"])
        app.tabBars.buttons["Supplies"].tap()
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        app.tabBars.buttons["Now"].tap()
        app.navigationBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].appears())
        request("light")
        XCTAssertTrue(app.alerts.buttons["Cancel"].appears(timeout: 12))
        capture("Question above Settings")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].isHittable)
        request("light")
        tap(app.alerts.buttons["Close and open"])
        XCTAssertTrue(app.switches["light.steady"].firstMatch.appears(timeout: 12))
        capture("System light")
        request("urgent")
        XCTAssertTrue(app.buttons["public.close"].appears(timeout: 12))
        XCTAssertFalse(app.switches["light.steady"].firstMatch.exists)
        tap(app.buttons["guide.cpr-adult"].firstMatch)
        for _ in 0 ..< 12 where !app.buttons["guide.rhythm"].exists { app.buttons["guide.next"].tap() }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].appears(timeout: 4))
        request("urgent")
        XCTAssertFalse(app.alerts.firstMatch.appears(timeout: 2))
        request("compass")
        XCTAssertTrue(app.alerts.buttons["Cancel"].appears(timeout: 12))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Stop the rhythm"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        app.tabBars.buttons["Supplies"].tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())

        launch("setup", arguments: ["-simulateLight"])
        XCTAssertTrue(app.buttons["setup.continue"].appears(timeout: 12))
        app.open(try XCTUnwrap(URL(string: "luchina-function:/light")))
        XCTAssertTrue(app.switches["light.steady"].firstMatch.appears(timeout: 12))
        app.buttons["function.close"].tap()
        XCTAssertTrue(app.buttons["setup.continue"].appears())
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(app.buttons["public.close"].appears())
        request("light")
        tap(app.alerts.buttons["Close and open"])
        XCTAssertTrue(app.switches["light.steady"].firstMatch.appears(timeout: 12))
        XCTAssertFalse(app.buttons["public.close"].exists)
        app.buttons["function.close"].tap()
        XCTAssertTrue(app.buttons["setup.continue"].appears())
        request("water")
        XCTAssertTrue(app.staticTexts["No saved map"].appears(timeout: 12))
    }

    func testTheFridgeTimerFollowsTheDoor() {
        launch("en-GE")
        request("fridge")
        let start = app.buttons["fridge.start"]
        let clear = app.buttons["fridge.clear"]
        XCTAssertTrue(app.descendants(matching: .any)["fridge.warning"].firstMatch.appears(timeout: 12))
        if !start.exists { clearFridge() }
        XCTAssertTrue(app.reach(start))
        start.tap()
        XCTAssertFalse(app.buttons["timer.show"].exists)
        select("Stayed closed")
        XCTAssertTrue(app.reach(app.buttons["timer.show"]))
        app.buttons["timer.show"].tap()
        let shown = app.descendants(matching: .any)["timer.shown"].firstMatch
        XCTAssertTrue(shown.appears())

        app.terminate()
        launch("en-GE")
        request("fridge")
        XCTAssertTrue(app.descendants(matching: .any)["fridge.warning"].firstMatch.appears(timeout: 12))
        XCTAssertTrue(app.reach(shown))
        scrollUp(to: app.buttons["fridge.door"].firstMatch)
        select("Was opened")
        XCTAssertTrue(shown.disappears())
        XCTAssertFalse(app.buttons["timer.show"].exists)
        XCTAssertTrue(app.reach(clear))
        clearFridge()
        app.buttons["function.close"].tap()

        request("departure")
        XCTAssertTrue(app.descendants(matching: .any)["departure.warning"].firstMatch.appears(timeout: 12))
    }

    private func select(_ answer: String) {
        XCTAssertTrue(app.reach(app.buttons["fridge.door"].firstMatch))
        app.buttons["fridge.door"].firstMatch.tap()
        XCTAssertTrue(app.buttons[answer].firstMatch.appears())
        app.buttons[answer].firstMatch.tap()
    }

    private func clearFridge() {
        XCTAssertTrue(app.reach(app.buttons["fridge.clear"]))
        app.buttons["fridge.clear"].tap()
        XCTAssertTrue(app.buttons["fridge.clear.confirm"].firstMatch.appears())
        app.buttons["fridge.clear.confirm"].firstMatch.tap()
        XCTAssertTrue(app.buttons["fridge.clear"].disappears())
        scrollUp(to: app.buttons["fridge.start"])
        XCTAssertTrue(app.buttons["fridge.start"].appears())
    }

    private func scrollUp(to element: XCUIElement) {
        for _ in 0 ..< 6 where !(element.exists && element.isHittable) { app.swipeDown() }
    }

    func testUrgentRequestAfterTheBackgroundHasNoQuestion() {
        launch("en-GE")
        app.navigationBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].appears())
        app.sendToBackground()
        app.activate()
        request("urgent")
        XCTAssertTrue(app.buttons["public.close"].appears(timeout: 12))
        XCTAssertFalse(app.alerts.firstMatch.exists || app.navigationBars["Settings"].exists)

        app.openBurnsFromUrgent()
        app.buttons["guide.next"].tap()
        XCTAssertTrue(app.secondStep.appears())
        app.sendToBackground()
        request("urgent")
        app.activate()
        XCTAssertTrue(app.navigationBars["Urgent"].appears(timeout: 12))
        XCTAssertFalse(app.alerts.firstMatch.exists || app.secondStep.exists)
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.secondStep.appears(timeout: 8))
    }

    func testASystemRequestClosesARecordFromTheSearch() throws {
        launch("en-001", arguments: ["-trustedPeer", "-simulateLight"])
        app.tabBars.buttons["Family"].tap()
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        app.tabBars.buttons["Guides"].tap()
        tap(app.searchFields.firstMatch)
        app.searchFields.firstMatch.typeText("ben\n")
        tap(any("search.plan"))
        XCTAssertTrue(app.buttons["search.close"].appears())
        tap(app.buttons["public.urgent"].firstMatch)
        XCTAssertTrue(app.buttons["public.close"].appears())
        request("light")
        tap(app.alerts.buttons["Close and open"])
        let light = app.switches["light.steady"].firstMatch
        XCTAssertTrue(light.appears(timeout: 12) && light.becomesHittable(timeout: 6))
        capture("Light above the search")
        app.buttons["function.close"].tap()
        XCTAssertTrue(app.tabBars.firstMatch.becomesHittable(timeout: 6))
        XCTAssertFalse(app.buttons["search.close"].exists || app.buttons["public.close"].exists)
        app.tabBars.buttons["Guides"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.appears())
        XCTAssertFalse((field.value as? String ?? "").contains("ben"))
        XCTAssertFalse(any("search.plan").exists)
        capture("Search after the request")
    }

    func testASystemRequestOpensAGuide() {
        launch("en-GE")
        requestGuide("cpr-adult")
        for _ in 0 ..< 12 where !app.buttons["guide.rhythm"].exists { tap(app.buttons["guide.next"]) }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].appears(timeout: 4))
        requestGuide("cpr-adult")
        XCTAssertFalse(app.alerts.firstMatch.appears(timeout: 2))
        XCTAssertTrue(app.buttons["Stop the rhythm"].exists)
        requestGuide("burns")
        XCTAssertTrue(app.alerts["Burns and scalds"].appears(timeout: 12))
        capture("Question before another guide")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Stop the rhythm"].exists)
        requestGuide("burns")
        tap(app.alerts.buttons["Close and open"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].disappears())
        XCTAssertTrue(app.buttons["guide.next"].appears(timeout: 12))
        capture("Guide from a system request")
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        XCTAssertTrue(app.tabBars.buttons["Now"].isHittable)
    }

    private func requestGuide(_ id: String) { notify_post("luchina.guide." + id) }

    private func launch(_ locale: String, large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func request(_ function: String) { notify_post("luchina.function." + function) }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testTourKeepsUrgentAndSkipOnEachStep() {
        launch("ru-GE", large: true, arguments: ["-showTour"])
        XCTAssertTrue(any("tour.title").appears(timeout: 12))
        tap(app.buttons["public.urgent"].firstMatch)
        XCTAssertTrue(app.buttons["public.close"].appears())
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        var steps = 1
        while app.buttons["tour.next"].exists, steps < 10 {
            XCTAssertTrue(app.buttons["tour.skip"].isHittable && app.buttons["public.urgent"].firstMatch.isHittable, "\(steps)")
            capture("Tour-\(steps)")
            app.swipeUp()
            app.buttons["tour.next"].tap()
            XCTAssertGreaterThan(any("tour.title").frame.minY, app.buttons["public.urgent"].firstMatch.frame.maxY)
            steps += 1
        }
        XCTAssertGreaterThanOrEqual(steps, 5)
        app.buttons["tour.setup"].tap()
        XCTAssertTrue(any("prepare.household").appears())
        capture("Preparation")
        back()
        app.buttons["Настройки"].firstMatch.tap()
        tap(any("settings.tour"))
        XCTAssertTrue(app.buttons["tour.skip"].appears())
        app.buttons["tour.skip"].tap()
        XCTAssertTrue(any("settings.tour").appears())
    }

    func testSatelliteScreenWorksWithALockedPlan() {
        launch(#"v2:{"homeRegion":"GE","language":"en","region":"GE","travelRegions":["US"]}"#)
        tap(any("now.readiness"))
        XCTAssertTrue(app.reach(app.buttons["readiness.unlock"].firstMatch))
        tap(any("readiness.satellite"))
        XCTAssertTrue(any("satellite.GE.sos").appears())
        XCTAssertTrue(any("satellite.GE.sos").label.contains("Not in the list of Apple"))
        capture("Satellite-GE")
        XCTAssertTrue(app.reach(any("satellite.US.messages")))
        XCTAssertTrue(any("satellite.US.messages").label.contains("In the list of Apple"))
        let step = app.switches["satellite.step.update"].firstMatch
        XCTAssertTrue(app.reach(step))
        step.switches.firstMatch.tap()
        XCTAssertEqual(step.value as? String, "1")
        capture("Satellite-steps")
        back()
        tap(any("readiness.satellite"))
        XCTAssertTrue(app.reach(step))
        XCTAssertEqual(step.value as? String, "1")
        XCTAssertTrue(app.buttons["public.urgent"].firstMatch.isHittable)
    }

    func testSatelliteScreenWithLargeText() {
        launch("ru-DE", large: true)
        tap(any("now.readiness"))
        tap(any("readiness.satellite"))
        capture("Satellite-large")
        for page in 1 ... 20 where !any("satellite.source").isHittable {
            app.swipeUp()
            capture("Satellite-large-\(page)")
        }
        XCTAssertTrue(any("satellite.source").isHittable)
        XCTAssertTrue(app.buttons["public.urgent"].firstMatch.isHittable)
    }

    func testOutageLinksAndVehicleChoice() {
        launch("en-GE")
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        tap(app.buttons["now.mode"])
        tap(app.buttons["Power outage"])
        tap(any("now.guide.power-line-down"))
        tap(any("guide.choice.6"))
        XCTAssertTrue(any("guide.instruction").label.contains("safely drive clear"))
        capture("Inside the vehicle")
        tap(any("guide.choice.8"))
        XCTAssertTrue(any("guide.instruction").label.contains("Get out only if"))
        back()
        tap(any("now.guide.power-cut"))
        tap(any("guide.link.medical-devices-without-power"))
        XCTAssertTrue(any("guide.instruction").label.contains("life depends"))
        back()
        XCTAssertTrue(any("guide.link.medical-devices-without-power").appears())
    }

    func testLockedOutagePlanner() {
        let languages = [
            ("en-GE", "Power outage"), ("ru-GE", "Нет электричества"), ("ru-KZ", "Нет электричества"),
            ("de-DE", "Stromausfall"), ("fr-FR", "Coupure de courant"), ("es-ES", "Apagón"),
            ("it-IT", "Blackout"), ("pl-PL", "Brak prądu"), ("uk-UA", "Без світла"), ("ka-GE", "უშუქობა"),
        ]
        for (locale, title) in languages {
            launch(locale, large: locale != "en-GE")
            XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
            tap(app.buttons["now.mode"])
            tap(app.buttons[title])
            tap(any("outage.planner"))
            XCTAssertTrue(app.reach(any("outage.temporary")), locale)
            XCTAssertTrue(app.reach(any("outage.unknown")), locale)
            XCTAssertFalse(any("outage.save").exists)
            capture("Outage-" + locale)
            let reserve = app.textFields["outage.reserve"]
            for _ in 0 ..< 12 {
                if reserve.exists, reserve.isHittable, reserve.frame.midY < app.frame.height * 0.8 { break }
                app.dragUp()
            }
            XCTAssertTrue(reserve.exists && reserve.isHittable, locale)
            XCTAssertFalse(reserve.label.isEmpty, locale)
            capture("Reserve-" + locale)
            app.terminate()
        }
    }

    func testLockedModeAndSimpleView() {
        launch("en-GE")
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        app.buttons["now.declineNext"].tap()
        XCTAssertTrue(app.buttons["now.next"].disappears())
        app.buttons["now.mode"].tap()
        tap(app.buttons["Evacuation"])
        XCTAssertTrue(app.buttons["now.next"].appears())
        XCTAssertTrue(app.reach(app.buttons["now.unlock"]))
        XCTAssertTrue(app.reach(any("now.guide.leave-now")))
        capture("Evacuation-locked")
        for id in ["now.gathering", "now.route", "now.documents", "now.member"] { XCTAssertFalse(any(id).exists, id) }
        tap(app.buttons["now.simple"])
        XCTAssertTrue(any("simple.call").appears())
        capture("Simple")
        any("simple.point").tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        app.buttons["private.unlock"].tap()
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        tap(app.buttons["public.urgent"].firstMatch)
        tap(app.buttons["guide.cpr-adult"])
        for _ in 0 ..< 12 where !app.buttons["guide.rhythm"].exists { app.buttons["guide.next"].tap() }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["Stop the rhythm"].appears(timeout: 4))
        back()
        XCTAssertTrue(app.buttons["public.close"].appears())
        XCTAssertTrue(app.buttons["public.close"].stays(for: 3))
        capture("Urgent-after-rhythm")
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        back()
        tap(any("simple.urgent"))
        XCTAssertTrue(app.navigationBars["Urgent"].appears())
        tap(app.buttons["guide.cpr-adult"])
        for _ in 0 ..< 12 where !app.buttons["guide.rhythm"].exists { app.buttons["guide.next"].tap() }
        tap(app.buttons["guide.rhythm"])
        XCTAssertTrue(app.buttons["guide.rhythm"].wait(for: \.label, toEqual: "Stop the rhythm", timeout: 4))
        capture("Simple-rhythm")
        tap(app.buttons["guide.rhythm"])
        back()
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["public.close"].disappears())
        tap(any("simple.off"))
        XCTAssertTrue(any("simple.off").disappears())
        scrollUp(to: app.buttons["now.mode"])
        tap(app.buttons["now.mode"])
        XCTAssertTrue(app.buttons["Evacuation"].appears())
    }

    func testMapFunctionsOpenFromNow() throws {
        let server = try PackageServer()
        func sample(_ name: String, _ type: String) throws -> Data {
            try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: type)))
        }
        server.publish(TestPackage(id: "map.andorra", type: "map", files: ["map.pmtiles": try sample("andorra", "pmtiles"), "places.json": try sample("andorra-places", "json")],
                                   changes: ["attribution": "© OpenStreetMap contributors", "license": "ODbL-1.0", "published": "2026-12-25", "regions": ["AD"]]))
        let arguments = ["-packageTest", "ui-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""]
        launch("de-DE", arguments: arguments)
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        XCTAssertFalse(app.buttons["shortcut.water"].exists)
        app.tabBars.buttons.element(boundBy: 3).tap()
        for id in ["map.packages", "packages.check", "package.map.andorra", "package.download"] { tap(app.buttons[id]) }
        if !app.buttons["map.places"].appears(timeout: 30) { back() }
        XCTAssertTrue(app.buttons["map.places"].appears())
        server.stop()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        tap(app.buttons["shortcut.hospital"])
        tap(app.buttons["place.w194554955"])
        capture("Hospital-from-Now")
        tap(app.buttons["place.show"])
        XCTAssertTrue(any("map.drawn").appears(timeout: 30))
        capture("Hospital-on-map")
        tap(app.buttons["map.options"])
        XCTAssertTrue(app.buttons["map.points"].appears())
        app.tabBars.buttons.element(boundBy: 0).tap()
        tap(app.buttons["shortcut.water"])
        XCTAssertTrue(any("places.water.warning").appears())
        app.buttons["places.close"].tap()
        XCTAssertTrue(app.buttons["map.places"].appears() && !app.buttons["map.points"].exists)
    }
}
