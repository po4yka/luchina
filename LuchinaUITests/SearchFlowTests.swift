import AVFoundation
import XCTest

/// One field finds a guide, a place, a page of a book and a record of the plan. All data is synthetic, except the map of Andorra.
@MainActor
final class SearchFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, _ arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    /// Replaces the text of the field.
    private func search(_ text: String) {
        let field = app.searchFields.firstMatch
        tap(field)
        if let old = field.value as? String, old != field.placeholderValue, !old.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        // The Return key also closes the keyboard, which covers the results.
        field.typeText(text + "\n")
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func sample(_ name: String, _ type: String) throws -> Data {
        try Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: type)))
    }

    // A full swipe can move a tall row behind the search field on a small screen.
    private func open(_ id: String, above bottom: CGFloat) {
        let row = any(id)
        for _ in 0 ..< 20 {
            if row.exists && row.isHittable && row.frame.midY < bottom {
                row.tap()
                return
            }
            // At maximum text size the quick-close button can cover the usual drag start.
            let top = app.coordinate(withNormalizedOffset: .zero)
            let height = app.frame.height
            let start = min(height * 0.7, bottom - 24)
            top.withOffset(CGVector(dx: app.frame.midX, dy: start)).press(
                forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: app.frame.midX, dy: start - height * 0.3)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("Could not reach \(id)")
    }

    func testOfflineCommunicationFromUrgentAccess() {
        for locale in ["ru-GE", "en-001", "de-DE", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE", "ru-KZ"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            tap(any("public.urgent"))
            search("offline communication")
            tap(any("guide.offline-communication"))
            XCTAssertTrue(any("guide.instruction").appears(), locale)
            tap(any("guide.choices"))
            XCTAssertTrue(app.reach(any("guide.choice.2")), locale)
            capture("Communication choices " + locale)
            if locale == "ru-GE" || locale == "en-001" {
                tap(any("guide.choice.5"))
                tap(any("guide.link.walkie-talkies"))
                let instruction = any("guide.instruction")
                XCTAssertTrue(instruction.appears(), locale)
                XCTAssertTrue(instruction.label.contains("446"), instruction.label)
                XCTAssertEqual(instruction.label.contains("В Грузии"), locale == "ru-GE")
                capture("Walkie-talkies " + locale)
                app.navigationBars.buttons.firstMatch.tap()
                tap(any("guide.previous"))
                XCTAssertTrue(any("guide.choices").appears(), locale)
            }
            app.terminate()
        }
    }

    func testCommunicationLogFromUrgentAccess() {
        let columns = [
            ("ru-GE", "От кого / Кому"), ("en-001", "From / To"), ("de-DE", "Von / An"),
            ("fr-FR", "De / À"), ("es-ES", "De / Para"), ("it-IT", "Da / A"),
            ("pl-PL", "Od / Do"), ("uk-UA", "Від кого / Кому"), ("ka-GE", "ვისგან / ვის"),
            ("ro-001", "De la / Către"), ("pt-001", "De / Para"), ("el-001", "Από / Προς"),
            ("hu-001", "Kitől / Kinek"), ("cs-001", "Od / Komu"), ("uz-001", "Kimdan / Kimga"),
            ("kk-KZ", "Кімнен / Кімге"), ("lt-001", "Nuo ko / Kam"), ("lv-001", "No / Kam"),
            ("et-001", "Kellelt / Kellele"), ("sv-001", "Från / Till"), ("da-001", "Fra / Til"),
            ("fi-001", "Lähettäjä / Vastaanottaja"), ("sl-001", "Od / Za"), ("hy-001", "Ումից / Ում"),
            ("az-001", "Kimdən / Kimə"), ("ky-001", "Кимден / Кимге"), ("tg-001", "Аз кӣ / Ба кӣ"),
            ("tk-001", "Kimden / Kime"), ("ru-KZ", "От кого / Кому"),
        ]
        for (locale, header) in columns {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            tap(any("public.urgent"))
            search("communication log")
            tap(any("guide.communication-log"))
            let instruction = any("guide.instruction")
            XCTAssertTrue(instruction.appears(), locale)
            tap(any("guide.next"))
            XCTAssertTrue(instruction.label.contains(header), "\(locale) \(instruction.label)")
            capture("Paper log " + locale)
            tap(any("guide.previous"))
            XCTAssertTrue(any("guide.next").appears(), locale)
            XCTAssertFalse(any("inventory.add").exists)
            app.terminate()
        }
    }

    func testWaterTopicInAllInterfaceLanguages() {
        let languages = [
            ("en-US", "Water and ice safety"),
            ("ru-KZ", "Безопасность на воде и льду"),
            ("de-DE", "Sicherheit am Wasser und auf Eis"),
            ("fr-FR", "Sécurité dans l’eau et sur la glace"),
            ("es-ES", "Seguridad en el agua y el hielo"),
            ("it-IT", "Sicurezza in acqua e sul ghiaccio"),
            ("uk-UA", "Безпека на воді та льоду"),
            ("pl-PL", "Bezpieczeństwo nad wodą i na lodzie"),
            ("ka-GE", "უსაფრთხოება წყალსა და ყინულზე"),
        ]
        for (locale, title) in languages {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            tap(any("public.urgent"))
            let water = any("guides.waterSafety")
            XCTAssertTrue(app.reach(water), locale)
            XCTAssertTrue(water.label.contains(title), "\(locale) \(water.label)")
            tap(water)
            XCTAssertTrue(app.reach(any("guide.self-rescue-water")), locale)
            capture("Water " + locale)
            app.terminate()
        }
    }

    func testWaterChoiceAndBackWithLockedPlan() {
        launch("ru-GE", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        tap(any("public.urgent"))
        tap(any("guides.waterSafety"))
        capture("Water groups")
        tap(any("guide.ice-self-rescue"))
        XCTAssertTrue(any("guide.instruction").appears())
        XCTAssertTrue(any("guide.ice-self-rescue").disappears(timeout: 4))
        let call = any("guide.call")
        XCTAssertTrue(call.isHittable && call.label.contains("112"))
        capture("Ice first action")
        tap(any("guide.read"))
        tap(any("guide.stopReading"))
        XCTAssertTrue(any("guide.read").appears())
        tap(any("guide.next"))
        let options = any("guide.choices")
        XCTAssertTrue(options.appears() && !options.label.isEmpty)
        XCTAssertLessThan(options.frame.height, app.frame.height / 5)
        capture("Ice exit controls")
        tap(options)
        tap(any("guide.choice.4"))
        XCTAssertFalse(any("guide.choice.3").exists)
        tap(any("guide.previous"))
        XCTAssertTrue(any("guide.instruction").label.contains("Шаг 2 из 4"))
        tap(any("guide.choices"))
        XCTAssertTrue(app.reach(any("guide.choice.3")))
        XCTAssertFalse(any("inventory.add").exists)
    }

    func testWaterSearchOpensCompressionsAfterBreaths() {
        launch("en-001")
        app.openTab(4)
        search("pulled from water not breathing")
        tap(any("guide.after-drowning"))
        tap(any("guide.choice.6"))
        tap(any("guide.link.cpr-child.7"))
        XCTAssertTrue(any("guide.instruction").appears())
        XCTAssertTrue(any("guide.instruction").label.contains("7"))
        XCTAssertFalse(any("guide.call").exists)
        capture("Child compressions")
    }

    func testTopicLabelsInAllInterfaceLanguages() {
        let languages = [
            ("en-GE", "Health and first aid", "Children, older adults and pets"), ("ru-KZ", "Здоровье и первая помощь", "Дети, пожилые и домашние животные"),
            ("de-DE", "Gesundheit und Erste Hilfe", "Kinder, ältere Menschen und Haustiere"), ("fr-FR", "Santé et premiers secours", "Enfants, personnes âgées et animaux de compagnie"),
            ("es-ES", "Salud y primeros auxilios", "Niños, personas mayores y mascotas"), ("it-IT", "Salute e primo soccorso", "Bambini, anziani e animali domestici"),
            ("pl-PL", "Zdrowie i pierwsza pomoc", "Dzieci, osoby starsze i zwierzęta domowe"), ("uk-UA", "Здоров’я та перша допомога", "Діти, літні люди та домашні тварини"),
            ("ka-GE", "ჯანმრთელობა და პირველადი დახმარება", "ბავშვები, ხანდაზმულები და შინაური ცხოველები"),
        ]
        let injuryTitles = [
            "en": "Injuries, wounds and bites",
            "ru": "Травмы, ранения и укусы",
            "de": "Verletzungen, Wunden und Bisse",
            "fr": "Traumatismes, plaies et morsures",
            "es": "Lesiones, heridas y mordeduras",
            "it": "Traumi, ferite e morsi",
            "pl": "Urazy, rany i ukąszenia",
            "uk": "Травми, поранення й укуси",
            "ka": "ტრავმები, ჭრილობები და ნაკბენები",
        ]
        for (locale, title, familyTitle) in languages {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            openGuideMenu("guides.browse")
            let health = any("browse.group.health")
            XCTAssertTrue(app.reach(health), locale)
            XCTAssertTrue(health.label.contains(title), "\(locale) \(health.label)")
            let injuries = any("browse.group.injuries")
            XCTAssertTrue(app.reach(injuries), locale)
            XCTAssertEqual(injuryTitles[String(locale.prefix(2))].map { injuries.label.contains($0) }, true, locale)
            let family = any("browse.group.family")
            XCTAssertTrue(app.reach(family), locale)
            XCTAssertTrue(family.label.contains(familyTitle), "\(locale) \(family.label)")
            capture("Topics \(locale)")
            XCTAssertTrue(app.reach(any("browse.group.psychology")), locale)
            capture("Psychological support \(locale)")
            app.terminate()
        }
    }

    func testInjuryStepsAndRelatedGuides() {
        for locale in ["ru-GE", "en-001"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            open("guides.browse", above: app.tabBars.firstMatch.frame.minY)
            tap(any("browse.group.injuries"))
            tap(any("guide.severe-bleeding"))
            XCTAssertTrue(any("guide.instruction").appears())
            capture("Bleeding first step \(locale)")
            tap(any("guide.jump.4"))
            let action = any("guide.instruction")
            XCTAssertTrue(action.appears() && action.label.contains("5") && action.label.contains("7"))
            app.navigationBars.buttons.element(boundBy: 0).tap()
            tap(any("guide.severe-bleeding"))
            tap(any("guide.related.tourniquet"))
            let russian = locale.hasPrefix("ru")
            XCTAssertTrue(app.navigationBars[russian ? "Шаг 1 из 5" : "Step 1 of 5"].appears())
            XCTAssertTrue(any("guide.instruction").appears())
            app.navigationBars.buttons.element(boundBy: 0).tap()
            // Back restores the scroll position at the link, below the step shortcuts.
            XCTAssertTrue(app.navigationBars[russian ? "Шаг 1 из 8" : "Step 1 of 8"].appears())
            XCTAssertTrue(any("guide.related.tourniquet").appears())
            // A large text size can put the shortcut above the visible rows of the list.
            let jump = any("guide.jump.4")
            // A partly visible shortcut can be hittable while its centre is under the bar.
            let top = app.navigationBars.firstMatch.frame.maxY
            for _ in 0 ..< 8 {
                if jump.exists && jump.isHittable && jump.frame.midY > top { break }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)).press(
                    forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)),
                    withVelocity: .slow, thenHoldForDuration: 0.1)
            }
            XCTAssertTrue(jump.exists && jump.isHittable, locale)
            XCTAssertGreaterThan(jump.frame.midY, top, locale)
            jump.tap()
            XCTAssertTrue(app.navigationBars[russian ? "Шаг 4 из 8" : "Step 4 of 8"].appears())
            XCTAssertTrue(action.appears() && action.label.contains("5") && action.label.contains("7"))
            app.terminate()
        }
    }

    func testDigitalBrowserWithLargeText() {
        for locale in ["en-GE", "ru-GE", "ru-ES", "de-DE", "es-ES", "fr-FR", "it-IT", "pl-PL", "uk-UA", "ka-GE"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            open("guides.browse", above: app.tabBars.firstMatch.frame.minY)
            tap(any("browse.group.digital"))
            XCTAssertTrue(any("search.quickClose").becomesHittable(timeout: 6), locale)
            capture("Digital guides \(locale)")
            tap(any("guide.hidden-tracker"))
            XCTAssertTrue(any("guide.quickClose").becomesHittable(timeout: 6), locale)
            XCTAssertTrue(any("guide.callNote").isHittable, locale)
            capture("Digital warning \(locale)")
            tap(any("guide.quickClose"))
            XCTAssertTrue(any("now.mode").appears(), locale)
            app.terminate()
        }
    }

    /// On the smallest phone, a full swipe can move an entire row behind the navigation bar.
    private func openGuideMenu(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let link = any(id)
        for _ in 0 ..< 10 {
            if link.exists && link.isHittable && link.frame.midY < app.tabBars.firstMatch.frame.minY {
                link.tap()
                return
            }
            app.dragUp()
        }
        capture("Guide menu \(id)")
        XCTFail("Cannot reach \(id)", file: file, line: line)
    }

    /// A full swipe can skip a short row between the instruction and the sources.
    private func followStepLink(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let link = any(id)
        let next = any("guide.next")
        for _ in 0 ..< 12 {
            if link.exists && link.isHittable && (!next.exists || link.frame.midY < next.frame.minY) {
                link.tap()
                return
            }
            app.dragUp()
        }
        capture("Missing step link \(id)")
        XCTFail("Cannot reach \(id)", file: file, line: line)
    }

    func testFirstAidBranches() {
        launch("ru-GE")
        app.openTab(4)
        openGuideMenu("guides.firstAid")
        capture("First aid")
        tap(any("guide.recovery-position"))
        tap(any("guide.next"))
        tap(any("guide.next"))
        followStepLink("guide.jump.recovery-position.8")
        XCTAssertTrue(any("guide.instruction").label.contains("8"))
        tap(any("guide.previous"))
        XCTAssertTrue(any("guide.instruction").label.contains("3"))
        tap(any("guide.previous"))
        followStepLink("guide.jump.cpr-child.5")
        XCTAssertTrue(any("guide.instruction").label.contains("5"))
        XCTAssertTrue(any("guide.instruction").label.localizedCaseInsensitiveContains("младен"))
        capture("Child CPR")
    }

    func testFirstAidInAllLanguages() {
        for locale in ["en-001", "ru-GE", "ru-KZ", "de-DE", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            openGuideMenu("guides.firstAid")
            XCTAssertTrue(app.reach(any("guide.cpr-adult")), locale)
            capture("First aid \(locale)")
            tap(any("guide.cpr-adult"))
            XCTAssertTrue(any("guide.next").appears(), locale)
            capture("CPR \(locale)")
            app.terminate()
        }
    }

    func testPublicGuidesWithLockedPlan() {
        launch("ru-GE", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.openTab(4)
        tap(any("guide.emergency-call"))
        XCTAssertTrue(any("guide.instruction").appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // Back restores the emergency row below the menu. Start the menu search from the top.
        for _ in 0 ..< 3 where !any("guides.browse").isHittable { app.swipeDown() }
        openGuideMenu("guides.browse")
        tap(any("browse.group.evacuation"))
        tap(any("guide.meeting-point"))
        XCTAssertTrue(any("guide.next").appears())
    }

    func testFoodSearchAndRelatedEmergencyGuide() {
        let queries = [
            ("en-GE", "botulism"), ("ru-KZ", "ботулизм"), ("de-DE", "Botulismus"),
            ("fr-FR", "botulisme"), ("es-ES", "botulismo"), ("it-IT", "botulismo"),
            ("pl-PL", "botulizm"), ("uk-UA", "ботулізм"), ("ka-GE", "ბოტულიზმი"),
        ]
        for (locale, query) in queries {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            search(query)
            tap(any("guide.botulism"))
            let instruction = any("guide.instruction")
            XCTAssertTrue(instruction.appears(), locale)
            XCTAssertLessThan(instruction.frame.minY + 60, any("guide.next").frame.minY, locale)
            capture("Food emergency \(locale)")
            app.terminate()
        }

        launch("ru-GE")
        app.openTab(4)
        openGuideMenu("guides.browse")
        tap(any("browse.group.supplies"))
        XCTAssertTrue(any("guide.botulism").appears())
        tap(any("guide.unsafe-cans"))
        let original = any("guide.instruction").label
        tap(any("guide.link.botulism"))
        XCTAssertTrue(any("guide.instruction").appears())
        XCTAssertNotEqual(any("guide.instruction").label, original)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(any("guide.link.botulism").appears())
        XCTAssertEqual(any("guide.instruction").label, original)
    }

    func testCrisisGuideQuickCloseWithLargeText() {
        for locale in ["ru-GE", "ru-001", "en-GE"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            open("guides.browse", above: app.tabBars.firstMatch.frame.minY)
            open("browse.group.psychology", above: app.tabBars.firstMatch.frame.minY)
            capture("Crisis guides \(locale)")
            open("guide.suicidal-thoughts", above: app.tabBars.firstMatch.frame.minY)
            let close = app.buttons["guide.quickClose"]
            XCTAssertTrue(close.becomesHittable(timeout: 6))
            XCTAssertTrue(any("guide.instruction").appears())
            capture("Crisis first step \(locale)")
            if locale == "en-GE" {
                open("guide.read", above: close.frame.minY)
                XCTAssertTrue(app.alerts.buttons["Read aloud"].firstMatch.appears())
                app.alerts.buttons["Quick close"].firstMatch.tap()
            } else {
                close.tap()
            }
            XCTAssertTrue(app.buttons["guide.next"].disappears())
            app.terminate()
        }
    }

    // A full swipe can take the row from behind the tab bar to above the visible list.
    // Start the drag above the fixed guide controls, also on a small phone.
    private func tapSafetyRow(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let element = any(id)
        let bar = app.tabBars.firstMatch
        let close = any("guide.quickClose")
        for _ in 0 ..< 16 {
            let bottom = close.exists ? close.frame.minY : bar.frame.minY
            if element.exists, element.isHittable, element.frame.midY < bottom {
                element.tap()
                return
            }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.56))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.30)),
                        withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("Cannot reach \(id)", file: file, line: line)
    }

    func testQuickCloseSurvivesAFirstAidLink() {
        launch("en-GB")
        app.openTab(4)
        search("After an attack")
        tap(any("guide.after-assault"))
        tapSafetyRow("guide.link.severe-bleeding")
        XCTAssertTrue(app.navigationBars["Step 1 of 8"].appears())
        let close = any("guide.quickClose")
        XCTAssertTrue(close.becomesHittable(timeout: 6))
        close.tap()
        XCTAssertTrue(any("guide.instruction").disappears())
        XCTAssertFalse(any("guide.return").exists)
    }

    func testPersonalSafetyRoutes() {
        for locale in ["en-GB", "ru-GE", "de-DE", "es-ES", "fr-FR", "it-IT", "ka-GE", "pl-PL", "uk-UA"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
            app.openTab(4)
            tapSafetyRow("guides.browse")
            tapSafetyRow("browse.group.safety")
            XCTAssertTrue(any("browse.quickClose").appears())
            tapSafetyRow("guide.intruder-at-home")
            XCTAssertTrue(any("guide.quickClose").appears())
            tapSafetyRow("guide.jump.3")
            let back = any("guide.previous")
            XCTAssertTrue(back.appears(timeout: 8))
            back.tap()
            XCTAssertTrue(back.disappears(timeout: 8))
            tapSafetyRow("guide.link.silent-help")
            XCTAssertTrue(any("guide.quickClose").appears())
            capture("Safety \(locale)")
            tapSafetyRow("guide.return")
            tapSafetyRow("guide.jump.3")
            XCTAssertTrue(back.appears(timeout: 8))
            XCTAssertTrue(any("guide.quickClose").appears())
            tap(any("guide.quickClose"))
            XCTAssertFalse(any("guide.instruction").exists)
            app.terminate()
        }
    }

    func testBrowseGuidesWithLockedPlan() {
        launch("ru-GE", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.openTab(4)
        open("guides.browse", above: app.tabBars.firstMatch.frame.minY)
        capture("Topics")
        tap(any("browse.group.health"))
        tap(any("guide.cpr-adult"))
        XCTAssertTrue(any("guide.next").appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(any("guide.cpr-adult").appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // The list keeps its position, and the grouping is above it.
        for _ in 0 ..< 6 where !any("browse.grouping").isHittable { app.swipeDown() }
        tap(any("browse.grouping"))
        any("browse.by.person").tap()
        tap(any("browse.group.infant"))
        tap(any("guide.cpr-child"))
        XCTAssertTrue(any("guide.next").appears())
        capture("Infant guide")
    }

    func testEvacuationLinksWithLockedPlan() {
        for locale in ["ru-GE", "en-001"] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            openGuideMenu("guides.browse")
            tap(any("browse.grouping"))
            tap(any("browse.by.evacuationFamily"))
            capture("Family tasks " + locale)
            tap(any("browse.group.familyPreparation"))
            tap(any("guide.contact-plan"))
            tap(any("guide.next"))
            tap(any("guide.related.meeting-point"))
            XCTAssertTrue(any("guide.next").appears())
            capture("Meeting point " + locale)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.reach(any("guide.related.meeting-point")))
            app.terminate()
        }
    }

    func testBoilWaterNoticeReturnsFromRelatedGuideAndEndsBeforeNextNotice() {
        launch("ru-GE", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.openTab(4)
        openGuideMenu("guides.browse")

        // A full swipe can move a short row past the screen. Keep its centre above the fixed step controls.
        func openRow(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
            let row = any(id)
            for _ in 0 ..< 24 {
                if row.exists, row.isHittable, row.frame.midY < app.frame.height * 0.75 {
                    row.tap()
                    return
                }
                app.dragUp()
            }
            XCTFail("Could not reach \(id)", file: file, line: line)
        }

        openRow("browse.group.wash")
        let shortcut = any("water.quick.tap-water-notice")
        openRow("water.quick.tap-water-notice")
        let next = app.buttons["guide.next"]
        XCTAssertTrue(any("guide.instruction").appears())
        XCTAssertFalse(next.exists)
        openRow("guide.choice.2")

        let boiling = app.staticTexts.matching(NSPredicate(format: "identifier == 'guide.instruction' AND label CONTAINS %@", "Кипятить воду")).firstMatch
        XCTAssertTrue(boiling.appears())
        XCTAssertTrue(boiling.label.hasPrefix("Шаг 1 из 4"))
        openRow("guide.link.safer-water")
        XCTAssertTrue(app.staticTexts["Как сделать воду безопаснее"].firstMatch.appears())
        app.navigationBars.buttons.firstMatch.tap()

        // The link can still be at the top of the list, with the instruction above the visible area.
        XCTAssertTrue(app.navigationBars["Шаг 1 из 4"].appears())
        for step in 2 ... 4 {
            XCTAssertTrue(next.wait(for: \.label, toEqual: "Далее", timeout: 4))
            next.tap()
            let current = app.staticTexts.matching(NSPredicate(format: "identifier == 'guide.instruction' AND label BEGINSWITH %@", "Шаг \(step) из 4")).firstMatch
            XCTAssertTrue(current.appears())
            XCTAssertTrue(current.label.contains("Кипятить воду"), current.label)
        }
        XCTAssertTrue(next.wait(for: \.label, toEqual: "Готово", timeout: 4))
        capture("Last step of the boil water notice")
        next.tap()
        XCTAssertTrue(shortcut.appears())
        XCTAssertFalse(next.exists)
    }

    func testBrowseGroupsAndReturnToGlobalSearch() {
        launch("en-001")
        app.openTab(4)
        openGuideMenu("guides.browse")
        for (choice, group) in [("place", "home"), ("stage", "prepare"), ("resources", "noPower")] {
            tap(any("browse.grouping"))
            any("browse.by." + choice).tap()
            XCTAssertTrue(any("browse.group." + group).appears())
        }
        tap(any("browse.group.noPower"))
        XCTAssertTrue(app.reach(any("guide.power-cut")))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(any("browse.group.noPower").appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()
        search("fire")
        XCTAssertFalse(any("guides.browse").exists)
        XCTAssertTrue(any("guide.home-fire").appears())
    }

    /// The list keeps its position, so the best guide of a changed query was above the visible part.
    func testAChangedQueryShowsTheStartOfTheList() {
        launch("en-001")
        app.openTab(4)
        let field = app.searchFields.firstMatch, best = any("guide.home-fire")
        tap(field)
        field.typeText("fire")
        XCTAssertTrue(best.appears())
        // On a small screen, the button above the keyboard is in the middle of the screen, and a drag from it does not move the list.
        let close = any("search.quickClose"), top = app.coordinate(withNormalizedOffset: .zero)
        XCTAssertTrue(close.appears() && app.keyboards.firstMatch.appears())
        for _ in 0 ..< 4 {
            let start = min(app.frame.height * 0.55, close.frame.minY - 24)
            top.withOffset(CGVector(dx: app.frame.midX, dy: start)).press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: app.frame.midX, dy: app.frame.height * 0.15)))
        }
        XCTAssertFalse(best.exists && best.isHittable)
        // The field keeps the cursor, and the query is never empty.
        field.typeText(" home")
        XCTAssertTrue(best.appears() && best.isHittable)
        capture("changed query")
    }

    /// The first letter built the index and stopped the screen. A Return key during this time left the keyboard open above the guide.
    func testAGuideFromTheSearchClosesTheKeyboard() {
        continueAfterFailure = false
        for (locale, query, id) in [("ru-GE", "экстренный", "emergency-call"), ("en-GE", "kidnap", "kidnap-prevention")] {
            // The isolated store turns off the animations, and then the keyboard always closes.
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)"]
            app.launch()
            app.openTab(4)
            let field = app.searchFields.firstMatch, card = any("guide.\(id)")
            tap(field)
            field.typeText(query + "\n")
            XCTAssertTrue(app.reach(card))
            card.tap()
            XCTAssertTrue(app.buttons["guide.next"].appears())
            XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: 4), locale)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(card.appears())
            XCTAssertEqual(field.value as? String, query)
        }
    }

    func testGasLeakShowsOneWarningAndTheExitWithLargeText() {
        for (locale, query) in [("ru-GE", "утечка газа"), ("en-001", "gas leak"), ("en-GE", "gas leak"),
                                ("de-DE", "Gasleck"), ("fr-FR", "fuite de gaz"), ("es-ES", "fuga de gas"),
                                ("it-IT", "fuga di gas"), ("pl-PL", "wyciek gazu"), ("uk-UA", "витік газу"),
                                ("ka-GE", "გაზის გაჟონვა")] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            tap(any("public.urgent"))
            search(query)
            tap(any("guide.gas-smell"))
            let warning = app.staticTexts["guide.callWarning"].firstMatch
            let instruction = app.staticTexts["guide.instruction"].firstMatch
            let next = app.buttons["guide.next"]
            XCTAssertTrue(warning.appears() && instruction.appears() && next.appears(), locale)
            XCTAssertFalse(any("guide.safeCall").exists, locale)
            XCTAssertLessThan(instruction.frame.minY + 60, next.frame.minY, locale)
            XCTAssertTrue(instruction.label.contains(warning.label), locale)
            capture("Gas-leak-\(locale)")
            if locale == "ka-GE", !AVSpeechSynthesisVoice.speechVoices().contains(where: {
                $0.language.hasPrefix("ka-") && !$0.voiceTraits.contains(.isNoveltyVoice)
            }) {
                tap(any("guide.read"))
                XCTAssertTrue(any("guide.voiceUnavailable").appears(), locale)
                XCTAssertFalse(any("guide.stopReading").exists, locale)
                capture("Gas-missing-voice-\(locale)")
            }
            app.terminate()
        }
    }

    /// The title and the scope filled the first screen.
    func testTheLargestTextShowsTheFirstStepWithoutAScroll() {
        for (locale, query) in [("ru-GE", "пожар"), ("en-GE", "fire")] {
            launch(locale, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            app.openTab(4)
            search(query)
            tap(any("guide.home-fire"))
            let instruction = app.staticTexts["guide.instruction"].firstMatch
            XCTAssertTrue(instruction.appears())
            XCTAssertFalse(app.buttons["guide.next"].exists, locale)
            // The first step has choices. Measure the visible text between the bars before any scroll.
            let top = app.navigationBars.firstMatch.frame.maxY
            let tabs = app.tabBars.firstMatch
            let bottom = tabs.exists ? tabs.frame.minY : app.frame.maxY
            let visible = min(instruction.frame.maxY, bottom) - max(instruction.frame.minY, top)
            XCTAssertGreaterThan(visible, 60, locale)
            capture("largest text \(locale)")
        }
    }

    func testFindsPublicSourcesWithALockedPlan() throws {
        let server = try PackageServer()
        defer { server.stop() }
        try server.publish(TestPackage(id: "map.andorra", type: "map", files: ["map.pmtiles": sample("andorra", "pmtiles"), "places.json": sample("andorra-places", "json")],
                                       changes: ["attribution": "© OpenStreetMap contributors", "license": "ODbL-1.0", "published": "2026-12-25", "regions": ["AD"]]))
        try server.publish(TestPackage(id: "book.test", type: "book", files: ["book.zim": sample("book", "zim")], changes: ["languages": ["ru"]]))
        launch("ru-GE", ["-packageTest", "search-" + UUID().uuidString.lowercased(), "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""])
        app.openTab(3)
        tap(any("map.packages"))
        tap(any("packages.check"))
        for id in ["map.andorra", "book.test"] {
            tap(any("package.\(id)"))
            tap(any("package.download"))
            XCTAssertTrue(any("package.download").disappears(timeout: 30))
            if any("packages.check").exists == false { app.navigationBars.buttons.element(boundBy: 0).tap() }
        }
        app.openTab(4)
        // A spelling error.
        search("пожрр")
        XCTAssertTrue(any("guide.home-fire").appears())
        XCTAssertTrue(app.reach(any("search.locked")))
        capture("urgent")
        search("фонари")
        XCTAssertTrue(app.reach(any("search.page")))
        XCTAssertTrue(any("search.page").label.contains("2026"), any("search.page").label)
        XCTAssertTrue(any("search.books.note").exists)
        capture("book")
        tap(any("search.page"))
        let tapped = Date()
        let shown = app.webViews.staticTexts["Старый маяк"].firstMatch.appears(timeout: 60)
        print("BOOK shown \(shown) after \(Date().timeIntervalSince(tapped))")
        if !shown { print("BOOK tree " + app.debugDescription.replacingOccurrences(of: "\n", with: " | ")) }
        XCTAssertTrue(shown)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        search("meritxell")
        let place = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'search.place.'")).firstMatch
        XCTAssertTrue(app.reach(place))
        capture("place")
        tap(place)
        tap(any("place.show"))
        XCTAssertTrue(any("map.drawn").appears(timeout: 20))
        capture("map")
    }

    func testARecordDisappearsAfterALock() {
        launch("en-001", ["-trustedPeer"])
        app.openTab(1)
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(app.buttons["private.unlock"].disappears())
        app.openTab(4)
        search("ben")
        XCTAssertTrue(app.reach(any("search.plan")))
        capture("record")
        tap(any("search.plan"))
        // The cover of the record keeps the way to the emergency guides.
        tap(app.buttons["public.urgent"].firstMatch)
        tap(any("public.close"))
        capture("record-open")
        tap(any("search.close"))
        app.sendToBackground()
        app.activate()
        // The lock closes the screen and removes the text.
        app.openTab(4)
        search("ben")
        XCTAssertTrue(app.reach(any("search.locked")))
        XCTAssertFalse(any("search.plan").exists)
        capture("locked")
    }
}

extension SearchFlowTests {
    func testOutdoorTopicsFromUrgentAccess() {
        continueAfterFailure = false
        for locale in ["ru-GE", "en-001", "de-DE", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE", "ru-KZ"] {
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.appears(timeout: 15), locale)
            urgent.tap()
            tap(any("guides.outdoors"))
            let actions = any("outdoors.urgent")
            XCTAssertTrue(actions.appears(), locale)
            XCTAssertFalse(actions.label.isEmpty, locale)
            capture("Outdoor topics " + locale)
            tap(actions)
            tap(any("guide.cpr-adult"))
            XCTAssertTrue(any("guide.instruction").appears(), locale)
            app.terminate()
        }
    }

    func testOutdoorRescueRoutes() {
        launch("ru-GE", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.openTab(4)
        tap(any("guides.outdoors"))
        tap(any("outdoors.water"))
        tap(any("guide.fell-through-ice"))
        tap(any("guide.choices"))
        tap(any("guide.choice.2"))
        XCTAssertTrue(any("guide.previous").appears())
        tap(any("guide.previous"))
        tap(any("guide.choices"))
        tap(any("guide.choice.6"))
        capture("Care on land controls")
        tap(any("guide.links"))
        tap(any("guide.link.after-drowning"))
        tap(any("guide.choices"))
        tap(any("guide.choice.6"))
        tap(any("guide.links"))
        tap(any("guide.link.cpr-child.7"))
        XCTAssertTrue(any("guide.instruction").appears())
        XCTAssertTrue(any("guide.instruction").label.contains("7"))
        capture("Child compressions after rescue")
    }
}
