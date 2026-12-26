import Foundation
@testable import Luchina
import Testing

private let page = Data("<HTML><HEAD><TITLE>Success</TITLE></HEAD><BODY>Success</BODY></HTML>".utf8)

/// All requests stay on this computer.
@MainActor @Suite struct ConnectivityTests {
    let server: PackageServer
    let check = NetworkCheck()

    init() throws {
        server = try PackageServer()
        server.set("/signin", page)
        server.set("/one", Data("one".utf8))
        server.set("/two", Data("two".utf8))
    }

    private func site(_ path: String) throws -> URL { try #require(URL(string: server.address + path)) }

    private func run(_ sites: [URL]? = nil, timeout: TimeInterval = 5, path: NetworkPath = .available) async throws -> NetworkReport? {
        let urls = try sites ?? [site("/one"), site("/two")]
        let targets = try CheckTargets(signIn: site("/signin"), sites: urls.enumerated().map { ProbeTarget(url: $1, regional: $0 == 0) })
        await check.run(targets, timeout: timeout) { PathInfo(state: path, interface: .wifi) }
        #expect(!check.running)
        return check.report
    }

    @Test func `sites that answer give evidence for each site`() async throws {
        let report = try #require(try await run())
        #expect(report.conclusion == .allRespond)
        #expect(report.signIn == .expected)
        #expect(report.sites.map(\.status) == [200, 200])
        #expect(report.sites.map(\.target.regional) == [true, false])
        #expect(server.requests.count == 3)
    }

    @Test func `a request does not name the app or the language`() async throws {
        server.answer("/one", "HTTP/1.1 200 OK\r\nSet-Cookie: id=1\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        _ = try await run()
        _ = try await run()
        let head = try #require(server.head("/one"))
        #expect(head.hasPrefix("HEAD /one "))
        #expect(head.contains("User-Agent: NetworkCheck\r\n"))
        #expect(head.contains("Accept-Language: *\r\n"))
        #expect(!head.localizedCaseInsensitiveContains("luchina"))
        #expect(!head.localizedCaseInsensitiveContains("cookie"))
    }

    @Test func `a redirect is an answer and is not followed`() async throws {
        try server.answer("/one", "HTTP/1.1 302 Found\r\nLocation: \(site("/portal"))\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        let report = try #require(try await run())
        #expect(report.sites[0].status == 302)
        #expect(report.sites[0].result == .responded)
        #expect(!server.requests.contains { $0.path == "/portal" })
    }

    @Test(arguments: [true, false]) func `a router that changes the known page makes a sign-in possible`(redirects: Bool) async throws {
        if redirects {
            try server.answer("/signin", "HTTP/1.1 302 Found\r\nLocation: \(site("/portal"))\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        } else {
            server.set("/signin", Data("<html>Accept the terms</html>".utf8))
        }
        let closed = try #require(URL(string: "http://127.0.0.1:1/"))
        let report = try #require(try await run([closed, closed]))
        #expect(report.signIn == .different)
        #expect(report.conclusion == .signInPossible)
        #expect(!server.requests.contains { $0.path == "/portal" })
    }

    @Test func `an error answer is not a broken connection`() async throws {
        server.answer("/one", "HTTP/1.1 503 Busy\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        let report = try #require(try await run())
        #expect(report.sites[0].result == .errorAnswer)
        #expect(report.sites[0].status == 503)
    }

    @Test func `each controlled failure keeps its own result`() async throws {
        let name = try #require(URL(string: "https://sites-test.invalid/"))
        let closed = try #require(URL(string: "http://127.0.0.1:1/"))
        let plain = try #require(URL(string: site("/one").absoluteString.replacing("http:", with: "https:")))
        let report = try #require(try await run([name, closed, plain, site("/two")]))
        #expect(report.sites.map(\.result) == [.nameNotFound, .noConnection, .notSecure, .responded])
        #expect(report.conclusion == .someRespond)
    }

    @Test func `a slow network ends in time`() async throws {
        for path in ["/signin", "/one", "/two"] { server.answer(path, "") }
        let start = ContinuousClock.now
        let report = try #require(try await run(timeout: 1))
        #expect(report.sites.map(\.result) == [.tooSlow, .tooSlow])
        #expect(report.signIn == .noAnswer)
        // The requests run together. One after another they need three seconds.
        #expect(ContinuousClock.now - start < .seconds(2.8))
    }

    @Test func `a canceled check has no result`() async throws {
        server.answer("/one", "")
        let task = Task { try await run() }
        while !server.requests.contains(where: { $0.path == "/one" }) { try await Task.sleep(for: .milliseconds(10)) }
        task.cancel()
        #expect(try await task.value == nil)
    }

    @Test(arguments: [NetworkPath.missing, .ultraConstrained]) func `without a usable path the app sends nothing`(path: NetworkPath) async throws {
        let report = try #require(try await run(path: path))
        #expect(report.sites.isEmpty)
        #expect(server.connections == 0)
        #expect(path != .missing || report.conclusion == .noPath)
    }

    @Test func `each region has few sites and an unencrypted page only for the sign-in check`() throws {
        for region in Set(Locale.Region.isoRegions.map(\.identifier) + ["001"]) {
            let targets = try #require(AppLocale(language: .english, region: region).resources.checkTargets)
            #expect((2 ... 4).contains(targets.sites.count))
            #expect(targets.sites.allSatisfy { $0.url.scheme == "https" })
            #expect(targets.signIn.absoluteString == "http://captive.apple.com/hotspot-detect.html")
        }
    }

    @Test func `reports of a file that was not readable for a short time remain`() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(ServiceReports(file: LocalFile(folder: folder)).set(.calls, works: true))
        let file = folder.appending(path: "Data.json").path()
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file)
        let reports = ServiceReports(file: LocalFile(folder: folder))
        #expect(reports.reports.isEmpty)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file)
        #expect(reports.set(.sms, works: false))
        #expect(reports.reports.mapValues(\.works) == [.calls: true, .sms: false])
    }

    @Test func `a user report becomes old and stays on this iPhone`() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let reports = ServiceReports(file: LocalFile(folder: folder))
        #expect(reports.works(.calls, at: now) == nil)
        #expect(reports.set(.calls, works: true, at: now))
        #expect(reports.set(.cards, works: false, at: now))
        let again = ServiceReports(file: LocalFile(folder: folder))
        #expect(again.works(.calls, at: now.addingTimeInterval(7000)) == true)
        #expect(again.works(.cards, at: now) == false)
        #expect(again.works(.calls, at: now.addingTimeInterval(7300)) == nil)
        #expect(again.reports[.calls]?.time == now)
        // A clock that goes back must not make an old report current.
        #expect(again.works(.calls, at: now.addingTimeInterval(-60)) == nil)
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }
}
