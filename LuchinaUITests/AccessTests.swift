import XCTest

@MainActor
final class AccessTests: XCTestCase {
    private func revealWeatherRow(_ row: XCUIElement, in app: XCUIApplication) {
        // One step can fill more than eight screens with the largest text.
        for _ in 0 ..< 48 {
            if row.exists && row.isHittable && row.frame.midY < app.frame.height * 0.85 { return }
            app.dragUp()
        }
        XCTAssertTrue(row.exists && row.isHittable)
    }

    func testWeatherFromLockedScreen() {
        continueAfterFailure = false
        for locale in ["ru-GE", "en-001", "de-DE", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE"] {
            let app = XCUIApplication()
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.appears(timeout: 15))
            urgent.tap()
            let weather = app.buttons["weather.open"]
            revealWeatherRow(weather, in: app)
            weather.tap()
            let filter = app.buttons["weather.filter"]
            revealWeatherRow(filter, in: app)
            let card = app.buttons["guide.lightning"]
            revealWeatherRow(card, in: app)
            attach(app, "Weather-\(locale)")
            card.tap()
            let next = app.buttons["guide.next"]
            XCTAssertTrue(next.appears(timeout: 10))
            attach(app, "Lightning-\(locale)")
            if locale == "ru-GE" {
                next.tap()
                let link = app.buttons["guide.link.lightning-strike"]
                revealWeatherRow(link, in: app)
                link.tap()
                revealWeatherRow(app.buttons["guide.link.cpr-adult"], in: app)
                app.navigationBars.buttons.element(boundBy: 0).tap()
                XCTAssertTrue(app.buttons["guide.previous"].appears(timeout: 10))
                revealWeatherRow(link, in: app)
            }
            app.terminate()
        }
    }

    func testUrgentBeforeSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "setup", "-AppleLanguages", "(en)"]
        app.launch()
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.appears(timeout: 12))
        urgent.tap()
        XCTAssertTrue(app.buttons["public.close"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["setup.continue"].appears(timeout: 8))
    }

    func testDisasterShortcutsWhileLocked() {
        continueAfterFailure = false
        for (locale, word) in [("en-KG", "Kyrgyzstan"), ("ru-KG", "Кыргызстан")] {
            let app = XCUIApplication()
            app.launchArguments = ["-appLocale", locale,
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.appears(timeout: 12))
            urgent.tap()
            app.findUrgentGuide("earthquake", query: locale == "ru-KG" ? "Землетрясение" : "Earthquake")
            let instruction = app.staticTexts["guide.instruction"].firstMatch
            XCTAssertTrue(instruction.appears(timeout: 8))
            XCTAssertTrue(instruction.label.contains(word))
            open(app.buttons["guide.jump.9"], in: app)
            XCTAssertTrue(app.buttons["guide.previous"].appears(timeout: 8))
            XCTAssertFalse(instruction.label.contains(word))
            app.buttons["guide.previous"].tap()
            XCTAssertTrue(app.buttons["guide.previous"].disappears(timeout: 8))
            XCTAssertTrue(instruction.label.contains(word))
            open(app.buttons["guide.link.after-earthquake"], in: app)
            XCTAssertTrue(app.buttons["guide.link.after-earthquake"].disappears(timeout: 8))
            open(app.buttons["guide.jump.3"], in: app)
            XCTAssertTrue(app.buttons["guide.previous"].appears(timeout: 8))
            XCTAssertFalse(app.buttons["inventory.add"].exists)
            app.terminate()
        }
    }

    /// Opens the hidden cards in setup and with a locked plan. It never uses the call link.
    func testUrgentGuides() {
        continueAfterFailure = false
        for (locale, language, running) in [("setup", "en", "Stop the rhythm"), ("en-GE", "en", "Stop the rhythm"), ("ru-GE", "ru", "Выключить ритм"), ("ka-GE", "ka", "რიტმის გამორთვა")] {
            let app = XCUIApplication()
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(\(language))",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.appears(timeout: 12))
            urgent.tap()
            XCTAssertTrue(app.buttons["public.close"].appears(timeout: 8))
            attach(app, "Urgent-\(locale)")
            let card = app.buttons["guide.cpr-adult"]
            open(card, in: app)
            let next = app.buttons["guide.next"]
            XCTAssertTrue(next.appears(timeout: 8))
            // A touch during the push has no effect.
            XCTAssertTrue(card.disappears(timeout: 4))
            let call = app.descendants(matching: .any)["guide.call"].firstMatch
            if locale != "setup" { XCTAssertTrue(call.isHittable && call.label.contains("112")) }
            attach(app, "CPR-\(locale)")
            for _ in 0 ..< 4 { next.tap() }
            let rhythm = app.buttons["guide.rhythm"]
            XCTAssertTrue(rhythm.appears(timeout: 4))
            // The button must be on the first screen, also with large text.
            XCTAssertTrue(rhythm.isHittable && rhythm.frame.maxY < next.frame.minY, "\(locale) \(rhythm.frame)")
            // Large text must also leave space for the instruction and the call.
            let instruction = app.staticTexts["guide.instruction"].firstMatch
            let visible = min(instruction.frame.maxY, next.frame.minY) - instruction.frame.minY
            XCTAssertGreaterThan(visible, app.frame.height * 0.2, "\(locale) \(instruction.frame)")
            if locale != "setup" { XCTAssertTrue(call.isHittable) }
            rhythm.tap()
            XCTAssertTrue(rhythm.wait(for: \.label, toEqual: running, timeout: 4))
            attach(app, "Rhythm-\(locale)")
            let disclaimer = app.staticTexts["guide.disclaimer"]
            // Translated CPR instructions take more space at accessibility sizes.
            XCTAssertTrue(app.reach(disclaimer, shortDrags: true), locale)
            XCTAssertTrue(disclaimer.isHittable, locale)
            attach(app, "Source-\(locale)")
            app.terminate()
        }
    }

    /// A landscape screen has space for a few lines only. The instruction must be there without a scroll.
    func testInstructionsFitInLandscape() {
        continueAfterFailure = false
        // A failure stops the test before a `defer`, and the next tests would start in landscape.
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        // Kazakhstan has four emergency numbers.
        for locale in ["en-GE", "ru-KZ"] {
            let app = XCUIApplication()
            app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)"]
            app.launch()
            let urgent = app.buttons["public.urgent"].firstMatch
            XCTAssertTrue(urgent.appears(timeout: 12))
            urgent.tap()
            // The adult CPR steps have the rhythm control. `open` only scrolls down, so keep the order of the list.
            for (guide, steps) in [("cpr-adult", 12), ("asthma-attack", 7)] {
                let card = app.buttons["guide.\(guide)"]
                open(card, in: app)
                let next = app.buttons["guide.next"]
                let call = app.descendants(matching: .any)["guide.call"].firstMatch
                XCTAssertTrue(next.appears(timeout: 8))
                XCTAssertTrue(card.disappears(timeout: 4))
                for step in 1 ... steps {
                    let instruction = app.staticTexts["guide.instruction"].firstMatch
                    XCTAssertTrue(instruction.appears(timeout: 4))
                    attach(app, "Landscape-\(locale)-\(guide)-\(step)")
                    // A long step can continue below. Two lines must be there.
                    XCTAssertLessThanOrEqual(min(instruction.frame.maxY, instruction.frame.minY + 60), next.frame.minY, "\(locale) \(guide) \(step)")
                    XCTAssertTrue(call.isHittable)
                    if step < steps { next.tap() }
                }
                if locale == "ru-KZ", guide == "asthma-attack" {
                    // Never touch a number.
                    call.tap()
                    for number in ["112", "101", "102", "103"] {
                        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Позвонить \(number) ")).firstMatch.appears(timeout: 4), number)
                    }
                    attach(app, "Call-menu")
                } else {
                    app.navigationBars.buttons.firstMatch.tap()
                }
            }
            app.terminate()
        }
    }

    /// A call sends the app to the background. The same step must open again, and the private plan must be locked.
    func testGuideReturnsAfterACall() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-GE", "-AppleLanguages", "(en)"]
        app.launch()
        let urgent = app.buttons["public.urgent"].firstMatch
        XCTAssertTrue(urgent.appears(timeout: 12))
        urgent.tap()
        app.openBurnsFromUrgent()
        let timer = app.buttons["guide.timer"]
        open(timer, in: app)
        XCTAssertTrue(app.buttons["Stop the timer"].appears(timeout: 4))
        app.buttons["guide.next"].tap()
        attach(app, "Burns-chemical")
        for _ in 0 ..< 2 {
            XCTAssertTrue(app.secondStep.appears(timeout: 4))
            app.sendToBackground()
            app.activate()
            XCTAssertTrue(app.secondStep.appears(timeout: 8))
        }
        app.buttons["guide.previous"].tap()
        // The text of the first step can fill the screen above the timer.
        XCTAssertTrue(reveal(app.buttons["Stop the timer"], in: app).exists)
        attach(app, "Burns-timer")
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 8))
        // A closed guide does not come back.
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["guide.next"].exists)
    }

    /// The search field, the tab bar and the step buttons cover the bottom of a list.
    private func open(_ button: XCUIElement, in app: XCUIApplication) {
        _ = button.appears(timeout: 4)
        // In landscape, the list of guides is longer than 20 drags.
        for _ in 0 ..< 60 where !(button.exists && button.frame.midY < app.frame.height * 0.75) {
            app.dragUp()
        }
        button.tap()
    }

    func testRhythmLocksAnOpenPlan() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-001", "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        app.launch()
        let supplies = app.tabBars.buttons["Supplies"]
        let add = app.buttons["inventory.add"]
        for start in ["guides", "batch", "status"] {
            XCTAssertTrue(supplies.appears(timeout: 12))
            if start == "status" {
                app.tabBars.buttons["Now"].tap()
            } else {
                supplies.tap()
                app.buttons["private.unlock"].tap()
                XCTAssertTrue(app.buttons["private.unlock"].disappears(timeout: 8))
            }
            if start != "guides" {
                // The status button also unlocks the plan.
                open(start == "batch" ? add : app.buttons["now.safe"], in: app)
                XCTAssertTrue(app.buttons["editor.cancel"].appears(timeout: 8))
                app.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.first(where: \.isHittable)?.tap()
            } else {
                app.tabBars.buttons["Guides"].tap()
            }
            let card = app.buttons["guide.cpr-adult"].firstMatch
            open(card, in: app)
            for _ in 0 ..< 4 { app.buttons["guide.next"].tap() }
            let rhythm = app.buttons["guide.rhythm"]
            open(rhythm, in: app)
            // The card must stay open while the rhythm runs.
            XCTAssertTrue(app.buttons["Stop the rhythm"].appears(timeout: 4))
            if start != "guides" {
                app.navigationBars.buttons.firstMatch.tap()
                XCTAssertTrue(app.buttons["public.close"].appears(), start)
                XCTAssertTrue(app.buttons["public.close"].stays(for: 2), start)
                app.buttons["public.close"].tap()
                XCTAssertTrue(app.buttons["editor.cancel"].disappears(timeout: 8))
            }
            supplies.tap()
            XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
            XCTAssertFalse(add.exists)
        }
    }

    func testLockedSuppliesAndUrgentAccess() {
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", "en-001", "-AppleLanguages", "(en)"]
        app.launch()
        let supplies = app.tabBars.buttons["Supplies"]
        XCTAssertTrue(supplies.appears(timeout: 12))
        supplies.tap()
        XCTAssertTrue(app.buttons["private.unlock"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        app.buttons["public.urgent"].firstMatch.tap()
        XCTAssertTrue(app.buttons["public.close"].appears(timeout: 8))
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
    }

    private func openTools(_ locale: String = "en-001", arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)"] + arguments
        app.launch()
        let tools = app.buttons["now.tools"]
        XCTAssertTrue(app.buttons["now.mode"].appears(timeout: 12))
        for _ in 0 ..< 5 where !(tools.exists && tools.isHittable) { app.swipeUp() }
        tools.tap()
        return app
    }

    func testToolsHideMissingHardware() {
        let app = openTools()
        XCTAssertTrue(app.navigationBars["Tools"].appears(timeout: 8))
        // The simulator has a speaker and no light, compass, barometer or motion sensor.
        XCTAssertTrue(app.buttons["tool.whistle"].exists)
        for tool in ["light", "compass", "pressure", "measure"] {
            XCTAssertFalse(app.buttons["tool.\(tool)"].exists, tool)
        }
    }

    func testLockedShelterTimerSurvivesRelaunch() {
        let arguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        // Each language after the first finds the timer of the previous launch, so three launches check two relaunches.
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: arguments)
            open("tool.shelter", in: app)
            let start = app.buttons["shelter.start"]
            let stop = app.buttons["shelter.stop"]
            let elapsed = app.descendants(matching: .any)["shelter.elapsed"].firstMatch
            if locale == "en-001" {
                // An earlier failed run can leave a timer.
                if !start.appears() { stopTimer(stop, in: app) }
            } else {
                XCTAssertTrue(elapsed.appears())
                XCTAssertFalse(start.exists)
                stopTimer(stop, in: app)
            }
            XCTAssertTrue(start.appears())
            attach(app, "Shelter-start-\(locale)")
            start.tap()
            XCTAssertTrue(elapsed.appears())
            attach(app, "Shelter-\(locale)")
            if locale == "en-001" {
                for warning in ["Follow local authorities and official broadcasts over this app.",
                                "The end of a period does not mean that it is safe to go outside. Check official instructions."] {
                    XCTAssertTrue(app.staticTexts[warning].exists, warning)
                }
            }
            if locale == "ka-GE" { stopTimer(stop, in: app) }
            app.terminate()
        }
    }

    private func stopTimer(_ stop: XCUIElement, in app: XCUIApplication) {
        reveal(stop, in: app).tap()
        let confirm = app.buttons["shelter.stop.confirm"].firstMatch
        XCTAssertTrue(confirm.appears())
        confirm.tap()
        XCTAssertTrue(stop.disappears())
        for _ in 0 ..< 3 where !app.buttons["shelter.start"].isHittable { app.swipeDown() }
    }

    private func open(_ identifier: String, in app: XCUIApplication) {
        reveal(app.buttons[identifier].firstMatch, in: app).tap()
    }

    func testLockedLightControls() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: [
                "-simulateLight", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL",
            ])
            XCTAssertEqual(app.tabBars.buttons.count, 5)
            let tool = app.buttons["tool.light"]
            XCTAssertTrue(tool.appears(timeout: 8))
            attach(app, "Tools-\(locale)")
            tool.tap()
            let steady = app.switches["light.steady"].firstMatch
            let sos = app.switches["light.sos"].firstMatch
            XCTAssertTrue(steady.appears(timeout: 8))
            flip(steady, in: app)
            XCTAssertTrue(steady.shows("1"))
            attach(app, "Light-\(locale)")
            flip(sos, in: app)
            XCTAssertTrue(sos.shows("1"))
            attach(app, "SOS-\(locale)")
            // The urgent sheet covers the tool and does not stop the signal.
            app.buttons["public.urgent"].firstMatch.tap()
            XCTAssertTrue(app.buttons["public.close"].appears(timeout: 8))
            app.buttons["public.close"].tap()
            XCTAssertTrue(app.buttons["public.close"].disappears(timeout: 8))
            XCTAssertEqual(sos.value as? String, "1")
            flip(sos, in: app)
            XCTAssertTrue(sos.shows("0"))
            app.swipeDown()
            XCTAssertEqual(steady.value as? String, "0")
            app.terminate()
        }
    }

    private let largeText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]

    @discardableResult
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        for _ in 0 ..< 24 {
            if element.exists || element.appears(timeout: 1), element.isHittable { break }
            app.dragUp()
        }
        XCTAssertTrue(element.exists, element.description)
        return element
    }

    func testLockedWhistleAndMorse() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: ["-whistleWarningAccepted", "NO"] + largeText)
            open("tool.whistle", in: app)
            let whistle = app.buttons["whistle.toggle"]
            let start = reveal(whistle, in: app).label
            attach(app, "Whistle-\(locale)")
            whistle.tap()
            // The warning comes before the first sound. The second button cancels.
            XCTAssertTrue(app.alerts.firstMatch.appears())
            attach(app, "Whistle-warning-\(locale)")
            app.alerts.buttons.element(boundBy: 1).tap()
            XCTAssertTrue(app.alerts.firstMatch.disappears())
            XCTAssertEqual(whistle.label, start)
            app.navigationBars.buttons.element(boundBy: 0).tap()

            open("tool.morse", in: app)
            let text = app.descendants(matching: .any)["morse.text"].firstMatch
            reveal(text, in: app).tap()
            text.typeText("SOS!")
            XCTAssertTrue(app.descendants(matching: .any)["morse.unsupported"].firstMatch.appears())
            attach(app, "Morse-unsupported-\(locale)")
            text.typeText(XCUIKeyboardKey.delete.rawValue)
            XCTAssertTrue(app.descendants(matching: .any)["morse.unsupported"].firstMatch.disappears())
            XCTAssertTrue(reveal(app.buttons["morse.send"], in: app).isEnabled)
            attach(app, "Morse-\(locale)")
            app.terminate()
        }
    }

    func testSoundStopsWithOneActionAndWhenTheUserLeaves() {
        let app = openTools(arguments: ["-whistleWarningAccepted", "NO", "-simulateSound", "YES"])
        open("tool.whistle", in: app)
        let whistle = app.buttons["whistle.toggle"]
        reveal(whistle, in: app).tap()
        app.alerts.buttons["Start the whistle"].tap()
        XCTAssertTrue(app.buttons["Stop the whistle"].appears())
        whistle.tap()
        XCTAssertTrue(app.buttons["Start the whistle"].appears())

        // The Urgent sheet covers the stop button.
        whistle.tap()
        XCTAssertTrue(app.buttons["Stop the whistle"].appears())
        app.buttons["public.urgent"].firstMatch.tap()
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["Start the whistle"].appears())

        whistle.tap()
        XCTAssertTrue(app.buttons["Stop the whistle"].appears())
        app.tabBars.buttons.element(boundBy: 4).tap()
        app.tabBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Start the whistle"].appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()

        open("tool.morse", in: app)
        let text = app.descendants(matching: .any)["morse.text"].firstMatch
        reveal(text, in: app).tap()
        text.typeText("SOS")
        let send = app.buttons["morse.send"]
        reveal(send, in: app).tap()
        XCTAssertTrue(app.buttons["Stop"].appears())
        app.buttons["public.urgent"].firstMatch.tap()
        app.buttons["public.close"].tap()
        XCTAssertTrue(app.buttons["Send"].appears())
    }

    /// The rhythm in the Urgent sheet and the tool below it must not stop each other.
    func testRhythmRunsOverATool() {
        let app = openTools(arguments: ["-simulateLight", "-simulateSound", "YES", "-simulateSensors", "on"])
        func runRhythm() {
            app.buttons["public.urgent"].firstMatch.tap()
            open(app.buttons["guide.cpr-adult"].firstMatch, in: app)
            let rhythm = app.buttons["guide.rhythm"]
            // A tap during the transition between steps can have no effect.
            for _ in 0 ..< 8 where !rhythm.appears(timeout: 1) { app.buttons["guide.next"].tap() }
            open(rhythm, in: app)
            XCTAssertTrue(app.buttons["Stop the rhythm"].appears())
            // The tools update during this time.
            XCTAssertFalse(app.buttons["Start the rhythm"].appears(timeout: 3))
            XCTAssertTrue(app.buttons["Stop the rhythm"].exists)
            // Wait for the end of the animation. Without the wait, a second tap closes Urgent.
            for _ in 0 ..< 3 where !app.buttons["public.close"].appears(timeout: 2) { app.navigationBars.buttons.firstMatch.tap() }
            app.buttons["public.close"].tap()
            XCTAssertTrue(app.buttons["public.close"].disappears())
        }

        open("tool.compass", in: app)
        XCTAssertTrue(app.staticTexts["compass.bearing"].appears())
        runRhythm()
        XCTAssertTrue(app.staticTexts["compass.bearing"].appears())
        app.navigationBars.buttons.element(boundBy: 0).tap()

        open("tool.morse", in: app)
        let text = app.descendants(matching: .any)["morse.text"].firstMatch
        reveal(text, in: app).tap()
        text.typeText("SOS")
        reveal(app.buttons["morse.send"], in: app).tap()
        XCTAssertTrue(app.buttons["Stop"].appears())
        runRhythm()
        // Urgent stops only the sound. The light continues.
        XCTAssertTrue(app.buttons["Stop"].appears())
        app.buttons["morse.send"].tap()
        XCTAssertTrue(app.buttons["Send"].appears())
    }

    func testLockedSensorTools() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: ["-simulateSensors", "on"] + largeText)
            for (tool, element) in [("compass", "compass.bearing"), ("pressure", "pressure.value"), ("measure", "measure.base")] {
                open("tool.\(tool)", in: app)
                reveal(app.descendants(matching: .any)[element].firstMatch, in: app)
                attach(app, "\(tool)-\(locale)")
                app.swipeUp()
                attach(app, "\(tool)-2-\(locale)")
                app.navigationBars.buttons.element(boundBy: 0).tap()
            }
            app.terminate()
        }
    }

    func testRefusedSensorsExplainWhatWorks() {
        let app = openTools(arguments: ["-simulateSensors", "denied"])
        open("tool.compass", in: app)
        reveal(app.staticTexts["compass.denied"], in: app)
        XCTAssertTrue(app.staticTexts["From magnetic north"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        open("tool.pressure", in: app)
        reveal(app.staticTexts["pressure.denied"], in: app)
    }

    func testLockedStormAndUnits() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: largeText)
            open("tool.storm", in: app)
            XCTAssertTrue(app.descendants(matching: .any)["storm.warning"].firstMatch.appears())
            let button = app.buttons["storm.toggle"]
            reveal(button, in: app).tap()
            attach(app, "Storm-delay-\(locale)")
            button.tap()
            let distance = app.descendants(matching: .any)["storm.distance"].firstMatch
            XCTAssertTrue(distance.appears() && distance.isHittable, locale)
            attach(app, "Storm-\(locale)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            open("tool.units", in: app)
            let value = app.descendants(matching: .any)["units.value"].firstMatch
            reveal(value, in: app)
            attach(app, "Units-\(locale)")
            value.tap()
            value.typeText("x")
            reveal(app.descendants(matching: .any)["units.invalid"].firstMatch, in: app)
            app.terminate()
        }
    }

    func testLockedFridgeToolSurvivesRelaunch() {
        // Each language after the first finds the entry of the previous launch.
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            let app = openTools(locale, arguments: largeText)
            open("tool.fridge", in: app)
            XCTAssertTrue(app.descendants(matching: .any)["fridge.warning"].firstMatch.appears())
            let start = app.buttons["fridge.start"]
            let clear = app.buttons["fridge.clear"]
            if locale == "en-001" {
                // An earlier failed run can leave an entry.
                if !start.exists { clearFridge(clear, in: app) }
                attach(app, "Fridge-start-\(locale)")
                reveal(start, in: app).tap()
                reveal(app.buttons["fridge.door"].firstMatch, in: app).tap()
                app.buttons["Stayed closed"].firstMatch.tap()
            }
            let fridge = app.descendants(matching: .any)["fridge.fridge"].firstMatch
            reveal(fridge, in: app)
            if locale == "en-001" { XCTAssertTrue(fridge.label.contains("Time left"), fridge.label) }
            attach(app, "Fridge-\(locale)")
            let freezer = app.descendants(matching: .any)["fridge.freezer"].firstMatch
            reveal(freezer, in: app)
            if locale == "en-001" { XCTAssertTrue(freezer.label.contains("The time left is not known"), freezer.label) }
            attach(app, "Freezer-\(locale)")
            if locale == "ka-GE" { clearFridge(clear, in: app) }
            if locale == "ru-GE" {
                for guide in ["fridge-without-power", "food-after-power-cut"] {
                    open("guide.link.\(guide)", in: app)
                    reveal(app.buttons["guide.tool.fridge"].firstMatch, in: app)
                    attach(app, "Guide-\(guide)")
                    app.navigationBars.buttons.element(boundBy: 0).tap()
                }
            }
            app.terminate()
        }
    }

    private func clearFridge(_ clear: XCUIElement, in app: XCUIApplication) {
        reveal(clear, in: app).tap()
        let confirm = app.buttons["fridge.clear.confirm"].firstMatch
        XCTAssertTrue(confirm.appears())
        confirm.tap()
        XCTAssertTrue(clear.disappears())
        for _ in 0 ..< 5 where !app.buttons["fridge.start"].isHittable { app.swipeDown() }
    }

    private func flip(_ toggle: XCUIElement, in app: XCUIApplication) {
        for _ in 0 ..< 5 where !(toggle.exists && toggle.isHittable) { app.swipeUp(velocity: .slow) }
        toggle.flip()
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

@MainActor
final class InventoryFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func openInventory(_ locale: String = "en-001", large: Bool = false, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"] + arguments
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        tap(app.tabBars.buttons.element(boundBy: 2))
        tap(app.buttons["private.unlock"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if element.appears(timeout: 6) && element.becomesHittable(timeout: 1) {
            element.tap()
            return
        }
        for _ in 0 ..< 3 {
            app.swipeUp()
            if element.exists && element.isHittable { break }
        }
        XCTAssertTrue(element.exists, file: file, line: line)
        XCTAssertTrue(element.isHittable, file: file, line: line)
        element.tap()
    }

    private func enter(_ value: String, in id: String) {
        let field = app.descendants(matching: .any)[id].firstMatch
        tap(field)
        field.typeText(value)
    }

    private func save() {
        let button = app.buttons["editor.save"]
        tap(button)
        XCTAssertTrue(button.disappears())
    }

    private func back() {
        tap(app.navigationBars.buttons.element(boundBy: 0))
    }

    func testInventoryPurchaseAndReopen() {
        openInventory()
        let water = app.buttons["inventory.category.water"]
        tap(water)
        enter("2", in: "rate.person.0")
        save()
        XCTAssertTrue(water.label.contains("Add batch"))
        tap(water)
        enter("0", in: "batch.quantity")
        save()
        tap(app.buttons["Shopping list"])
        let suggestion = app.buttons["purchase.suggestion"]
        tap(suggestion)
        enter("5", in: "purchase.cost")
        save()
        back()
        tap(app.buttons["Set target"])
        tap(app.buttons["target.7"])
        save()
        tap(app.buttons["Shopping list"])
        XCTAssertTrue(suggestion.appears())
        XCTAssertTrue(suggestion.label.contains("8 L"))
        XCTAssertTrue(app.buttons["purchase.saved"].label.contains("6 L"))
        tap(app.buttons["Share list"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '6 L' AND label CONTAINS '8 L'")).firstMatch.appears())
        back()
        tap(app.buttons["Mark as bought"].firstMatch)
        tap(app.buttons["Add to inventory"])
        save()
        XCTAssertTrue(suggestion.appears())
        XCTAssertTrue(suggestion.label.contains("8 L"))
        back()
        tap(app.buttons["Lock"])
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertFalse(water.exists)
        tap(app.buttons["private.unlock"])
        XCTAssertTrue(water.appears())
        XCTAssertTrue(water.label.contains("8 L"))
        tap(app.buttons["Items and history"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS '6 L'")).firstMatch)
        tap(app.buttons["Use or discard"])
        enter("1", in: "withdraw.quantity")
        save()
        XCTAssertTrue(app.descendants(matching: .any)["movement.use"].firstMatch.appears())
        back()
        back()
        XCTAssertTrue(water.label.contains("9 L"))
    }

    func testFoodBatchOpensWithCorrectUnit() {
        openInventory()
        let food = app.buttons["inventory.category.food"]
        tap(food)
        enter("3", in: "rate.person.0")
        save()
        tap(food)
        XCTAssertTrue(app.navigationBars["Add batch"].appears())
        let field = app.descendants(matching: .any)["batch.quantity"].firstMatch
        XCTAssertTrue(field.label.contains("servings"))
        enter("4", in: "batch.quantity")
        save()
        XCTAssertTrue(food.label.contains("5 servings"))
    }

    func testBackupAndRestoreControls() {
        openInventory()
        tap(app.buttons["Backup and restore"])
        let verify = app.buttons["Choose and verify file"]
        XCTAssertTrue(verify.appears())
        XCTAssertFalse(verify.isEnabled)
        tap(app.buttons["Create backup"])
        let export = app.buttons["Save encrypted file"]
        XCTAssertTrue(export.appears())
        XCTAssertFalse(export.isEnabled)
        tap(app.buttons["Cancel"])
        XCTAssertTrue(app.buttons["Create backup"].appears())
        XCTAssertFalse(export.exists)
        XCTAssertFalse(app.buttons["Replace plan"].exists)
    }

    private func enterMedicineField(_ value: String, in id: String) {
        let field = app.textFields[id].firstMatch
        // Scroll inside the form above the keyboard. A full swipe can skip a lazy row.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.54))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.27))
        // The keyboard exists before it is on the screen. Then it covers a field that is visible now.
        _ = app.keyboards.firstMatch.becomesHittable(timeout: 5)
        // Do not stop at the first visible field, because a late keyboard can still cover it.
        for _ in 0 ..< 8 where !field.becomesHittable(timeout: 0.5) {
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(field.becomesHittable(timeout: 4), id)
        field.tap()
        field.typeText(value)
    }

    func testMedicineCabinetSurvivesLockAndSupportsRemoval() {
        openInventory()
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        enter("Sample", in: "medicine.name")
        enter("00123", in: "medicine.code")
        save()
        let record = app.buttons["cabinet.record"].firstMatch
        tap(record)
        XCTAssertTrue(app.staticTexts["00123"].appears())
        tap(app.buttons["cabinet.edit"])
        enterMedicineField("0", in: "medicine.quantity")
        save()
        XCTAssertTrue(app.staticTexts["Replenish stock"].appears())
        back()
        back()
        tap(app.buttons["Lock"])
        XCTAssertFalse(app.staticTexts["Sample"].exists)
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertFalse(app.buttons["cabinet.open"].exists)
        tap(app.buttons["private.unlock"])
        tap(app.buttons["cabinet.open"])
        XCTAssertTrue(record.appears())
        XCTAssertTrue(record.label.contains("Sample"))
        XCTAssertTrue(record.label.contains("Replenish stock"))
        tap(record)
        tap(app.buttons["cabinet.remove"])
        let confirm = app.sheets.buttons["cabinet.confirmRemove"].firstMatch
        XCTAssertTrue(confirm.appears())
        confirm.tap()
        XCTAssertTrue(record.disappears())
        XCTAssertTrue(app.buttons["cabinet.add"].appears())
    }

    func testLightLocksTheOpenPlan() {
        openInventory(arguments: ["-simulateLight"])
        tap(app.buttons["cabinet.open"])
        XCTAssertTrue(app.buttons["cabinet.add"].appears())
        tap(app.tabBars.buttons["Now"])
        tap(app.buttons["now.tools"])
        tap(app.buttons["tool.light"])
        let light = app.switches["light.steady"].firstMatch
        XCTAssertTrue(light.appears())
        light.flip()
        XCTAssertTrue(light.becomesHittable(timeout: 4))
        XCTAssertTrue(light.shows("1"))
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertTrue(app.buttons["private.unlock"].appears())
        XCTAssertFalse(app.buttons["cabinet.add"].exists)
    }

    func testUnconfirmedGenericNameAndCancelledEdit() {
        openInventory("en-DE")
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        enter("Sample", in: "medicine.name")
        enterMedicineField("Label", in: "medicine.generic")
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        let toggle = app.switches["medicine.confirmGeneric"].firstMatch
        XCTAssertTrue(toggle.appears())
        toggle.flip()
        save()
        tap(app.buttons["cabinet.record"].firstMatch)
        // The form loads the saved values. That is not a change, so Cancel does not ask.
        tap(app.buttons["cabinet.edit"])
        tap(app.buttons["editor.cancel"])
        XCTAssertTrue(app.buttons["editor.save"].disappears())
        tap(app.buttons["cabinet.edit"])
        enterMedicineField("X", in: "medicine.generic")
        XCTAssertFalse(app.buttons["editor.save"].isEnabled)
        tap(app.buttons["editor.cancel"])
        tap(app.buttons["editor.discard"].firstMatch)
        XCTAssertTrue(app.buttons["editor.save"].disappears())
        XCTAssertTrue(app.staticTexts["Label"].appears())
    }

    private func swipeFormDown() {
        let bar = app.navigationBars.containing(.button, identifier: "editor.cancel").firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        bar.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
    }

    func testDraftAsksBeforeItCloses() {
        openInventory()
        let water = app.buttons["inventory.category.water"]
        let save = app.buttons["editor.save"]
        let discard = app.buttons["editor.discard"].firstMatch
        tap(water)
        XCTAssertTrue(save.appears())
        let urgent = app.buttons.matching(identifier: "public.urgent").allElementsBoundByIndex.first { $0.frame.midY > app.frame.height / 2 }
        XCTAssertGreaterThanOrEqual(urgent?.frame.height ?? 0, 44)
        // An unchanged form closes without a question.
        swipeFormDown()
        XCTAssertTrue(save.disappears())

        tap(water)
        let field = app.descendants(matching: .any)["rate.person.0"].firstMatch
        XCTAssertTrue(field.appears())
        // The label above the field also starts the entry.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: -0.8)).tap()
        field.typeText("2")
        swipeFormDown()
        XCTAssertTrue(save.stays(for: 2))
        XCTAssertEqual(field.value as? String, "2")
        tap(app.buttons["editor.cancel"])
        XCTAssertTrue(discard.appears())
        // A touch outside the question keeps the draft.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(discard.disappears())
        XCTAssertEqual(field.value as? String, "2")
        tap(app.buttons["editor.cancel"])
        XCTAssertTrue(discard.appears())
        attach("Discard-cancel")
        discard.tap()
        XCTAssertTrue(save.disappears())
        XCTAssertTrue(water.label.contains("Not set"))
        // A save closes the form without a question.
        tap(water)
        enter("2", in: "rate.person.0")
        self.save()
        XCTAssertFalse(discard.exists)
        // This form loads its values after it opens.
        tap(water)
        XCTAssertTrue(app.descendants(matching: .any)["batch.quantity"].firstMatch.appears())
        swipeFormDown()
        XCTAssertTrue(save.disappears())
        // A lock closes the form and its question.
        tap(water)
        enter("6", in: "batch.quantity")
        tap(app.buttons["editor.cancel"])
        XCTAssertTrue(discard.appears())
        app.sendToBackground()
        app.activate()
        XCTAssertTrue(app.buttons["now.mode"].appears())
        XCTAssertFalse(discard.exists || save.exists)
        tap(app.tabBars.buttons["Supplies"])
        XCTAssertTrue(app.buttons["private.unlock"].appears())
    }

    func testSummaryLinksOpenOneScreen() {
        openInventory()
        tap(app.buttons["inventory.category.water"])
        enter("2", in: "rate.person.0")
        save()
        tap(app.buttons["inventory.category.water"])
        enter("0", in: "batch.quantity")
        save()
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        enter("Sample", in: "medicine.name")
        enterMedicineField("0", in: "medicine.quantity")
        save()
        tap(app.tabBars.buttons["Now"])
        for (link, title) in [("now.shopping", "Shopping list"), ("now.medicines", "Medicine cabinet")] {
            tap(app.buttons[link])
            XCTAssertTrue(app.navigationBars[title].appears())
            attach(link)
            back()
            // One step back must show the summary again.
            XCTAssertTrue(app.buttons[link].appears(), link)
        }
        tap(app.buttons["now.shopping"])
        tap(app.buttons["purchase.suggestion"])
        save()
        XCTAssertGreaterThanOrEqual(app.buttons["purchase.toggle"].firstMatch.frame.height, 44)
        attach("Purchase")
    }

    func testBatchRemovalAsksFirst() {
        openInventory()
        let water = app.buttons["inventory.category.water"]
        tap(water)
        enter("2", in: "rate.person.0")
        save()
        tap(water)
        enter("6", in: "batch.quantity")
        save()
        XCTAssertFalse(water.label.contains("Add batch"))
        tap(app.buttons["Items and history"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS '6 L'")).firstMatch)
        tap(app.buttons["item.remove"])
        let confirm = app.buttons["item.confirmRemove"].firstMatch
        XCTAssertTrue(confirm.appears())
        attach("Batch-remove")
        confirm.tap()
        XCTAssertTrue(app.navigationBars["Items and history"].appears())
        back()
        // Without a batch the quantity is missing. It is not zero.
        XCTAssertTrue(water.appears())
        XCTAssertTrue(water.label.contains("Add batch"), water.label)
    }

    func testOutageShowsOnlySavedStorageNotes() {
        openInventory()
        tap(app.buttons["cabinet.open"])
        tap(app.buttons["cabinet.add"])
        enter("Example", in: "medicine.name")
        enterMedicineField("Test shelf", in: "medicine.storage")
        save()
        tap(app.tabBars.buttons["Now"])
        tap(app.buttons["now.mode"])
        tap(app.buttons["Power outage"])
        tap(app.buttons["cabinet.outage"])
        let row = app.buttons["cabinet.record"].firstMatch
        XCTAssertTrue(row.appears())
        XCTAssertTrue(row.label.contains("Test shelf"))
    }

    // One launch for each language covers both large text forms. A launch is the slowest step on the CI runner.
    func testLargeTextEntryAcrossLanguages() {
        for locale in ["ru-GE", "en-DE", "fr-FR", "es-ES", "it-IT", "de-AT", "pl-PL", "uk-UA", "ka-GE"] {
            openInventory(locale, large: true)
            XCTAssertTrue(app.buttons["private.unlock"].disappears())
            tap(app.buttons["cabinet.open"])
            tap(app.buttons["cabinet.add"])
            XCTAssertTrue(app.descendants(matching: .any)["medicine.name"].firstMatch.appears())
            XCTAssertFalse(app.buttons["editor.save"].isEnabled)
            attach("Medicine-\(locale)")
            enter("Sample", in: "medicine.name")
            save()
            XCTAssertTrue(app.buttons["cabinet.record"].firstMatch.appears())
            back()

            let water = app.buttons["inventory.category.water"]
            XCTAssertTrue(app.buttons["cabinet.open"].appears())
            if !water.exists || water.frame.midY > app.frame.height * 0.75 {
                app.swipeUp(velocity: .slow)
            }
            tap(water)
            enter("1", in: "rate.person.0")
            save()
            tap(water)
            // The camera and recognition notes fill the first screen in some languages.
            let quantity = app.descendants(matching: .any)["batch.quantity"].firstMatch
            XCTAssertTrue(app.reach(quantity, shortDrags: true), locale)
            XCTAssertFalse(app.buttons["editor.save"].isEnabled)
            attach("Batch-\(locale)")
            enter("1", in: "batch.quantity")
            save()
            XCTAssertTrue(water.appears())
        }
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

extension XCUIElement {
    // The wait methods take a second even if the condition is already true.
    func appears(timeout: TimeInterval = 8) -> Bool { exists || waitForExistence(timeout: timeout) }
    // wait(for: \.isHittable) fails the test if it reads an element while the screen moves.
    func becomesHittable(timeout: TimeInterval) -> Bool {
        let end = Date(timeIntervalSinceNow: timeout)
        repeat {
            if exists && isHittable { return true }
            Thread.sleep(forTimeInterval: 0.2)
        } while Date() < end
        return false
    }

    func disappears(timeout: TimeInterval = 8) -> Bool { !exists || waitForNonExistence(timeout: timeout) }
    /// An animation can hide an element for a moment, so this reads it only at the end.
    func stays(for seconds: TimeInterval) -> Bool {
        Thread.sleep(forTimeInterval: seconds)
        return exists
    }
    /// Moves a switch. A row is also a switch, and its control is at the trailing edge.
    /// A tap is only 50 ms long. UIKit can ignore it if the app is busy during this time, so this holds longer, as a finger does.
    func flip() { coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).press(forDuration: 0.2) }
    /// The new value can come after the tap.
    func shows(_ value: String, timeout: TimeInterval = 8) -> Bool {
        let change = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: self)
        return XCTWaiter.wait(for: [change], timeout: timeout) == .completed
    }
}

extension XCUIApplication {
    /// The position of Burns changes when the catalog gets more urgent guides.
    func openBurnsFromUrgent(file: StaticString = #filePath, line: UInt = #line) {
        findUrgentGuide("burns", query: "burns", file: file, line: line)
        XCTAssertTrue(buttons["guide.next"].appears(), file: file, line: line)
    }

    func findUrgentGuide(_ id: String, query: String, file: StaticString = #filePath, line: UInt = #line) {
        let field = searchFields.firstMatch
        XCTAssertTrue(field.becomesHittable(timeout: 8), file: file, line: line)
        field.tap()
        XCTAssertTrue(keyboards.firstMatch.appears(), file: file, line: line)
        field.typeText(query + "\n")
        let card = buttons["guide.\(id)"].firstMatch
        XCTAssertTrue(card.becomesHittable(timeout: 8), file: file, line: line)
        card.tap()
        XCTAssertTrue(card.disappears(), file: file, line: line)
    }

    /// The second step of a guide with any number of steps.
    var secondStep: XCUIElement {
        navigationBars.matching(NSPredicate(format: "identifier BEGINSWITH 'Step 2 of '")).firstMatch
    }

    /// Scrolls down until a tap can reach the element.
    func reach(_ element: XCUIElement, shortDrags: Bool = false) -> Bool {
        _ = element.appears(timeout: 4)
        // The list of all guides is long.
        for swipes in 0 ... 40 {
            if swipes > 0 {
                if shortDrags { dragUp() } else { scrollDown() }
            }
            // The list still moves after XCTest reports that the app is idle.
            let end = Date(timeIntervalSinceNow: 5)
            var frame = CGRect.null
            while element.exists, element.frame != frame, Date() < end { frame = element.frame }
            if element.exists, element.isHittable, !isCovered(element) { return true }
        }
        return false
    }

    /// A large row can extend past both bars. Tap the middle of the part between them.
    func tapVisibleRow(_ row: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let top = navigationBars.firstMatch.frame.maxY
        // XCTest reports a row behind the navigation bar as hittable, and `reach` only scrolls to later rows.
        for _ in 0 ..< 8 where !(row.exists && row.frame.maxY > top + 44) { swipeDown() }
        XCTAssertTrue(reach(row, shortDrags: true), file: file, line: line)
        let bottom = tabBars.firstMatch.frame.minY
        let bounds = row.frame
        let visible = bounds.intersection(CGRect(x: frame.minX, y: top, width: frame.width, height: bottom - top))
        guard !visible.isEmpty else { return XCTFail("The row is outside the list", file: file, line: line) }
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: (visible.midY - bounds.minY) / bounds.height)).tap()
    }

    func dismissEditorKeyboard(file: StaticString = #filePath, line: UInt = #line) {
        // Drag the keyboard down from the form, above the fixed Urgent button.
        let keyboard = keyboards.firstMatch
        // On some computers the keyboard hides while XCTest types. The first touch only shows it again.
        for _ in 0 ..< 3 where keyboard.exists {
            let top = coordinate(withNormalizedOffset: .zero)
            top.withOffset(CGVector(dx: frame.midX, dy: keyboard.frame.minY * 0.65)).press(
                forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
            if keyboard.disappears(timeout: 3) { return }
        }
        XCTAssertFalse(keyboard.exists, file: file, line: line)
    }

    /// The tabs are in the bar, so `reach` reports them as covered.
    func openTab(_ index: Int, file: StaticString = #filePath, line: UInt = #line) {
        let tab = tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(tab.appears() && tab.becomesHittable(timeout: 4), "\(tab)", file: file, line: line)
        tab.tap()
    }

    /// Moves a list by less than a third of the screen. A slow computer can take a full swipe as a tap on a row,
    /// and a full swipe can move the first card above the screen.
    func dragUp() {
        coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(
            forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)),
            withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    /// On a small iPhone, a swipe starts on the keyboard and the list does not move. Then drag above the keyboard.
    private func scrollDown() {
        let keyboard = keyboards.firstMatch
        guard keyboard.exists else { return swipeUp() }
        let top = coordinate(withNormalizedOffset: .zero), height = keyboard.frame.minY
        top.withOffset(CGVector(dx: frame.midX, dy: height * 0.8))
            .press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: frame.midX, dy: height * 0.3)))
    }

    /// XCTest reports a row behind the floating tab bar or the keyboard as hittable, but the bar or the keyboard gets the tap.
    private func isCovered(_ element: XCUIElement) -> Bool {
        let center = CGPoint(x: element.frame.midX, y: element.frame.midY)
        let bar = tabBars.firstMatch, keyboard = keyboards.firstMatch
        return bar.exists && bar.buttons.firstMatch.isHittable && bar.frame.contains(center)
            || keyboard.exists && keyboard.frame.contains(center)
    }

    /// The change takes about one second. On the CI runner, one press had no effect for 11 seconds, so press again.
    func sendToBackground(file: StaticString = #filePath, line: UInt = #line) {
        for timeout in [10.0, 30.0] {
            XCUIDevice.shared.press(.home)
            // The system can suspend the app before the test reads the running state.
            if wait(for: .runningBackground, timeout: timeout) || state == .runningBackgroundSuspended { return }
            NSLog("The app did not go to the background in \(timeout) seconds, state \(state.rawValue)")
        }
        XCTFail("The app stays in state \(state.rawValue) after two presses of the Home button", file: file, line: line)
    }
}
