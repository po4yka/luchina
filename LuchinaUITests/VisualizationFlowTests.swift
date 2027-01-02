import XCTest

@MainActor final class VisualizationFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", "on"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        // A full swipe can skip a group before the list creates its row.
        let isGroup = id.hasPrefix("scene.") && id.hasSuffix("Studies")
        XCTAssertTrue(app.reach(button, shortDrags: isGroup), id, file: file, line: line)
        button.tap()
    }

    /// The list of guides is too long to scroll to one guide.
    private func openGuide(_ id: String, search query: String, file: StaticString = #filePath, line: UInt = #line) {
        app.openTab(4, file: file, line: line)
        let field = app.searchFields.firstMatch, card = app.descendants(matching: .any)["guide.\(id)"].firstMatch
        XCTAssertTrue(app.reach(field), file: file, line: line)
        field.tap()
        field.typeText(query + "\n")
        XCTAssertTrue(card.appears(), id, file: file, line: line)
        // At large text sizes, a full swipe moves the first result from behind the tab bar to behind the search field.
        for _ in 0 ..< 6 where card.frame.midY > app.frame.height * 0.7 { app.dragUp() }
        card.tap()
    }

    /// The search can stop with the top of the model behind the bar. The model and the controls must fit on the screen together.
    private func showTopOfModel() {
        // The distance depends on where the search for the last control stopped.
        for _ in 0 ..< 4 where !app.buttons["scene.viewpoint"].isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(
                forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testGalleryControlsAndAllTenModels() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        for name in ["height", "flashlight", "compass", "meeting", "checkInTime", "planCopies", "localStatus",
                     "messageDraft", "awaitReply", "backpack", "apartment", "filter", "hand", "body", "pair"] {
            tap("scene.\(name)")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(play.appears())
            XCTAssertEqual(play.label, "Play")
            let slider = app.sliders["scene.progress"]
            XCTAssertTrue(app.reach(slider))
            capture("\(name)-start")
            let step = app.staticTexts["scene.step"].firstMatch
            if name == "height" {
                XCTAssertEqual(step.label, "The phone points at the base of the tower.")
                let surface = app.descendants(matching: .any)["scene.surface"].firstMatch
                tap("scene.viewpoint")
                app.buttons["Highlight moving parts"].firstMatch.tap()
                XCTAssertTrue(surface.wait(for: \.isSelected, toEqual: true, timeout: 3))
                capture("height-highlight")
                tap("scene.play")
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
                play.tap()
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
                tap("scene.viewpoint")
                app.buttons["Zoom in"].firstMatch.tap()
                app.buttons["Reset view"].firstMatch.tap()
                XCTAssertTrue(surface.wait(for: \.isSelected, toEqual: false, timeout: 3))
                tap("scene.next")
                XCTAssertTrue(step.wait(for: \.label, toEqual: "The phone points at the top of the tower.", timeout: 3))
                tap("scene.previous")
                XCTAssertTrue(step.wait(for: \.label, toEqual: "The phone points at the base of the tower.", timeout: 3))
            }
            slider.adjust(toNormalizedSliderPosition: 0.5)
            capture("\(name)-middle")
            slider.adjust(toNormalizedSliderPosition: 1)
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 4))
            if name == "height" { XCTAssertEqual(step.label, "The phone points at the top of the tower.") }
            capture("\(name)-end")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testJointViewsKeepTheSelectedPose() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        for name in ["hand", "body", "pair"] {
            tap("scene.\(name)")
            let slider = app.sliders["scene.progress"]
            let joints = app.switches["scene.joints"].firstMatch
            let play = app.buttons["scene.play"]
            XCTAssertTrue(app.reach(slider))
            slider.adjust(toNormalizedSliderPosition: 0.5)
            let position = slider.value as? String
            XCTAssertNotNil(position)
            XCTAssertTrue(joints.shows("0"))
            joints.flip()
            XCTAssertTrue(joints.shows("1"))
            XCTAssertEqual(slider.value as? String, position)
            capture("\(name)-joints")
            slider.adjust(toNormalizedSliderPosition: 1)
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 4))
            joints.flip()
            XCTAssertTrue(joints.shows("0"))
            XCTAssertEqual(play.label, "Replay")
            // The four-second replay can end while XCTest locates the switch on a busy runner.
            let slow = app.descendants(matching: .any)["scene.slow"].firstMatch
            XCTAssertTrue(slow.isHittable)
            slow.tap()
            play.tap()
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
            joints.flip()
            XCTAssertTrue(joints.shows("1"))
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    #if DEBUG
    private func checkSource(_ position: String, file: StaticString = #filePath, line: UInt = #line) {
        // A swipe from the middle of a small iPhone starts on the thumb of the slider, and then the page does not move.
        app.dragUp()
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source), file: file, line: line)
        XCTAssertTrue(source.label.components(separatedBy: "\n").first?.hasSuffix(" · " + position) == true,
                      "Expected guide step \(position)", file: file, line: line)
    }

    func testFoodCanExamples() {
        for (id, title, position) in [
            ("tinBeforeHeat", "Before heating", "7/11"),
            ("floodTin", "Record before peeling", "7/13"),
        ] {
            launch("en-GE")
            tap("now.tools")
            tap("tool.visualizations")
            tap("scene.handStudies")
            tap("scene.\(id)")
            let slider = app.sliders["scene.progress"]
            XCTAssertTrue(app.reach(slider))
            let surface = app.descendants(matching: .any)["scene.surface"].firstMatch
            XCTAssertTrue(surface.appears())
            XCTAssertEqual(surface.label, title)
            for fraction in [0.0, 0.4, 1.0, 0.2] {
                slider.adjust(toNormalizedSliderPosition: fraction)
                capture("\(id) at \(fraction)")
            }
            checkSource(position)
            app.terminate()
        }
    }

    func testHandGripKeepsTheSelectedPose() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        // On a small iPhone, a full swipe moves this row from behind the tab bar to behind the navigation bar.
        let row = app.buttons["scene.handStudies"]
        for _ in 0 ..< 12 where !row.exists || row.frame.maxY > app.frame.height * 0.8 { app.dragUp() }
        tap("scene.handStudies")
        tap("scene.doorBackCheck")
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.51)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.flip()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("hand-contact-comparison")
        checkSource("2/5")
    }

    func testQuickCloseLeavesTheDiscreetReviewAndItsList() {
        launch("ru-GE")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.protectionStudies")
        let close = app.buttons["scene.quickClose"].firstMatch
        XCTAssertTrue(close.becomesHittable(timeout: 6))
        tap("scene.sharedTraces")
        XCTAssertTrue(app.buttons["scene.play"].firstMatch.appears())
        XCTAssertTrue(close.becomesHittable(timeout: 6))
        close.tap()
        // The list creates "Tools" only after a scroll.
        XCTAssertTrue(app.navigationBars["Сейчас"].appears())
        XCTAssertFalse(close.exists || app.buttons["scene.sharedTraces"].firstMatch.exists)
    }

    func testProtectionGalleryKeepsTheSelectedPoseAndShowsTheSource() {
        checkSideView(group: "protectionStudies", scene: "noseTransport", image: "passenger-seat")
        let slider = app.sliders["scene.progress"]
        slider.adjust(toNormalizedSliderPosition: 0.72)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.flip()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Кровь из носа"))
        XCTAssertTrue(source.label.contains("3/5"))
    }

    func testOutdoorGalleryKeepsTheSelectedPoseAndShowsTheSource() {
        checkSideView(group: "outdoorStudies", scene: "shelterLayers", image: "shelter-layers")
        let slider = app.sliders["scene.progress"]
        slider.adjust(toNormalizedSliderPosition: 0.72)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.flip()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Укрытие без палатки"))
        XCTAssertTrue(source.label.contains("1/8"))
    }

    func testWaterGalleryShowsTheDrowningSignsAndSource() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.outdoorStudies")
        tap("scene.lowHead")
        let play = app.buttons["scene.play"].firstMatch
        XCTAssertTrue(app.reach(play))
        XCTAssertEqual(play.label, "Play")
        let slider = app.sliders["scene.progress"].firstMatch
        slider.adjust(toNormalizedSliderPosition: 0.25)
        capture("water-low-head")
        slider.adjust(toNormalizedSliderPosition: 1)
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 3))
        play.tap()
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
        checkSource("1/3")
        XCTAssertTrue(app.staticTexts["scene.reviewSource"].firstMatch.label.contains("How to spot drowning"))
    }

    func testHomeGalleryKeepsTheSelectedPoseAndShowsTheSource() {
        checkSideView(group: "homeStudies", scene: "campDaylight", image: "camp-daylight")
        XCTAssertTrue(app.reach(app.staticTexts["scene.reviewSource"].firstMatch))
    }

    func testChimneyFireShowsExitAndCurrentSource() {
        launch("ru-GE")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.homeStudies")
        tap("scene.chimneySparks")
        let slider = app.sliders["scene.progress"].firstMatch
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.45)
        capture("chimney-exit")
        slider.adjust(toNormalizedSliderPosition: 1)
        capture("chimney-call")
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Горит сажа в дымоходе"))
        XCTAssertTrue(source.label.contains("1/3"))
        XCTAssertTrue(source.label.contains("Сразу"))
    }

    func testFireSequenceKeepsTheFullStep() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.homeStudies")
        tap("scene.stopDropRoll")
        let slider = app.sliders["scene.progress"].firstMatch
        XCTAssertTrue(app.reach(slider))
        for position in [0.15, 0.495, 0.62, 1] {
            slider.adjust(toNormalizedSliderPosition: position)
            capture("clothing-fire-\(position)")
        }
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Clothes on fire · 1/5"))
        XCTAssertTrue(source.label.contains("Roll until the flames go out"))
    }

    func testWildfireOrderKeepsThePoseAndShowsTheCurrentSmokeGuide() {
        launch("ru-GE")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.homeStudies")
        tap("scene.smokeRoom")
        let slider = app.sliders["scene.progress"].firstMatch
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.65)
        let position = slider.value as? String
        let order = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(order))
        order.flip()
        XCTAssertEqual(order.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("wildfire-order")
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("2/6"))
        XCTAssertTrue(source.label.contains("Дым от природного пожара"))
        XCTAssertTrue(source.label.contains("очиститель"))
    }

    func testSafetyGalleryKeepsTheSelectedWaterLevel() {
        checkSideView(group: "hazardStudies", scene: "floodFloors", image: "upper-floor-side")
    }

    func testBodyGalleryLetsTheViewerSeekAndChangeTheView() {
        checkSideView(group: "bodyStudies", scene: "quakeDrop", image: "body-review-side")
        checkSource("1/10")
    }

    private func checkSideView(group: String, scene: String, image: String) {
        launch("ru-GE")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.\(group)")
        tap("scene.\(scene)")
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.55)
        let middle = slider.value as? String
        tap("scene.viewpoint")
        app.buttons["Сбоку"].firstMatch.tap()
        XCTAssertNotNil(middle)
        XCTAssertEqual(slider.value as? String, middle)
        slider.adjust(toNormalizedSliderPosition: 0.1)
        XCTAssertNotEqual(slider.value as? String, middle)
        capture(image)
    }

    func testInteractionComparisonKeepsTheCurrentPose() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.interactions")
        tap("scene.responseWatch")
        XCTAssertTrue(app.staticTexts["scene.medicalNotice"].firstMatch.appears())
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.51)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.flip()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("interaction-comparison")
        checkSource("3/7")
    }

    func testFirstAidReviewKeepsTheWarningAndAllowsSeeking() {
        launch("ru-GE")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.adultHeel")
        let warning = app.staticTexts["scene.medicalNotice"].firstMatch
        XCTAssertTrue(warning.appears())
        XCTAssertEqual(warning.label, "Не проверено медицинским специалистом.")
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 1)
        slider.adjust(toNormalizedSliderPosition: 0.5)
        XCTAssertEqual(app.buttons["scene.play"].label, "Воспроизвести")
        capture("adult-hand-contact")
        checkSource("4/12")
    }

    func testMovementStudyOpensPausedAndCanBeReplayed() {
        launch("en-001")
        tap("now.tools")
        tap("tool.visualizations")
        tap("scene.seatedCover")
        let play = app.buttons["scene.play"]
        XCTAssertTrue(app.reach(play))
        XCTAssertEqual(play.label, "Play")
        let slider = app.sliders["scene.progress"]
        slider.adjust(toNormalizedSliderPosition: 0.5)
        capture("seated-cover")
        slider.adjust(toNormalizedSliderPosition: 1)
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 3))
        play.tap()
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap("scene.seatedCover")
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
        checkSource("6/10")
    }
    #endif

    func testOutdoorExampleOpensPausedAndReturnsToTheSameStep() {
        launch("en-001")
        app.openTab(4)
        tap("guides.outdoors")
        tap("outdoors.preparation")
        tap("guide.hiking-kit")
        let instruction = app.staticTexts["guide.instruction"].firstMatch
        XCTAssertTrue(instruction.appears())
        let first = instruction.label
        let entry = app.buttons["guide.study.navigationKit"]
        XCTAssertTrue(app.reach(entry))
        XCTAssertEqual(app.buttons.matching(identifier: "guide.study.navigationKit").count, 1)
        XCTAssertFalse(app.buttons["scene.disclosure.navigationKit"].exists)
        entry.tap()
        XCTAssertTrue(app.staticTexts["scene.previewNotice"].firstMatch.appears())
        let play = app.buttons["scene.play"].firstMatch
        XCTAssertTrue(app.reach(play))
        XCTAssertEqual(play.label, "Play")
        capture("Outdoor kit in 3D")
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.hasPrefix("What to pack for a hike · 1/5"))
        tap("scene.returnToStep")
        XCTAssertTrue(play.disappears())
        XCTAssertTrue(instruction.appears())
        XCTAssertEqual(instruction.label, first)
        tap("guide.next")
        XCTAssertTrue(app.buttons["guide.study.navigationKit"].disappears())
    }

    func testTwoModelsShareOneGuideStep() {
        launch("en-GE")
        app.openTab(4)
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("road crash\n")
        tap("guide.road-crash")
        let first = app.buttons["scene.disclosure.crashPerimeter"].firstMatch
        let second = app.buttons["scene.disclosure.crashWarningLights"].firstMatch
        XCTAssertTrue(app.reach(second))
        XCTAssertFalse(app.buttons["scene.play"].exists)
        XCTAssertTrue(first.isHittable)
        first.tap()
        let surface = app.descendants(matching: .any)["scene.surface"].firstMatch
        XCTAssertTrue(surface.wait(for: \.label, toEqual: "Approaching traffic", timeout: 8))
        XCTAssertTrue(second.isHittable)
        second.tap()
        XCTAssertTrue(surface.wait(for: \.label, toEqual: "Hazard warning lights", timeout: 8))
        let play = app.buttons["scene.play"]
        XCTAssertTrue(app.reach(play))
        XCTAssertEqual(play.label, "Play")
        play.tap()
        XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 4))
        capture("guide-warning-lights")
        XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
        app.buttons["guide.next"].tap()
        XCTAssertTrue(play.disappears())
        XCTAssertTrue(app.reach(app.buttons["scene.disclosure.crashReport"]))
        XCTAssertFalse(first.exists || second.exists)
        app.buttons["guide.previous"].tap()
        XCTAssertTrue(app.reach(second))
        XCTAssertFalse(play.exists)
    }

    func testFirstAidModelBeforeSetup() {
        launch("setup")
        tap("public.urgent")
        tap("guide.cpr-adult")
        let button = app.buttons["scene.disclosure.adultResponse"].firstMatch
        XCTAssertTrue(app.reach(button))
        XCTAssertFalse(app.buttons["guide.study.adultResponse"].exists)
        button.tap()
        XCTAssertTrue(app.staticTexts["scene.medicalNotice"].firstMatch.appears())
        XCTAssertTrue(app.reach(app.buttons["scene.play"]))
        XCTAssertTrue(app.buttons["guide.next"].isHittable)
        XCTAssertFalse(app.buttons["inventory.add"].exists)
        capture("urgent-first-aid-model")
        app.buttons["guide.next"].tap()
        XCTAssertTrue(app.buttons["scene.play"].disappears())
    }

    func testMeetingExampleStaysOnTheCurrentStep() {
        launch("ru-GE", large: true)
        openGuide("meeting-point", search: "договориться о встрече")
        tap("scene.disclosure")
        tap("scene.play")
        showTopOfModel()
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
        let camera = app.buttons["scene.viewpoint"]
        XCTAssertTrue(camera.isHittable)
        XCTAssertLessThanOrEqual(camera.frame.maxX, app.frame.maxX - 16)
        capture("meeting-large")
        next.tap()
        XCTAssertTrue(app.buttons["scene.play"].disappears())
        XCTAssertTrue(app.reach(app.buttons["scene.disclosure"]))
        XCTAssertTrue(next.isHittable)
    }

    // DIAGNOSTIC. Not for main.
    func testFirstSceneCost() {
        for variant in (ProcessInfo.processInfo.environment["SCENE_VARIANTS"] ?? "full").split(separator: ",") {
            app.launchEnvironment["SCENE_VARIANT"] = String(variant)
            launch("en-GE")
            openGuide("share-status", search: "share your status")
            tap("scene.disclosure")
            _ = XCTWaiter.wait(for: [expectation(description: "frames")], timeout: 11)
        }
    }

    func testEachStepOpensItsOwnPausedModel() {
        // DIAGNOSTIC. Not for main.
        let environment = ProcessInfo.processInfo.environment
        app.launchEnvironment["SCENE_VARIANT"] = environment["SCENE_VARIANT"] ?? "full"
        let guides = [
            ("meeting-point", "meeting point", ["Meeting points", "Check-in time", "Plan copies"]),
            ("share-status", "share your status", ["Local status", "SMS draft", "Waiting for a reply"]),
        ]
        for (id, query, titles) in environment["SCENE_ORDER"] == "back" ? guides.reversed() : guides {
            launch("en-GE")
            openGuide(id, search: query)
            for title in titles {
                let play = app.buttons["scene.play"]
                XCTAssertTrue(app.buttons["scene.disclosure"].appears())
                XCTAssertFalse(play.exists)
                tap("scene.disclosure")
                let model = app.descendants(matching: .any)["scene.surface"].firstMatch
                XCTAssertTrue(model.appears())
                XCTAssertEqual(model.label, title)
                XCTAssertEqual(play.label, "Play")
                tap("scene.play")
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
                if title == "Waiting for a reply" {
                    let reply = app.switches["scene.reply"].firstMatch
                    XCTAssertTrue(reply.isHittable)
                    reply.flip()
                    XCTAssertTrue(reply.shows("1"))
                    XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 3))
                    let description = app.staticTexts["scene.description"].firstMatch
                    XCTAssertTrue(app.reach(description))
                    XCTAssertTrue(description.wait(for: \.label, toEqual: "A separate reply travels back to the sender.", timeout: 3))
                    capture("reply")
                }
                XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
                let next = app.buttons["guide.next"]
                XCTAssertTrue(next.isHittable)
                next.tap()
                XCTAssertTrue(play.disappears())
            }
        }
    }

    func testExamplesOpenInsideTools() {
        launch("en-GE")
        tap("now.tools")
        for tool in ["compass", "measure"] {
            tap("tool.\(tool)")
            tap("scene.disclosure")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(app.reach(play))
            XCTAssertEqual(play.label, "Play")
            capture("inline-\(tool)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    func testCompassExampleControlsWithLargeTextInEveryLanguage() {
        for locale in ["ru-GE", "en-DE", "de-AT", "fr-FR", "es-ES", "it-IT", "pl-PL", "uk-UA", "ka-GE"] {
            launch(locale, large: true)
            tap("shortcut.compass")
            tap("scene.disclosure")
            let play = app.buttons["scene.play"]
            XCTAssertTrue(app.reach(play), locale)
            XCTAssertFalse(play.label.isEmpty, locale)
            showTopOfModel()
            XCTAssertTrue(app.buttons["scene.viewpoint"].isHittable, locale)
            XCTAssertTrue(play.isHittable, locale)
            XCTAssertLessThanOrEqual(app.buttons["scene.next"].frame.maxX, app.descendants(matching: .any)["scene.slow"].firstMatch.frame.minX, locale)
            XCTAssertTrue(app.sliders["scene.progress"].isHittable, locale)
            XCTAssertTrue(app.descendants(matching: .any)["scene.slow"].firstMatch.isHittable, locale)
            capture("controls-\(locale)")
            app.terminate()
        }
    }

    func testModelReturnsAfterAStepAndAScroll() throws {
        launch("ru-GE")
        tap("public.urgent")
        tap("guide.cpr-child")
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.appears(timeout: 8))
        next.tap(); next.tap()
        tap("scene.disclosure.childAirway")
        let step = app.buttons["scene.next"], view = app.buttons["scene.viewpoint"].firstMatch
        // A tap on the status bar goes to the start of the list, so the model goes off screen.
        let top = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: 8))
        // The first time, the model still loads.
        for load in [true, false] {
            if !load { step.tap(); step.tap() }
            top.tap()
            sleep(1)
            XCTAssertFalse(view.isHittable)
            XCTAssertTrue(app.reach(step))
            XCTAssertTrue(try showsModel(), "\(load)")
        }
        capture("model-returns")
    }

    /// The background is a pale gradient. People and the mat are much darker.
    private func showsModel() throws -> Bool {
        let surface = app.descendants(matching: .any)["scene.surface"].firstMatch
        let end = Date(timeIntervalSinceNow: 4)
        repeat {
            let image = try XCTUnwrap(surface.screenshot().image.cgImage)
            var pixels = [UInt8](repeating: 0, count: 256)
            let context = try XCTUnwrap(CGContext(data: &pixels, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 16,
                                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: 16, height: 16))
            if pixels.count(where: { $0 < 150 }) > 16 { return true }
        } while Date() < end
        return false
    }
}
