import XCTest

@MainActor
final class TravelFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func row(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func open(_ locale: String, large: Bool) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        app.tapVisibleRow(row("now.tools"))
        XCTAssertTrue(app.reach(row("tool.travel")))
        app.tapVisibleRow(row("tool.travel"))
        app.tapVisibleRow(row("travel.GE"))
        XCTAssertTrue(row("travel.source").waitForExistence(timeout: 30))
        capture("Georgia-" + locale)
        app.tapVisibleRow(row("travel.checkLocal"))
        XCTAssertTrue(app.reach(row("travel.checkLocal"), shortDrags: true))
        XCTAssertTrue(app.reach(row("travel.catalog"), shortDrags: true))
        XCTAssertFalse(row("travel.download").exists)
        capture("Offline-" + locale)
    }

    func testTranslatorKits() {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", "ru-GE", "-isolatedInventoryTests", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        app.launch()
        app.tapVisibleRow(row("now.tools"))
        XCTAssertTrue(app.reach(row("tool.travel")))
        app.tapVisibleRow(row("tool.travel"))
        app.tapVisibleRow(row("travel.GE"))
        app.tapVisibleRow(row("travel.translators"))
        app.tapVisibleRow(row("translation.kit.maximum"))
        capture("Translators-GE")
        XCTAssertTrue(app.reach(row("kit.translation.madlad"), shortDrags: true))
        capture("MADLAD-GE")
    }

    func testGeorgiaFromAnotherCountry() { open("en-AM", large: false) }
    func testGeorgiaInLargeText() { open("ru-GE", large: true) }
}
