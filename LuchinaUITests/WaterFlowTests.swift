import XCTest

@MainActor final class WaterFlowTests: XCTestCase {
    private func launch(_ locale: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        app.launch()
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        XCTAssertTrue(app.reach(app.buttons["now.tools"]))
        app.buttons["now.tools"].tap()
        XCTAssertTrue(app.reach(app.buttons["tool.water"]))
        app.buttons["tool.water"].tap()
        XCTAssertTrue(element("water.warning", in: app).appears())
        return app
    }

    private func element(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func type(_ text: String, into id: String, in app: XCUIApplication) {
        let field = element(id, in: app)
        XCTAssertTrue(app.reach(field), id)
        field.tap()
        field.typeText(text)
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testLockedBoilingTime() {
        for locale in ["en-001", "ru-RU", "uk-UA", "ka-GE", "de-DE"] {
            let app = launch(locale)
            attach(app, "Water-top-\(locale)")
            XCTAssertTrue(app.reach(element("water.boilInput", in: app)), locale)
            XCTAssertFalse(element("water.boil", in: app).exists)
            for _ in 0 ..< 12 where !element("water.altitude", in: app).isHittable { app.swipeDown() }
            type("1500", into: "water.altitude", in: app)
            XCTAssertTrue(app.reach(element("water.boilDiffers", in: app)), locale)
            attach(app, "Water-boil-\(locale)")
            // The unit tests check that the other countries have no such row.
            if ["ru-RU", "uk-UA"].contains(locale) {
                XCTAssertTrue(app.reach(element("water.national", in: app)), locale)
                attach(app, "Water-national-\(locale)")
            }
            XCTAssertTrue(app.reach(element("water.guide", in: app)), locale)
            app.terminate()
        }
    }

    func testLockedBleachDose() {
        let app = launch("en-001")
        let method = element("water.method", in: app)
        XCTAssertTrue(app.reach(method, shortDrags: true))
        method.tap()
        app.buttons["Household bleach"].firstMatch.tap()
        type("20", into: "water.volume", in: app)
        type("6", into: "water.percent", in: app)
        XCTAssertTrue(app.reach(element("water.bleachInput", in: app)))
        XCTAssertFalse(element("water.drops", in: app).exists)
        let condition = element("water.condition", in: app)
        for _ in 0 ..< 8 where !(condition.exists && condition.isHittable) { app.swipeDown() }
        element("water.condition", in: app).tap()
        app.buttons["Clear"].firstMatch.tap()
        XCTAssertTrue(app.reach(element("water.drops", in: app)))
        attach(app, "Water-dose")
        XCTAssertTrue(app.reach(element("water.wait", in: app)))
        attach(app, "Water-wait")
        let unknown = app.switches["water.percentUnknown"]
        for _ in 0 ..< 12 where !(unknown.exists && unknown.isHittable) { app.swipeDown() }
        // Only the top of the label can be above the keyboard. Reach the switch itself.
        XCTAssertTrue(app.reach(unknown))
        let control = unknown.switches.firstMatch
        if control.exists { control.tap() } else { unknown.flip() }
        XCTAssertTrue(unknown.shows("1"))
        XCTAssertTrue(app.reach(element("water.noDose", in: app)))
        XCTAssertFalse(element("water.drops", in: app).exists)
        attach(app, "Water-unknown")
    }
}
