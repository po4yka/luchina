import XCTest

@MainActor final class VisualizationFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ locale: String, large: Bool = false, review: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests", "-simulateSensors", "on"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        if review { app.launchArguments.append("-showHiddenGuides") }
        app.launch()
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(app.reach(button), id, file: file, line: line)
        button.tap()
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
            if name == "height" {
                tap("scene.highlight")
                XCTAssertTrue(app.buttons["scene.highlight"].wait(for: \.isSelected, toEqual: true, timeout: 3))
                capture("height-highlight")
                tap("scene.play")
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
                play.tap()
                XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
                tap("scene.in")
                tap("scene.reset")
                XCTAssertFalse(app.buttons["scene.highlight"].isSelected)
            }
            slider.adjust(toNormalizedSliderPosition: 0.5)
            capture("\(name)-middle")
            slider.adjust(toNormalizedSliderPosition: 1)
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 4))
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
            let toggle = joints.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
            XCTAssertTrue(joints.shows("0"))
            toggle.tap()
            XCTAssertTrue(joints.shows("1"))
            XCTAssertEqual(slider.value as? String, position)
            capture("\(name)-joints")
            slider.adjust(toNormalizedSliderPosition: 1)
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 4))
            toggle.tap()
            XCTAssertTrue(joints.shows("0"))
            XCTAssertEqual(play.label, "Replay")
            play.tap()
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Pause", timeout: 3))
            toggle.tap()
            XCTAssertTrue(play.wait(for: \.label, toEqual: "Play", timeout: 3))
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    #if DEBUG
    /// The app hides a study when its guide changes, until a new review of the model. It also hides a group without studies.
    private func openStudy(_ id: String) throws {
        let button = app.buttons["scene.\(id)"].firstMatch
        try XCTSkipUnless(app.reach(button), "\(id) is hidden, because a guide changed. Review the model again.")
        button.tap()
    }

    func testHandGripKeepsTheSelectedPose() throws {
        launch("en-001", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("handStudies")
        try openStudy("doorBackCheck")
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.51)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.tap()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("hand-contact-comparison")
    }

    func testQuickCloseLeavesTheDiscreetReviewAndItsList() throws {
        launch("ru-GE", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("protectionStudies")
        let close = app.buttons["scene.quickClose"].firstMatch
        XCTAssertTrue(close.becomesHittable(timeout: 6))
        try openStudy("sharedTraces")
        XCTAssertTrue(app.buttons["scene.play"].firstMatch.appears())
        XCTAssertTrue(close.becomesHittable(timeout: 6))
        close.tap()
        XCTAssertTrue(app.buttons["now.tools"].firstMatch.appears())
        XCTAssertFalse(close.exists || app.buttons["scene.sharedTraces"].firstMatch.exists)
    }

    func testProtectionGalleryKeepsTheSelectedPoseAndShowsTheSource() throws {
        try checkSideView(group: "protectionStudies", scene: "noseTransport", image: "passenger-seat")
        let slider = app.sliders["scene.progress"]
        slider.adjust(toNormalizedSliderPosition: 0.72)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.tap()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Кровь из носа"))
        XCTAssertTrue(source.label.contains("3/5"))
    }

    func testOutdoorGalleryKeepsTheSelectedPoseAndShowsTheSource() throws {
        try checkSideView(group: "outdoorStudies", scene: "shelterLayers", image: "shelter-layers")
        let slider = app.sliders["scene.progress"]
        slider.adjust(toNormalizedSliderPosition: 0.72)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.tap()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("Укрытие без палатки"))
        XCTAssertTrue(source.label.contains("1/8"))
    }

    func testHomeGalleryKeepsTheSelectedPoseAndShowsTheSource() throws {
        try checkSideView(group: "homeStudies", scene: "campDaylight", image: "camp-daylight")
        XCTAssertTrue(app.reach(app.staticTexts["scene.reviewSource"].firstMatch))
    }

    func testWildfireOrderKeepsThePoseAndShowsTheCurrentSmokeGuide() throws {
        launch("ru-GE", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("homeStudies")
        try openStudy("smokeRoom")
        let slider = app.sliders["scene.progress"].firstMatch
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.65)
        let position = slider.value as? String
        let order = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(order))
        order.tap()
        XCTAssertEqual(order.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("wildfire-order")
        let source = app.staticTexts["scene.reviewSource"].firstMatch
        XCTAssertTrue(app.reach(source))
        XCTAssertTrue(source.label.contains("6/11"))
        XCTAssertTrue(source.label.contains("«Дым от природного пожара»"))
        XCTAssertTrue(source.label.contains("N95"))
    }

    func testSafetyGalleryKeepsTheSelectedWaterLevel() throws {
        try checkSideView(group: "hazardStudies", scene: "floodFloors", image: "upper-floor-side")
    }

    func testBodyGalleryLetsTheViewerSeekAndChangeTheView() throws {
        try checkSideView(group: "bodyStudies", scene: "quakeDrop", image: "body-review-side")
    }

    private func checkSideView(group: String, scene: String, image: String) throws {
        launch("ru-GE", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy(group)
        try openStudy(scene)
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

    func testInteractionComparisonKeepsTheCurrentPose() throws {
        launch("en-001", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("interactions")
        try openStudy("responseWatch")
        XCTAssertTrue(app.staticTexts["scene.medicalNotice"].firstMatch.appears())
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 0.51)
        let position = slider.value as? String
        let option = app.switches["scene.alternate"].firstMatch
        XCTAssertTrue(app.reach(option))
        option.tap()
        XCTAssertEqual(option.value as? String, "1")
        XCTAssertNotNil(position)
        XCTAssertEqual(slider.value as? String, position)
        capture("interaction-comparison")
    }

    func testFirstAidReviewKeepsTheWarningAndAllowsSeeking() throws {
        launch("ru-GE", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("adultHeel")
        let warning = app.staticTexts["scene.medicalNotice"].firstMatch
        XCTAssertTrue(warning.appears())
        XCTAssertEqual(warning.label, "Не проверено медицинским специалистом.")
        let slider = app.sliders["scene.progress"]
        XCTAssertTrue(app.reach(slider))
        slider.adjust(toNormalizedSliderPosition: 1)
        slider.adjust(toNormalizedSliderPosition: 0.5)
        XCTAssertEqual(app.buttons["scene.play"].label, "Воспроизвести")
        capture("adult-hand-contact")
    }

    func testMovementStudyOpensPausedAndCanBeReplayed() throws {
        launch("en-001", review: true)
        tap("now.tools")
        tap("tool.visualizations")
        try openStudy("seatedCover")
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
    }
    #endif

    func testMeetingExampleStaysOnTheCurrentStep() {
        launch("ru-GE", large: true)
        app.openTab(4)
        tap("guide.meeting-point")
        tap("scene.disclosure")
        tap("scene.play")
        let next = app.buttons["guide.next"]
        XCTAssertTrue(next.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["guide.call"].firstMatch.isHittable)
        let reset = app.buttons["scene.reset"]
        XCTAssertTrue(reset.isHittable)
        XCTAssertLessThanOrEqual(reset.frame.maxX, app.frame.maxX - 16)
        capture("meeting-large")
        next.tap()
        XCTAssertTrue(app.buttons["scene.play"].disappears())
        XCTAssertTrue(app.reach(app.buttons["scene.disclosure"]))
        XCTAssertTrue(next.isHittable)
    }

    func testEachStepOpensItsOwnPausedModel() {
        launch("en-GE")
        app.openTab(4)
        for (id, titles) in [
            ("meeting-point", ["Meeting points", "Check-in time", "Plan copies"]),
            ("share-status", ["Local status", "SMS draft", "Waiting for a reply"]),
        ] {
            tap("guide.\(id)")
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
                    reply.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
                    XCTAssertTrue(reply.shows("1"))
                    XCTAssertTrue(play.wait(for: \.label, toEqual: "Replay", timeout: 3))
                    let description = app.staticTexts["scene.description"].firstMatch
                    if !description.isHittable { app.swipeDown() }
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
            XCTAssertTrue(app.buttons["scene.reset"].isHittable, locale)
            XCTAssertTrue(app.sliders["scene.progress"].isHittable, locale)
            XCTAssertTrue(app.descendants(matching: .any)["scene.slow"].firstMatch.isHittable, locale)
            capture("controls-\(locale)")
            app.terminate()
        }
    }
}
