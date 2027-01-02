import Foundation
@testable import Luchina
import SwiftUI
import Synchronization
import Testing

private final class StandInRegistry: URLProtocol {
    enum Reply { case answer(Int, Data), redirect(String) }

    static let replies = Mutex<[String: Reply]>([:])
    static let requests = Mutex<[URLRequest]>([])

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.requests.withLock { $0.append(request) }
        guard let url = request.url, let reply = Self.replies.withLock({ $0[url.absoluteString] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        switch reply {
        case let .answer(status, body):
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: ["Set-Cookie": "id=1"]) else { return }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .allowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        case let .redirect(target):
            guard let goal = URL(string: target),
                  let response = HTTPURLResponse(url: url, statusCode: 302, httpVersion: nil, headerFields: ["Location": target]) else { return }
            client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: goal), redirectResponse: response)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    static var setup: URLSessionConfiguration {
        let setup = URLSessionConfiguration.ephemeral
        setup.protocolClasses = [StandInRegistry.self]
        return setup
    }
}

private func record(_ name: String) -> Data {
    Data("""
    {"objectClassName":"domain","ldhName":"\(name)","events":[{"eventAction":"registration","eventDate":"2026-12-30T10:00:00Z"},
    {"eventAction":"expiration","eventDate":"2027-12-30T10:00:00.123Z"},{"eventAction":"last changed"}],
    "entities":[{"roles":["abuse"]},{"roles":["registrar"],"vcardArray":["vcard",[["version",{},"text","4.0"],["adr",{},"text",["",""]],["fn",{},"text","Example Registrar"]]]}]}
    """.utf8)
}

@Suite(.serialized) struct LinkTests {
    private let signs: [LinkSign] = [
        .imitation(official: "112.gov.ge"), .mixedScripts(letters: ["а (U+0430)"]), .latinLookalike(letters: ["ӏ (U+04CF)"]), .userInfo, .ipAddress,
        .shortener, .sharedHosting(service: "github.io"), .plainHttp, .unusualPort(port: 8080),
    ]

    @Test func `each sign has its own explanation in each language`() {
        let english = AppLocale(language: .english, region: "GE")
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            let texts = signs.map { $0.text(app) }
            #expect(Set(texts).count == signs.count)
            #expect(texts[0].contains("112.gov.ge") && texts[1].contains("U+0430") && texts[2].contains("U+04CF"), "\(language)")
            #expect(texts[6].contains("github.io") && texts[8].contains("8080"), "\(language)")
            if language != .english { #expect(Set(texts).isDisjoint(with: signs.map { $0.text(english) }), "\(language)") }
        }
    }

    @Test func `the regional data supplies the official hosts`() throws {
        let hosts = try #require(RegionalCatalog.bundled).officialHosts
        #expect(hosts.contains("112.gov.ge") && hosts.contains("16.mchs.gov.ru"))
        #expect(Set(hosts).isDisjoint(with: RegionalResources.internationalProbes))
        for host in hosts {
            guard case let .site(site)? = inspectLinks(text: "https://\(host)/", official: hosts).first else {
                Issue.record("\(host)")
                continue
            }
            #expect(site.official != nil && site.signs.isEmpty, "\(host): \(site.signs)")
        }
    }

    @Test func `the bundled list selects an encrypted registry server`() throws {
        let list = try #require(RegistryDirectory.bundled)
        #expect(list.services.count > 500)
        let request = try #require(list.request(for: "example.com"))
        #expect(request.url.absoluteString == "https://rdap.verisign.com/com/v1/domain/example.com")
        #expect(request.host == "rdap.verisign.com")
        #expect(list.request(for: "example.co.uk")?.host == "rdap.nominet.uk")
        for domain in ["example.ge", "example.kg", "", "com."] { #expect(list.request(for: domain)?.url.scheme != "http") }
        #expect(list.request(for: "example.ge") == nil && list.request(for: "example.kg") == nil)
    }

    private func ask(_ reply: StandInRegistry.Reply?) async throws -> RegistryAnswer {
        let url = try #require(URL(string: "https://registry.test/domain/example.com"))
        StandInRegistry.requests.withLock { $0 = [] }
        StandInRegistry.replies.withLock {
            $0 = ["https://other.test/": .answer(200, record("example.com")), "https://registry.test/moved": .answer(200, record("example.com"))]
            $0[url.absoluteString] = reply
        }
        return await RegistryRequest(domain: "example.com", url: url).send(StandInRegistry.setup)
    }

    @Test func `the registry answer gives the dates and the registrar`() async throws {
        guard case let .record(found) = try await ask(.answer(200, record("EXAMPLE.COM"))) else {
            Issue.record("No record")
            return
        }
        #expect(found.registered == (try Date("2026-12-30T10:00:00Z", strategy: .iso8601)))
        #expect(found.expires != nil)
        #expect(found.registrar == "Example Registrar")
        let sent = StandInRegistry.requests.withLock { $0 }
        #expect(sent.count == 1)
        #expect(sent.first?.value(forHTTPHeaderField: "Cookie") == nil)
        #expect(sent.first?.httpBody == nil && sent.first?.httpMethod == "GET")
        _ = await RegistryRequest(domain: "example.com", url: try #require(sent.first?.url)).send(StandInRegistry.setup)
        #expect(StandInRegistry.requests.withLock { $0.last }?.value(forHTTPHeaderField: "Cookie") == nil)
    }

    @Test func `a bad answer is not a record`() async throws {
        #expect(try await ask(.answer(404, Data())) == .missing)
        #expect(try await ask(nil) == .failed)
        #expect(try await ask(.answer(200, Data("<html>".utf8))) == .failed)
        #expect(try await ask(.answer(200, record("other.com"))) == .failed)
        #expect(try await ask(.answer(500, record("example.com"))) == .failed)
        let padding = Data(repeating: 0x20, count: RegistryRequest.limit)
        #expect(try await ask(.answer(200, record("example.com") + padding)) == .failed)
        let plain = try await ask(.answer(200, Data(#"{"ldhName":"example.com","entities":[{"roles":["registrar"],"vcardArray":"x"}]}"#.utf8)))
        #expect(plain == .record(DomainRecord()))
    }

    @Test func `a redirect stays on the registry host`() async throws {
        #expect(try await ask(.redirect("https://other.test/")) == .failed)
        #expect(StandInRegistry.requests.withLock { $0.compactMap(\.url?.host) } == ["registry.test"])
        let source = URL(string: "https://registry.test/a")
        for (target, allowed) in [("https://registry.test/moved", true), ("http://registry.test/moved", false), ("https://registry.test:8443/", false),
                                  ("https://other.test/", false), ("https://registry.test.evil.com/", false)] {
            #expect(SameHostRedirects.allows(URL(string: target), from: source) == allowed, "\(target)")
        }
    }

    @Test @MainActor func `no request starts when the registry screen opens`() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        var sent: [RegistryRequest] = []
        for size in [DynamicTypeSize.large, .accessibility3] {
            let screen = NavigationStack { DomainRegistryView(domain: "example.com") { sent.append($0); return .missing } }
                .environment(Session())
                .dynamicTypeSize(size)
            window.rootViewController = UIHostingController(rootView: screen)
            window.isHidden = false
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(300))
        }
        #expect(sent.isEmpty)
    }

    @Test @MainActor func `the tool search and the guide lead to the link check`() {
        for (language, query) in [(AppLanguage.english, "phishing"), (.russian, "фишинг"), (.georgian, "თაღლითობა")] {
            let app = AppLocale(language: language, region: "GE")
            #expect(Tool.all.filter { $0.matches(query, app: app) }.map(\.id) == ["link"], "\(query)")
        }
        #expect(Tool.link.guides == ["suspicious-link"])
    }
}
