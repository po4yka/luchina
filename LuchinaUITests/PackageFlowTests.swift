import XCTest

/// The server runs in the test process, so it stays available while the app does not run.
@MainActor
final class PackageFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private let folder = "ui-" + UUID().uuidString.lowercased()

    private func open(_ server: PackageServer?, locale: String = "en-001", large: Bool = false, packages: Bool = true) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        // Without a server, the key is not usable, so the downloads are closed.
        app.launchArguments += ["-packageTest", folder, "-packageKey", "\"\(server == nil ? "-" : TestPackage.publicKey)\"",
                                "-packageServer", "\"\(server?.address ?? "https://example.com")\""]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        if packages { openPackages() }
    }

    private func openPackages() {
        // Settings is the first button. Its label depends on the language.
        tap(app.navigationBars.buttons.element(boundBy: 0))
        tap(app.buttons["settings.packages"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.reach(element), "\(element)", file: file, line: line)
        element.tap()
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func download(_ id: String) {
        tap(app.buttons["packages.check"])
        tap(app.buttons["package.\(id)"])
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'CC0-1.0'")).firstMatch.waitForExistence(timeout: 8))
        capture("detail")
        tap(app.buttons["package.download"])
    }

    // One language for each test. The runner is slow, and a test must stay short.
    func testDownloadsAreClosedWithoutKeyInEnglish() { checkClosed("en-001") }
    func testDownloadsAreClosedWithoutKeyInRussian() { checkClosed("ru-GE") }
    func testDownloadsAreClosedWithoutKeyInGeorgian() { checkClosed("ka-GE") }

    private func checkClosed(_ locale: String) {
        open(nil, locale: locale, large: true)
        XCTAssertTrue(app.descendants(matching: .any)["packages.closed"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["packages.check"].exists)
        capture("closed-\(locale)")
    }

    func testDownloadContinuesAfterTheAppEnds() throws {
        let server = try PackageServer()
        server.publish(TestPackage(files: ["a.bin": Data(count: 3_000_000)]))
        server.hold("/map.test/1/a.bin", 1_000_000)
        open(server)
        capture("empty")
        download("map.test")
        XCTAssertTrue(app.buttons["transfer.pause"].waitForExistence(timeout: 8))
        capture("downloading")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        app.terminate()
        let before = server.requests.count
        server.hold("/map.test/1/a.bin", nil)
        // iOS starts the app for the finished download, but without the arguments of the test. End that process first.
        if app.wait(for: .runningBackground, timeout: 15) { app.terminate() }
        app.launch()
        openPackages()
        let installed = app.buttons["package.map.test"]
        XCTAssertTrue(installed.waitForExistence(timeout: 30), app.debugDescription)
        // The same request continued. The app did not ask for the file again.
        XCTAssertEqual(server.requests.count, before, "\(server.requests)")
        capture("installed")
        tap(installed)
        tap(app.buttons["package.remove"])
        XCTAssertTrue(installed.waitForNonExistence(timeout: 8))
    }

    /// One file finishes while the app does not run, and the other one still loads at the next start.
    func testFinishedFileDoesNotLoadAgainAfterRestart() throws {
        let server = try PackageServer()
        let (one, two) = ("/map.test/1/a.bin", "/map.test/1/b.bin")
        server.publish(TestPackage(files: ["a.bin": Data(count: 3_000_000), "b.bin": Data(count: 3_000_000)]))
        server.hold(one, 1_000_000)
        server.hold(two, 1_000_000)
        open(server)
        download("map.test")
        XCTAssertTrue(app.buttons["transfer.pause"].waitForExistence(timeout: 8))
        expectation(for: NSPredicate { _, _ in server.requests.count == 3 }, evaluatedWith: nil)
        waitForExpectations(timeout: 15)
        app.terminate()
        server.hold(one, nil)
        expectation(for: NSPredicate { _, _ in server.sent.contains(one) }, evaluatedWith: nil)
        waitForExpectations(timeout: 15)
        app.launch()
        openPackages()
        XCTAssertTrue(app.buttons["transfer.pause"].waitForExistence(timeout: 15))
        server.hold(two, nil)
        XCTAssertTrue(app.buttons["package.map.test"].waitForExistence(timeout: 30), app.debugDescription)
        XCTAssertEqual(server.requests.count { $0.path == one }, 1, "\(server.requests)")
        XCTAssertTrue(server.requests.filter { $0.path == two }.dropFirst().allSatisfy { $0.range != nil }, "\(server.requests)")
    }

    func testPauseAndDamagedFile() throws {
        let server = try PackageServer()
        server.publish(TestPackage(files: ["a.bin": Data(count: 3_000_000)]))
        server.hold("/map.test/1/a.bin", 1_000_000)
        open(server, large: true)
        download("map.test")
        tap(app.buttons["transfer.pause"])
        XCTAssertTrue(app.buttons["transfer.resume"].waitForExistence(timeout: 8))
        capture("paused")
        server.set("/map.test/1/a.bin", Data(repeating: 1, count: 3_000_000))
        server.hold("/map.test/1/a.bin", nil)
        tap(app.buttons["transfer.resume"])
        XCTAssertTrue(app.buttons["transfer.retry"].waitForExistence(timeout: 20))
        capture("failed")
        tap(app.buttons["transfer.cancel"])
        XCTAssertTrue(app.buttons["transfer.retry"].waitForNonExistence(timeout: 8))
    }

    func testMissingSpaceAndMissingList() throws {
        let server = try PackageServer()
        // The size is above the free space of each device. The app must not ask for the file.
        server.publish(TestPackage(id: "map.large", files: ["a.bin": Data(count: 1)], changes: [
            "size": 900_000_000_000 + 1,
            "files": [["path": "a.bin", "size": 1, "sha256": String(repeating: "a", count: 64)] as [String: any Sendable],
                      ["path": "b.bin", "size": 900_000_000_000, "sha256": String(repeating: "a", count: 64)]],
        ]))
        open(server, large: true)
        download("map.large")
        XCTAssertTrue(app.buttons["transfer.retry"].waitForExistence(timeout: 8))
        capture("no-space")
        XCTAssertFalse(server.requests.contains { $0.path.hasPrefix("/map.large") })
        server.set("/catalog.json", nil)
        tap(app.buttons["packages.check"])
        XCTAssertTrue(app.descendants(matching: .any)["packages.check.failed"].firstMatch.waitForExistence(timeout: 20))
        capture("list-not-available")
    }

    func testGuidesOfferTheSpeechPackage() throws {
        let server = try PackageServer()
        open(server, large: true, packages: false)
        app.tabBars.buttons["Guides"].tap()
        XCTAssertTrue(app.reach(app.buttons["speech.download"]))
        capture("speech-offer")
        XCTAssertTrue(server.requests.isEmpty)
        app.buttons["speech.download"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["speech.download.failed"].firstMatch.waitForExistence(timeout: 20))
        capture("speech-list-not-available")
        server.publish(TestPackage(id: "speech.test", type: "speech", files: ["model.tzf": Data(count: 1000), "vad.onnx": Data(count: 1000)], changes: ["languages": ["en"]]))
        tap(app.buttons["speech.download"])
        XCTAssertTrue(app.buttons["speech.start"].waitForExistence(timeout: 20))
        capture("speech-installed")
    }

    func testWithdrawalReplacesAnOpenGuide() throws {
        let server = try PackageServer()
        let list = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[2]}]}"#.utf8)
        server.publish(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list]))
        server.hold("/guides/1/withdrawals.json", 1)
        open(server)
        download("guides")
        XCTAssertTrue(app.buttons["transfer.pause"].waitForExistence(timeout: 8))
        tap(app.buttons["public.urgent"].firstMatch)
        // Find the guide while the withdrawal waits. Its position in the full list changes with each release.
        let field = app.searchFields.firstMatch
        tap(field)
        field.typeText("Agree on a meeting point\n")
        tap(app.buttons["guide.meeting-point"])
        XCTAssertTrue(app.buttons["guide.next"].waitForExistence(timeout: 8))
        tap(app.buttons["scene.disclosure"])
        tap(app.buttons["scene.play"])
        XCTAssertTrue(app.buttons["scene.play"].wait(for: \.label, toEqual: "Pause", timeout: 3))
        server.hold("/guides/1/withdrawals.json", nil)
        XCTAssertTrue(app.descendants(matching: .any)["guide.withdrawn"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["guide.next"].exists)
        XCTAssertFalse(app.buttons["scene.play"].exists)
        XCTAssertFalse(app.buttons["scene.disclosure"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["scene.surface"].firstMatch.exists)
        capture("withdrawn")
    }
}
