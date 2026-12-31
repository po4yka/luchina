import XCTest

@MainActor
final class FamilyFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openFamily(_ locale: String = "en-001", large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        app.openTab(1)
        XCTAssertFalse(app.buttons["family.members"].exists)
        tap(app.buttons["private.unlock"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func enter(_ value: String, in id: String) {
        let field = app.descendants(matching: .any)[id].firstMatch
        tap(field)
        field.typeText(value)
    }

    private func save() {
        let button = app.buttons["editor.save"]
        XCTAssertTrue(button.isEnabled)
        button.tap()
        XCTAssertTrue(button.disappears(timeout: 8))
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func addMember(_ name: String) {
        tap(app.buttons["family.members"])
        tap(app.buttons["member.add"])
        enter(name, in: "member.name")
        let location = app.switches["member.location"].firstMatch
        XCTAssertTrue(app.reach(location))
        XCTAssertEqual(location.value as? String ?? "0", "0")
        save()
        back()
    }

    func testReportShowsItsOriginAndAcknowledgement() {
        openFamily()
        addMember("Ben")
        app.swipeDown(velocity: .fast)
        let member = app.buttons["family.member"].firstMatch
        XCTAssertTrue(member.appears(timeout: 8))
        XCTAssertTrue(member.label.contains("Ben — Unknown"))
        tap(member)
        tap(app.buttons["status.report"])
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        tap(app.buttons["Safe"])
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        tap(app.buttons["report.source"])
        tap(app.buttons["Phone call"])
        save()
        tap(app.buttons["status.entry"].firstMatch)
        XCTAssertTrue(app.staticTexts["Source, Phone call"].appears(timeout: 8))
        XCTAssertTrue(app.staticTexts["No acknowledgement"].exists)
        for label in ["Age", "Author", "Created", "Received", "Source"] { XCTAssertTrue(app.staticTexts[label].exists, label) }
        capture("report")
        tap(app.buttons["report.acknowledge"])
        tap(app.buttons["Person 1"])
        XCTAssertTrue(app.staticTexts["No acknowledgement"].disappears(timeout: 8))
    }

    func testCommunicationDraftStaysPrivateAndSurvivesLock() {
        openFamily()
        tap(app.buttons["family.communication"])
        tap(app.buttons["comms.compose"])
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        enter("Sample Alice", in: "comms.sender")
        tap(app.buttons["comms.status"])
        tap(app.buttons["I need help"])
        enter("Sample water", in: "comms.needs")
        save()
        tap(app.buttons["comms.queue"])
        let body = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Sample water'")).firstMatch
        XCTAssertTrue(body.appears())
        XCTAssertTrue(body.label.contains("Sample Alice") && body.label.contains("UTC"))
        capture("Communication queue")
        tap(app.buttons["comms.entry"].firstMatch)
        XCTAssertTrue(app.buttons["editor.save"].appears())
        app.sendToBackground()
        app.activate()
        app.openTab(1)
        XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["family.communication"].exists || body.exists || app.buttons["editor.save"].exists)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["family.communication"])
        tap(app.buttons["comms.queue"])
        XCTAssertTrue(body.appears())
    }

    func testCommunicationRecordsAndPreview() {
        openFamily()
        tap(app.buttons["family.communication"])
        tap(app.buttons["comms.log"])
        tap(app.buttons["comms.add"])
        enter("Radio", in: "comms.method")
        enter("Sample call", in: "comms.body")
        save()
        XCTAssertTrue(app.staticTexts["Sample call"].appears())
        back()
        tap(app.buttons["comms.alerts"])
        tap(app.buttons["alert.add"])
        enter("Station", in: "alert.source")
        enter("Area A", in: "alert.area")
        enter("Test notice", in: "alert.body")
        save()
        tap(app.buttons["alert.entry"].firstMatch)
        let cancelled = app.switches["alert.cancelled"].firstMatch
        XCTAssertTrue(app.reach(cancelled))
        cancelled.flip()
        enter("Next bulletin", in: "alert.cancelSource")
        save()
        XCTAssertTrue(app.staticTexts["Test notice"].appears())
        capture("Communication alerts")
        back()
        tap(app.buttons["comms.radio"])
        tap(app.buttons["radio.add"])
        enter("Channel A", in: "radio.channel")
        enter("Call B", in: "radio.backup")
        save()
        let slot = app.buttons["radio.slot"].firstMatch
        XCTAssertTrue(slot.appears() && slot.label.contains("Call B"))
        capture("Communication radio")
        back()
        tap(app.buttons["comms.card"])
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears(timeout: 8))
        capture("Communication card")
        back()
        back()
        tap(app.buttons["comms.power"])
        XCTAssertTrue(app.descendants(matching: .any)["outage.unknown"].firstMatch.appears())
        capture("Communication power")
    }

    func testCommunicationToolsWithLargeText() {
        for locale in ["ru-GE", "en-001", "de-DE", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE", "ru-KZ"] {
            openFamily(locale, arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            tap(app.buttons["family.communication"])
            XCTAssertTrue(app.buttons["comms.compose"].appears(), locale)
            capture("Communication tools " + locale)
            XCTAssertTrue(app.reach(app.buttons["comms.power"], shortDrags: true), locale)
            capture("Communication tools end " + locale)
            app.terminate()
        }
    }

    func testContactTimeConfirmationAndPaper() {
        openFamily()
        tap(app.buttons["family.windows"])
        tap(app.buttons["window.add"])
        enter("Evening", in: "window.name")
        save()
        tap(app.buttons["rule.add"])
        enter("Go to the gate", in: "rule.action")
        save()
        capture("rules")
        back()
        XCTAssertTrue(app.descendants(matching: .any)["family.next"].firstMatch.label.contains("Evening"))
        tap(app.buttons["family.agreement"])
        tap(app.buttons["agreement.confirm"])
        XCTAssertTrue(app.buttons["agreement.confirm"].disappears(timeout: 8))
        back()
        tap(app.buttons["family.paper"])
        capture("paper-options")
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears(timeout: 8))
        XCTAssertTrue(app.buttons["paper.print"].isHittable && app.buttons["paper.share"].isHittable)
        capture("paper-preview")
        back()
        tap(app.buttons["paper.format"])
        tap(app.buttons["Wallet card"])
        tap(app.buttons["paper.preview"])
        XCTAssertTrue(app.buttons["paper.print"].appears(timeout: 8))
        capture("wallet-preview")
        back()
        back()
        tap(app.buttons["Lock"].firstMatch)
        app.openTab(1)
        XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["family.paper"].exists)
    }

    private func openContactAlarms(_ locale: String = "en-001", large: Bool = false, arguments: [String] = []) -> XCUIElement {
        openFamily(locale, large: large, arguments: arguments)
        tap(app.buttons["family.windows"])
        tap(app.buttons["window.add"])
        save()
        let toggle = app.switches["window.alarms"].firstMatch
        XCTAssertTrue(app.reach(toggle))
        return toggle
    }

    func testContactAlarmsShowTheirLastTime() {
        let until = app.staticTexts["window.alarms.until"]
        for (locale, large) in [("en-001", false), ("ru-GE", true), ("de-DE", false)] {
            let toggle = openContactAlarms(locale, large: large, arguments: ["-alarmStandIn"])
            toggle.switches.firstMatch.tap()
            XCTAssertTrue(until.appears(timeout: 8))
            capture("contact-alarms-" + locale)
            XCTAssertTrue(app.reach(toggle))
            toggle.switches.firstMatch.tap()
            XCTAssertTrue(until.disappears(timeout: 8))
        }
    }

    /// The simulator of iOS 27.3 refuses AlarmKit without a question.
    func testRefusedAlarmsStayOff() {
        let toggle = openContactAlarms()
        toggle.switches.firstMatch.tap()
        let refuse = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Don’t Allow"]
        if refuse.appears(timeout: 3) { refuse.tap() }
        let message = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "The app could not update the alarms.")).firstMatch
        XCTAssertTrue(message.appears(timeout: 8))
        XCTAssertEqual(toggle.value as? String, "0")
        capture("contact-alarms-refused")
    }

    /// The rhythm turns off Auto-Lock, so the plan is covered while it runs and locked when the guide closes.
    func testRhythmLocksFamilyScreens() {
        for start in ["member", "preview"] {
            openFamily()
            let screen = start == "member" ? app.buttons["editor.cancel"] : app.buttons["paper.share"]
            if start == "member" {
                tap(app.buttons["family.members"])
                tap(app.buttons["member.add"])
            } else {
                tap(app.buttons["family.paper"])
                tap(app.buttons["paper.preview"])
            }
            XCTAssertTrue(screen.appears(timeout: 8))
            app.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.first(where: \.isHittable)?.tap()
            tap(app.buttons["guide.cpr-adult"].firstMatch)
            let rhythm = app.buttons["guide.rhythm"]
            for _ in 0 ..< 8 where !rhythm.appears(timeout: 1) { app.buttons["guide.next"].tap() }
            tap(rhythm)
            XCTAssertTrue(app.buttons["Stop the rhythm"].appears(timeout: 4))
            capture("rhythm-over-\(start)")
            app.navigationBars.buttons.firstMatch.tap()
            // The end of the guide must not close the list of the urgent guides.
            XCTAssertTrue(app.buttons["public.close"].appears(), start)
            XCTAssertTrue(app.buttons["public.close"].stays(for: 2), start)
            app.buttons["public.close"].tap()
            XCTAssertTrue(screen.disappears(timeout: 8))
            app.openTab(1)
            XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
            capture("after-rhythm-\(start)")
        }
    }

    func testLockClosesPrintAndSharePanels() {
        let share = app.otherElements["ActivityListView"]
        let print = app.navigationBars["Options"]
        let save = app.buttons["DOCPicker.actionButton"]
        // The share sheet can open another panel above it.
        for (id, action, panel) in [("paper.share", nil, share), ("paper.print", nil, print), ("paper.share", "Print", print),
                                    ("paper.share", "Save to Files", save)] as [(String, String?, XCUIElement)] {
            openFamily()
            tap(app.buttons["family.paper"])
            tap(app.buttons["paper.preview"])
            tap(app.buttons[id])
            if let action {
                XCTAssertTrue(share.appears(timeout: 15), app.debugDescription)
                let row = app.cells[action].firstMatch
                // The activity sheet can expose the last row before it finishes moving.
                // Expand it above the home indicator and wait for a stable tap target.
                if !row.appears(timeout: 5) || !row.isHittable || row.frame.maxY > app.frame.height * 0.9 {
                    share.swipeUp()
                }
                tap(row)
            }
            XCTAssertTrue(panel.appears(timeout: 15), app.debugDescription)
            if action == "Save to Files" {
                XCTAssertEqual(save.label, "Save")
                XCTAssertTrue(app.textFields["DOCPicker.filenameTextField"].exists)
            }
            capture("before-lock-\(id)-\(action ?? "alone")")
            app.sendToBackground()
            app.activate()
            XCTAssertTrue(app.tabBars.buttons["Family"].appears(timeout: 8))
            capture("after-lock-\(id)-\(action ?? "alone")")
            XCTAssertFalse(panel.exists || share.exists || app.textFields["DOCPicker.filenameTextField"].exists)
            app.openTab(1)
            XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
        }
    }

    func testRemovalAsksFirst() {
        openFamily()
        let confirm = app.buttons["item.confirmRemove"].firstMatch
        let point = app.buttons["point.row"].firstMatch
        for useSwipe in [false, true] {
            tap(app.buttons["Add point"])
            enter("Old oak", in: "point.name")
            save()
            XCTAssertTrue(point.appears(timeout: 8))
            if useSwipe {
                point.swipeLeft(velocity: .slow)
                // A long swipe opens the question at once.
                if !confirm.appears(timeout: 2) { app.buttons["Remove"].firstMatch.tap() }
            } else {
                tap(point)
                tap(app.buttons["item.remove"])
            }
            XCTAssertTrue(confirm.appears(timeout: 8))
            capture("point-remove-\(useSwipe)")
            XCTAssertTrue(point.exists)
            confirm.tap()
            XCTAssertTrue(point.disappears(timeout: 8))
        }
        addMember("Ben")
        tap(app.buttons["family.members"])
        let members = app.buttons.matching(identifier: "member.row")
        XCTAssertTrue(members.element(boundBy: 1).appears(timeout: 8))
        tap(members.element(boundBy: 1))
        tap(app.buttons["item.remove"])
        XCTAssertTrue(confirm.appears(timeout: 8))
        confirm.tap()
        XCTAssertTrue(app.buttons["editor.cancel"].disappears(timeout: 8))
        XCTAssertEqual(members.count, 1)
        // The estimate needs one person, so the last member has no such action.
        tap(members.firstMatch)
        XCTAssertTrue(app.buttons["editor.cancel"].appears(timeout: 8))
        for _ in 0 ..< 3 { app.swipeUp() }
        XCTAssertFalse(app.buttons["item.remove"].exists)
    }

    func testFamilyScreensAtLargeText() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            openFamily(locale, large: true)
            capture("\(locale)-family-top")
            for id in ["family.windows", "family.members", "family.contacts", "family.agreement", "family.paper"] {
                tap(app.buttons[id])
                XCTAssertTrue(app.navigationBars.firstMatch.appears(timeout: 8))
                capture("\(locale)-\(id)")
                back()
            }
            // The list is now at its end, and the search for an element only goes down.
            app.swipeDown(velocity: .fast)
            tap(app.buttons["family.members"])
            tap(app.buttons["member.row"].firstMatch)
            XCTAssertTrue(app.buttons["public.urgent"].firstMatch.appears(timeout: 8))
            capture("\(locale)-member")
            app.buttons["editor.cancel"].tap()
            app.terminate()
        }
    }
}
