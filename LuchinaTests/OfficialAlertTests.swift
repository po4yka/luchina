import Foundation
@testable import Luchina
import Testing

@MainActor @Suite(.serialized)
struct OfficialAlertTests {
    private let server: PackageServer
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    private let source: PublicSource
    private let consents: SourceConsents
    private let alerts: SourceStore<AlertBook>

    private static func fixture(_ name: String) throws -> Data {
        final class Marker {}
        return try Data(contentsOf: #require(Bundle(for: Marker.self).url(forResource: name, withExtension: "xml")))
    }

    init() throws {
        server = try PackageServer()
        source = try .finnishWeather(feed: #require(URL(string: server.address + "/alerts")))
        consents = SourceConsents(file: LocalFile(folder: folder.appending(path: "Consents")))
        alerts = SourceStore(source: source, consents: consents, client: SourceClient(timeout: 5, total: 10),
                             file: LocalFile(folder: folder.appending(path: "Alerts")), read: OfficialAlerts.read)
        try server.set("/alerts", Self.fixture("fmi-alerts"))
    }

    private func reopened() -> SourceStore<AlertBook> {
        let next = SourceStore(source: source, consents: SourceConsents(file: LocalFile(folder: folder.appending(path: "Consents"))),
                               client: SourceClient(timeout: 5, total: 10), file: LocalFile(folder: folder.appending(path: "Alerts")), read: OfficialAlerts.read)
        next.load()
        return next
    }

    @Test func `no request starts before consent or after it is off`() async {
        alerts.load()
        _ = alerts.list(at: .now)
        await alerts.update()
        #expect(alerts.error == .noConsent)
        #expect(server.connections == 0)
        await alerts.allowAndUpdate()
        #expect(alerts.error == nil)
        #expect(server.requests.count == 1)
        alerts.stop()
        await alerts.update()
        #expect(alerts.error == .noConsent)
        #expect(server.requests.count == 1)
        #expect(alerts.copy?.value.alerts.count == 5)
        #expect(!reopened().isAllowed)
    }

    @Test func `consent belongs to one publisher and one host`() throws {
        try consents.allow(source)
        #expect(consents.allows(source))
        #expect(try !consents.allows(.finnishWeather(feed: #require(URL(string: "https://example.org/alerts")))))
        let other = PublicSource(id: source.id, publisher: "Another publisher", region: source.region, feed: source.feed, page: source.page,
                                 license: source.license, licensePage: source.licensePage, linkDomains: [], limit: source.limit)
        #expect(!consents.allows(other))
    }

    @Test func `turning requests off stops an update that runs`() async throws {
        server.hold("/alerts", 1000)
        let running = Task { await alerts.allowAndUpdate() }
        for _ in 0 ..< 200 where server.requests.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        #expect(alerts.isUpdating)
        alerts.stop()
        server.hold("/alerts", nil)
        await running.value
        #expect(!alerts.isUpdating)
        #expect(alerts.copy == nil)
        #expect(alerts.error == nil)
        #expect(reopened().copy == nil)
    }

    @Test func `a request has no cookie and does not name the app`() async throws {
        let body = try String(decoding: Self.fixture("fmi-alerts"), as: UTF8.self)
        server.answer("/alerts", "HTTP/1.1 200 OK\r\nSet-Cookie: id=1\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n" + body)
        await alerts.allowAndUpdate()
        await alerts.update()
        #expect(alerts.copy?.value.alerts.count == 5)
        let head = try #require(server.head("/alerts"))
        #expect(head.hasPrefix("GET /alerts HTTP/1.1\r\n"))
        #expect(head.contains("Accept-Language: *\r\n"))
        #expect(!head.localizedCaseInsensitiveContains("luchina"))
        #expect(!head.localizedCaseInsensitiveContains("cookie"))
    }

    @Test func `an unchanged list keeps the messages and changes only the update time`() async throws {
        await alerts.allowAndUpdate()
        let first = try #require(alerts.copy)
        let tag = try #require(first.validators.tag)
        server.answer("/alerts", "HTTP/1.1 304 Not Modified\r\nConnection: close\r\n\r\n")
        let next = reopened()
        await next.update()
        #expect(server.head("/alerts")?.contains("If-None-Match: \(tag)\r\n") == true)
        #expect(next.copy?.value == first.value)
        #expect(next.copy?.validators == first.validators)
        #expect(try #require(next.copy?.updated) > first.updated)
        #expect(reopened().copy?.updated == next.copy?.updated)
    }

    @Test func `a redirect to another host is refused`() async throws {
        let other = try PackageServer()
        try other.set("/alerts", Self.fixture("fmi-alerts"))
        server.answer("/alerts", "HTTP/1.1 302 Found\r\nLocation: \(other.address)/alerts\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        await alerts.allowAndUpdate()
        #expect(alerts.error == .redirected)
        #expect(other.connections == 0)
        #expect(alerts.copy == nil)
    }

    @Test(arguments: [
        ("HTTP/1.1 503 Busy\r\nContent-Length: 0\r\nConnection: close\r\n\r\n", SourceError.refused(503)),
        ("HTTP/1.1 200 OK\r\nContent-Length: 28\r\nConnection: close\r\n\r\n<!DOCTYPE html><html></html>", .unreadable),
        ("HTTP/1.1 200 OK\r\nContent-Length: 5000\r\nConnection: close\r\n\r\n<feed", .noAnswer),
    ]) func `a failed update keeps the saved messages`(answer: String, error: SourceError) async {
        await alerts.allowAndUpdate()
        let saved = alerts.copy?.value
        #expect(saved != nil)
        server.answer("/alerts", answer)
        await alerts.update()
        #expect(alerts.error == error)
        #expect(alerts.copy?.value == saved)
        #expect(reopened().copy?.value == saved)
    }

    @Test(arguments: ["", "Content-Length: 101\r\n"]) func `a body stops at the limit with and without a length`(length: String) async throws {
        let small = PublicSource(id: "small", publisher: "Test", region: "FI", feed: source.feed, page: source.page, license: "", licensePage: source.page,
                                 linkDomains: [], limit: 100)
        try consents.allow(small)
        server.answer("/alerts", "HTTP/1.1 200 OK\r\n\(length)Connection: close\r\n\r\n" + String(repeating: "a", count: 101))
        await #expect(throws: SourceError.tooLarge) {
            _ = try await SourceClient(timeout: 5, total: 10).update(small, copy: nil as SourceCopy<Data>?, consents: consents) { data, _ in data }
        }
    }

    @Test func `the synthetic cancellation ends a saved warning`() async throws {
        await alerts.allowAndUpdate()
        let data = try Self.fixture("synthetic-cancel")
        let cancel = try #require(readAlerts(data: data).messages.first)
        server.set("/alerts", data)
        await alerts.update()
        let list = reopened().list(at: Date(timeIntervalSince1970: TimeInterval(cancel.sent)))
        #expect(list.count == 5)
        #expect(list.first { $0.alert.message.identifier == cancel.references[0].identifier }?.state == .cancelled(sent: cancel.sent))
        #expect(list.allSatisfy { !$0.alert.inLatestFeed })
    }

    @Test func `a second publisher with another format has its own consent and copy`() async throws {
        struct Quakes: Codable, Equatable { var places: [String] }
        server.set("/quakes", Data(#"{"places":["Test"]}"#.utf8))
        let other = try PublicSource(id: "quakes", publisher: "Another publisher", region: "US", feed: #require(URL(string: server.address + "/quakes")),
                                     page: source.page, license: "", licensePage: source.page, linkDomains: [], limit: 1000)
        let quakes = SourceStore<Quakes>(source: other, consents: consents, client: SourceClient(timeout: 5, total: 10),
                                         file: LocalFile(folder: folder.appending(path: "Quakes"))) { data, _ in try JSONDecoder().decode(Quakes.self, from: data) }
        await alerts.allowAndUpdate()
        await quakes.update()
        #expect(quakes.error == .noConsent)
        #expect(server.requests.map(\.path) == ["/alerts"])
        await quakes.allowAndUpdate()
        #expect(quakes.copy?.value == Quakes(places: ["Test"]))
        alerts.stop()
        alerts.delete()
        #expect(quakes.isAllowed)
        await quakes.update()
        #expect(quakes.error == nil)
        #expect(quakes.copy?.value == Quakes(places: ["Test"]))
    }

    @Test func `a warning with several periods shows the one that applies`() throws {
        var message = try #require(readAlerts(data: Self.fixture("fmi-alerts")).messages.first)
        var first = try #require(message.infos(for: .english).first)
        var second = first
        (first.onset, first.expires) = (100, 200)
        (second.onset, second.expires) = (300, 400)
        message.infos = [first, second]
        for (now, onset) in [(150, 100), (250, 300), (350, 300), (500, 100)] as [(TimeInterval, Int64)] {
            #expect(message.info(for: .english, at: Date(timeIntervalSince1970: now))?.onset == onset)
        }
    }

    @Test func `damaged storage is reported and a new copy replaces it`() async throws {
        await alerts.allowAndUpdate()
        try Data("damaged".utf8).write(to: folder.appending(path: "Alerts/Data.json"))
        let next = reopened()
        #expect(next.isUnreadable)
        #expect(next.copy == nil)
        await next.update()
        #expect(!next.isUnreadable)
        #expect(next.copy?.value.alerts.count == 5)
        next.delete()
        #expect(next.copy == nil)
        #expect(reopened().copy == nil)
        #expect(reopened().isAllowed)
    }

    @Test func `the text follows the interface language and falls back to English`() throws {
        let message = try #require(readAlerts(data: Self.fixture("fmi-alerts")).messages.first)
        #expect(message.infos(for: .finnish).map(\.language) == ["fi-FI"])
        #expect(message.infos(for: .swedish).map(\.language) == ["sv-FI"])
        #expect(message.infos(for: .russian).map(\.language) == ["en-GB"])
    }

    @Test func `only links of the publisher open`() throws {
        let message = try #require(readAlerts(data: Self.fixture("fmi-alerts")).messages.first)
        #expect(source.link(message.link)?.host() == "alerts.fmi.fi")
        #expect(message.infos.allSatisfy { source.link($0.web) != nil })
        for text in ["http://alerts.fmi.fi/", "https://fmi.fi.example.org/", "https://examplefmi.fi/", "https://fmi.fi@example.org/",
                     "https://user@fmi.fi/", "javascript:alert(1)", ""] {
            #expect(source.link(text) == nil, "\(text)")
        }
    }

    @Test func `each event of the publisher has a guide`() {
        let guides = Set(Guide.catalog(AppLocale(language: .english, region: "001")).map(\.id))
        #expect(AlertGuides.all.count == 14)
        for (code, guide) in AlertGuides.all { #expect(guides.contains(guide), "\(code)") }
    }

    @Test func `the released source uses a secure connection`() {
        #expect(PublicSource.finnishWeather.feed.absoluteString == "https://alerts.fmi.fi/cap/feed/atom_en-GB.xml")
        #expect(PublicSource.finnishWeather.host == "alerts.fmi.fi")
    }
}
