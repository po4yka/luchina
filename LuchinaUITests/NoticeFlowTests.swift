import XCTest

@MainActor
final class NoticeFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private static let notice = "WATER SUPPLY NOTICE|There is no water on 14 January 2027 from 08:00 to 18:00.|Water point: Lincoln School, 25 Main Street|Information: 555-0142"

    private func open(_ locale: String, photo: String?, _ arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + (photo.map { ["-noticeStandIn", $0] } ?? []) + arguments
        app.launch()
        tap("now.tools")
        tap("tool.notice")
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        see(id, file: file, line: line)
        any(id).tap()
    }

    private func see(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(any(id)), id, file: file, line: line)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func waitForText() {
        XCTAssertTrue(any("notice.compare").waitForExistence(timeout: 90))
    }

    func testProtectsOnlyOnRequest() {
        open("ru-GE", photo: "Tbilisi station|Platform 12 at 15:30|Do not enter")
        see("notice.file")
        see("notice.pages")
        capture("sources-ru")
        tap("notice.camera")
        waitForText()
        tap("notice.save")
        XCTAssertTrue(any("document.preview").waitForExistence(timeout: 15))
        capture("reader-ru")
        tap("travel.unlock")
        see("document.protect")
        see("notice.source.1")
        capture("reader-facts-ru")
        tap("notice.source.1")
        for _ in 0 ..< 12 where !any("document.protect").isHittable { app.swipeDown() }
        tap("document.protect")
        tap("document.name")
        any("document.name").typeText("Timetable")
        tap("editor.save")
        XCTAssertTrue(any("editor.save").waitForNonExistence(timeout: 8))
    }

    func testReadANotice() {
        open("en-US", photo: Self.notice)
        see("notice.privacy")
        capture("start")
        for _ in 0 ..< 12 where !any("notice.camera").isHittable { app.swipeDown() }
        tap("notice.camera")
        waitForText()
        capture("result")
        XCTAssertTrue(any("notice.photo").exists)
        see("notice.official")
        see("notice.text.0")
        XCTAssertTrue(any("notice.text.0").label.contains("NOTICE"))
        see("notice.fact.date")
        XCTAssertTrue(any("notice.fact.date").label.contains("14 January 2027"))
        see("notice.fact.time")
        see("notice.fact.phone")
        see("notice.call")
        see("notice.unchecked")
        capture("facts")
        see("notice.fact.address")
        for _ in 0 ..< 12 where !any("notice.photo").isHittable { app.swipeDown() }
        tap("notice.photo")
        XCTAssertTrue(any("notice.closePhoto").waitForExistence(timeout: 8))
        capture("photo")
        tap("notice.closePhoto")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap("tool.notice")
        see("notice.camera")
        XCTAssertFalse(any("notice.compare").exists)
    }

    func testTranslationShowsTheOriginal() {
        open("de-DE", photo: "Emergency notice|The house is on fire. The street is closed.|The next update is at noon.", ["-translationStandIn"])
        tap("notice.camera")
        waitForText()
        see("notice.machine")
        XCTAssertTrue(any("notice.machine").label.contains("Fehler"))
        tap("notice.translate")
        see("notice.translation.1")
        let label = any("notice.translation.1").label
        XCTAssertTrue(label.contains("[de]") && label.hasPrefix("The house is on fire"), label)
        capture("translation")
        for _ in 0 ..< 15 where !any("notice.photo").isHittable { app.swipeDown() }
        XCTAssertTrue(any("notice.photo").isHittable)
        see("notice.translation.1")
    }

    func testStatesWithoutAText() {
        open("ka-GE", photo: "გაფრთხილება|წყალი არ იქნება ორშაბათს შეკეთების გამო.|წყლის გაცემა სკოლასთან.")
        tap("notice.camera")
        XCTAssertTrue(any("notice.script").waitForExistence(timeout: 90))
        capture("georgian")
        app.terminate()
        open("fr-FR", photo: "refused")
        tap("notice.camera")
        see("notice.refused")
        capture("refused")
        app.terminate()
        open("pl-PL", photo: nil)
        see("notice.noCamera")
        XCTAssertFalse(any("notice.camera").exists)
        see("notice.choose")
        capture("no-camera")
    }

    func testLargeText() {
        open("ru-GE", photo: "ОБЪЯВЛЕНИЕ|14 января 2027 года с 8:00 до 18:00 не будет воды.|Справки по телефону 8 (495) 555-01-42.",
             ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        capture("large-start")
        tap("notice.camera")
        waitForText()
        capture("large-result")
        see("notice.text.0")
        capture("large-text")
        see("notice.fact.date")
        capture("large-date")
        see("notice.call")
        capture("large-call")
    }
}
