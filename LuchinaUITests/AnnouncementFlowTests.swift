import XCTest

@MainActor
final class AnnouncementFlowTests: XCTestCase {
    func testAnnouncementsWhileLocked() {
        continueAfterFailure = false
        let app = XCUIApplication()
        for locale in ["ru-GE", "en-001", "ru-KZ"] {
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
            if locale == "ru-KZ" { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
            app.launch()
            for id in ["now.tools", "tool.announcements"] {
                XCTAssertTrue(app.reach(app.buttons[id]), id)
                app.buttons[id].tap()
            }
            XCTAssertTrue(app.reach(app.buttons["announcement.record"]))
            XCTAssertTrue(app.reach(app.buttons["announcement.import"]))
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = locale
            screenshot.lifetime = .keepAlways
            add(screenshot)
            XCTAssertTrue(app.reach(app.buttons["speech.download"]))
            app.terminate()
        }
    }
}
