import XCTest

/// The server runs in the test process, so it stays available while the app does not run.
@MainActor
final class PackageFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private let folder = "ui-" + UUID().uuidString.lowercased()

    private func open(_ server: PackageServer?, locale: String = "en-001", large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-appLocale", locale, "-AppleLanguages", "(en)", "-isolatedInventoryTests"]
        if let server {
            app.launchArguments += ["-packageTest", folder, "-packageKey", "\"\(TestPackage.publicKey)\"", "-packageServer", "\"\(server.address)\""]
        }
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] }
        app.launch()
        openPackages()
    }

    private func openPackages() {
        // Settings is the first button. Its label depends on the language.
        tap(app.navigationBars.buttons.element(boundBy: 0))
        tap(app.buttons["settings.packages"])
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: 8) || !element.isHittable {
            for _ in 0 ..< 12 where !(element.exists && element.isHittable) { app.swipeUp() }
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element)", file: file, line: line)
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

    func testReleaseStateExplainsThatDownloadsAreClosed() {
        for locale in ["en-001", "ru-GE", "ka-GE"] {
            open(nil, locale: locale, large: true)
            XCTAssertTrue(app.descendants(matching: .any)["packages.closed"].firstMatch.waitForExistence(timeout: 8))
            XCTAssertFalse(app.buttons["packages.check"].exists)
            capture("closed-\(locale)")
            app.terminate()
        }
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

    func testPauseFailureAndMissingSpace() throws {
        let server = try PackageServer()
        server.publish(TestPackage(files: ["a.bin": Data(count: 3_000_000)]))
        // The size is above the free space of each device. The app must not ask for the file.
        server.publish(TestPackage(id: "map.large", files: ["a.bin": Data(count: 1)], changes: [
            "size": 900_000_000_000 + 1,
            "files": [["path": "a.bin", "size": 1, "sha256": String(repeating: "a", count: 64)] as [String: any Sendable],
                      ["path": "b.bin", "size": 900_000_000_000, "sha256": String(repeating: "a", count: 64)]],
        ]))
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
        tap(app.buttons["package.map.large"])
        tap(app.buttons["package.download"])
        XCTAssertTrue(app.buttons["transfer.retry"].waitForExistence(timeout: 8))
        capture("no-space")
        XCTAssertFalse(server.requests.contains { $0.path.hasPrefix("/map.large") })
        server.set("/catalog.json", nil)
        tap(app.buttons["packages.check"])
        XCTAssertTrue(app.descendants(matching: .any)["packages.check.failed"].firstMatch.waitForExistence(timeout: 20))
        capture("list-not-available")
    }
}
