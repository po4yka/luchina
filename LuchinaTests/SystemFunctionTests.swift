import AppIntents
import Foundation
import Testing
@testable import Luchina

@MainActor
struct SystemFunctionTests {
    @Test func `a link of a widget opens only a known function`() {
        for item in PublicFunction.allCases { #expect(PublicFunction(url: item.url) == item) }
        #expect(PublicFunction(url: URL(string: "luchina-function:/family")!) == nil)
        for text in ["https://example.com/light", "luchina-function:/family/light", "luchina-function:/light?now", "luchina-function:/Light",
                     "luchina-function:/light#x", "luchina-function:/" + String(repeating: "light/", count: 50000) + "light"] {
            #expect(PublicFunction(url: URL(string: text)!) == nil, "\(text.prefix(60))")
        }
        // The app registers no scheme, so only its own widgets can send a link.
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") == nil)
    }

    @Test func `saved shortcuts keep their function`() {
        #expect(PublicFunction.allCases.map(\.rawValue) == ["urgent", "light", "compass", "water", "hospital", "phrases", "fridge", "departure"])
        #expect(OpenFunctionIntent.persistentIdentifier == "OpenFunctionIntent")
    }

    @Test func `each function has a name and a screen`() {
        for item in PublicFunction.allCases {
            #expect(PublicFunction.caseDisplayRepresentations[item] != nil)
            #expect(item == .urgent || Shortcut(rawValue: item.rawValue) != nil)
        }
    }

    @Test func `an urgent request waits for the foreground and opens only once`() {
        let requests = FunctionRequests()
        requests.next = .function(.urgent)
        #expect(requests.takeIfActive(false) == nil)
        #expect(requests.takeIfActive(true) == .function(.urgent))
        #expect(requests.takeIfActive(true) == nil)
    }

    @Test func `only the latest shortcut can open and it expires`() {
        let requests = FunctionRequests()
        requests.next = .function(.compass)
        requests.next = .function(.urgent)
        #expect(requests.takeIfActive(true) == .function(.urgent))
        requests.next = .function(.light)
        #expect(requests.takeIfActive(true, now: .now.advanced(by: .seconds(30))) == nil)
        #expect(requests.next == nil)
    }

    @Test func `an intent only asks for the screen`() async throws {
        defer { FunctionRequests.shared.next = nil }
        _ = try await OpenFunctionIntent(.compass).perform()
        #expect(FunctionRequests.shared.next == .function(.compass))
    }

    @Test func `the widget extension has the version and the identifier of the app`() throws {
        let plugins = try #require(Bundle.main.builtInPlugInsURL)
        let widget = try #require(Bundle(url: plugins.appending(path: "LuchinaWidgets.appex")))
        #expect(widget.bundleIdentifier == Bundle.main.bundleIdentifier.map { $0 + ".widgets" })
        for key in ["CFBundleShortVersionString", "CFBundleVersion"] {
            #expect(widget.infoDictionary?[key] as? String == Bundle.main.infoDictionary?[key] as? String)
        }
        // Each language must be in both bundles, because the system reads the names without the app.
        #expect(Set(Bundle.main.localizations).isSubset(of: widget.localizations))
    }
}
