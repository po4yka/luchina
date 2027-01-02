import XCTest

@MainActor
final class CalculatorFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func open(_ tool: String, _ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        for id in ["now.tools", "tool.\(tool)"] {
            find(app.buttons[id])
            app.buttons[id].tap()
        }
    }

    private func find(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element, shortDrags: !app.keyboards.firstMatch.exists), "\(element)", file: file, line: line)
    }

    private func item(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func enter(_ values: [(String, String)]) {
        for (id, value) in values {
            find(item(id))
            item(id).tap()
            item(id).typeText(value)
        }
    }

    private func check(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        find(item(id), file: file, line: line)
        let shown = "\(item(id).label) \(item(id).value as? String ?? "")"
        XCTAssertTrue(shown.contains(text), shown, file: file, line: line)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "\(name)-\(id)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testBackpackMovesWater() {
        open("pack", "ru-GE")
        enter([("pack.person.0.weight", "50"), ("pack.item.0.amount", "12")])
        check("pack.load.0", "2")
        check("pack.rest.0", "2")
    }

    func testCookingFuelWithLargeText() {
        open("cookingFuel", "de-DE", large: true)
        enter([("boil.before", "380"), ("boil.after", "340"), ("boil.boils", "4"), ("boil.step", "1"),
               ("boil.empty", "150"), ("boil.spare", "230"), ("boil.perDay", "3")])
        check("boil.count", "29–44")
        check("boil.days", "9–14")
    }

    func testCarFuelInUSUnits() {
        open("carFuel", "en-US")
        enter([("drive.distance", "90"), ("drive.detour", "0"), ("drive.delay", "1"), ("drive.fuel", "6"), ("drive.reserve", "2"), ("drive.consumption", "30")])
        check("drive.verdict", "1.5")
        check("drive.need", "3–5.5")
    }

    func testHeatingAndSearch() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "ru-GE", "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        app.launch()
        find(app.buttons["now.tools"])
        app.buttons["now.tools"].tap()
        let search = app.searchFields.firstMatch
        if !search.appears(timeout: 4) { app.swipeDown() }
        search.tap()
        search.typeText("дрова")
        XCTAssertTrue(app.buttons["tool.heating"].appears(timeout: 4))
        XCTAssertFalse(app.buttons["tool.solar"].exists)
        app.buttons["tool.heating"].tap()
        enter([("heating.before", "60"), ("heating.after", "30"), ("heating.days", "3"), ("heating.now", "120")])
        check("heating.left", "9–12")
    }

    func testWindChill() {
        open("feltTemperature", "pl-PL")
        enter([("felt.air", "-20"), ("felt.wind", "30")])
        find(item("felt.windNote"))
        check("felt.value", "-33")
        check("felt.level", "Wysokie ryzyko")
        find(item("felt.freezing"))
    }

    func testHygieneWaterKeepsDrinkingWaterSeparate() {
        open("hygieneWater", "fr-FR")
        find(item("hygiene.warning"))
        enter([("hygiene.people", "2"), ("hygiene.flush", "6"), ("hygiene.flushes", "3"), ("hygiene.washingStock", "24")])
        check("hygiene.washingDays", "2–6")
        check("hygiene.toiletNeed", "36")
    }

    func testSolarMeasurementWithLargeText() {
        open("solar", "ka-GE", large: true)
        enter([("solar.watts", "100"), ("solar.latitude", "42")])
        find(item("solar.hemisphere"))
        item("solar.hemisphere").tap()
        let north = app.buttons["ჩრდილოეთი"].firstMatch
        XCTAssertTrue(north.appears(timeout: 4))
        north.tap()
        check("solar.energy", "–")
        enter([("solar.capacity", "1000"), ("solar.percent", "20")])
        check("solar.days", "–")
    }

    func testLinkCheckExplainsALinkWithLargeText() {
        open("link", "ru-GE", large: true)
        enter([("link.text", "http://112.gov.ge.pay-fine.com")])
        app.swipeUp()
        check("link.domain", "pay-fine.com")
        check("link.host", "112.gov.ge.pay-fine.com")
        check("link.sign", "112.gov.ge")
        find(item("link.registry"))
        item("link.registry").tap()
        check("registry.domain", "pay-fine.com")
        check("registry.host", "rdap.verisign.com")
        find(item("registry.ask"))
        XCTAssertFalse(item("registry.failed").exists)
    }
}
