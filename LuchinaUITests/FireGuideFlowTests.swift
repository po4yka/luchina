import XCTest

/// The urgent sheet must never need access to the private plan. Read the call label only.
@MainActor
final class FireGuideFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
    }

    private var instruction: XCUIElement { app.staticTexts["guide.instruction"].firstMatch }
    private var next: XCUIElement { app.buttons["guide.next"].firstMatch }
    private var section: XCUIElement { app.buttons["guide.fire-section"].firstMatch }

    private func openUrgent() {
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.becomesHittable(timeout: 12))
        urgent.tap()
        XCTAssertTrue(app.buttons["public.close"].appears())
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(app.reach(button), id, file: file, line: line)
        button.tap()
    }

    private func choose(_ step: Int, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(instruction.appears(), file: file, line: line)
        XCTAssertFalse(next.exists, file: file, line: line)
        tap("guide.choice.\(step)", file: file, line: line)
    }

    private func done(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(next.becomesHittable(timeout: 5), file: file, line: line)
        XCTAssertEqual(next.label, title, file: file, line: line)
        next.tap()
    }

    func testLockedFireSectionFollowsChoicesAndReturnsFromRelatedGuide() {
        launch("en-GE")
        app.openTab(2)
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        openUrgent()
        tap("guide.fire-section")
        XCTAssertTrue(section.disappears())
        XCTAssertTrue(app.buttons["guide.home-fire"].appears())
        XCTAssertFalse(app.buttons["guide.cpr-adult"].exists)
        XCTAssertFalse(app.buttons["guide.emergency-call"].exists)
        tap("guide.home-fire")
        XCTAssertTrue(instruction.appears())
        let start = instruction.label
        XCTAssertTrue(start.contains("fire or smoke"))
        XCTAssertFalse(app.buttons["guide.previous"].exists)
        choose(2)
        XCTAssertTrue(app.secondStep.appears())
        let door = instruction.label
        XCTAssertTrue(door.contains("closed door"))
        choose(5)
        XCTAssertTrue(next.appears())
        let blocked = instruction.label
        XCTAssertTrue(blocked.contains("cannot get out"))
        tap("guide.link.trapped-by-fire")
        XCTAssertTrue(next.disappears())
        choose(3)
        choose(4)
        // Step four is terminal. Step five applies only to people still inside.
        done("Done")
        XCTAssertTrue(instruction.wait(for: \.label, toEqual: blocked, timeout: 5))
        // The user came from step two and skipped the two steps for a clear exit.
        tap("guide.previous")
        XCTAssertTrue(instruction.wait(for: \.label, toEqual: door, timeout: 5))
        tap("guide.previous")
        XCTAssertTrue(instruction.wait(for: \.label, toEqual: start, timeout: 5))
        choose(4)
        XCTAssertTrue(app.buttons["guide.link.smoke-inhalation"].appears())
        done("Done")
        XCTAssertTrue(app.buttons["guide.home-fire"].appears())
        XCTAssertTrue(instruction.disappears())
        let back = app.navigationBars.buttons.matching(NSPredicate(format: "identifier != 'guide.call'")).firstMatch
        XCTAssertTrue(back.becomesHittable(timeout: 5))
        back.tap()
        XCTAssertTrue(section.appears())
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        XCTAssertFalse(app.buttons["inventory.add"].exists)
    }

    func testOvenModelOpensPausedFromTheLockedGuide() {
        launch("en-GE")
        openUrgent()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.becomesHittable(timeout: 5))
        field.tap()
        field.typeText("microwave\n")
        XCTAssertTrue(app.keyboards.firstMatch.disappears())
        tap("guide.oven-fire")
        XCTAssertTrue(instruction.appears())
        XCTAssertTrue(instruction.label.contains("Keep the appliance door shut"))
        XCTAssertFalse(app.buttons["scene.play"].exists)
        tap("scene.disclosure.ovenClosed")
        let play = app.buttons["scene.play"].firstMatch
        XCTAssertTrue(app.reach(play))
        XCTAssertEqual(play.label, "Play")
        let surface = app.descendants(matching: .any)["scene.surface"].firstMatch
        XCTAssertTrue(surface.wait(for: \.label, toEqual: "Closed oven door", timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
    }

    func testFireSearchInEveryInterfaceLanguage() {
        for (locale, query, finish, expected) in [
            ("en-001", "microwave", "Done", "Keep the appliance door shut"),
            ("ru-GE", "микроволновка", "Готово", "Не открывайте дверцу"),
            ("de-GE", "mikrowelle", "Fertig", "Lass die Gerätetür zu"),
            ("fr-001", "micro-ondes", "Terminé", "Laissez fermée la porte de l’appareil"),
            ("es-GE", "microondas", "Listo", "Deja cerrada la puerta del aparato"),
            ("it-001", "microonde", "Fine", "Tieni chiuso lo sportello dell’apparecchio"),
            ("pl-GE", "mikrofalówka", "Gotowe", "Trzymaj drzwiczki urządzenia zamknięte"),
            ("uk-001", "мікрохвильовка", "Готово", "Не відчиняйте дверцята приладу"),
            ("ka-GE", "მიკროტალღური", "მზადაა", "ღუმლის ან მიკროტალღურის კარი დახურული დატოვეთ"),
        ] {
            launch(locale, large: locale == "ru-GE" || locale == "en-001")
            openUrgent()
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.becomesHittable(timeout: 5), locale)
            field.tap()
            field.typeText(query + "\n")
            XCTAssertTrue(app.keyboards.firstMatch.disappears(), locale)
            XCTAssertTrue(section.disappears(), locale)
            let result = app.buttons["guide.oven-fire"].firstMatch
            XCTAssertTrue(app.reach(result), locale)
            let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'guide.'")).firstMatch
            XCTAssertEqual(first.identifier, "guide.oven-fire", locale)
            result.tap()
            XCTAssertTrue(instruction.appears(), locale)
            XCTAssertTrue(instruction.label.contains(expected), locale)
            let call = app.descendants(matching: .any)["guide.call"].firstMatch
            if locale.hasSuffix("-GE") {
                XCTAssertTrue(call.isHittable && call.label.contains("112"), locale)
            } else {
                XCTAssertFalse(call.exists, locale)
            }
            let jump = app.buttons["guide.choices"].firstMatch
            XCTAssertTrue(jump.becomesHittable(timeout: 5), locale)
            jump.tap()
            let outside = app.buttons["guide.choice.3"].firstMatch
            XCTAssertTrue(outside.becomesHittable(timeout: 5), locale)
            XCTAssertFalse(app.buttons["guide.previous"].exists, locale)
            XCTAssertFalse(next.exists, locale)
            outside.tap()
            done(finish)
            XCTAssertTrue(result.appears(), locale)
            XCTAssertEqual(field.value as? String, query, locale)
            XCTAssertFalse(section.exists, locale)
            app.terminate()
        }
    }
}
