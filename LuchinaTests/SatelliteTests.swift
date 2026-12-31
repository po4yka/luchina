import Foundation
@testable import Luchina
import Testing

private func locale(_ region: String, travel: [String] = []) -> AppLocale {
    var app = AppLocale(language: .english, region: region)
    app.travelRegions = travel
    return app
}

struct SatelliteTests {
    @Test func `the bundled lists differ for each function`() throws {
        let catalog = try #require(SatelliteCatalog.bundled)
        #expect(catalog.services(in: "US") == [.sos, .messages, .roadside])
        #expect(catalog.services(in: "GB") == [.sos, .roadside])
        #expect(catalog.services(in: "JP") == [.sos, .messages])
        #expect(catalog.services(in: "DE") == [.sos])
        for code in ["GE", "RU", "PL", "UA", AppLocale.worldwide] { #expect(catalog.services(in: code).isEmpty, "\(code)") }
    }

    @Test func `damaged lists do not load`() throws {
        let url = try #require(Bundle.main.url(forResource: "Satellite", withExtension: "json"))
        let text = try String(contentsOf: url, encoding: .utf8)
        for (old, new) in [("\"version\": 1", "\"version\": 2"), ("https://support.apple.com/en-us/120930", "https://example.org"),
                           ("2026-05-15", "May"), ("\"JP\", \"MX\", \"US\"", "\"Japan\""), ("\"roadside\"", "\"sos\"")] {
            #expect(text.contains(old), "\(old)")
            #expect(throws: (any Error).self, "\(old)") { try SatelliteCatalog.load(Data(text.replacing(old, with: new).utf8)) }
        }
    }

    @Test func `satellite functions need iPhone 14 or later`() {
        for model in ["iPhone14,7", "iPhone14,8", "iPhone15,2", "iPhone17,5", "iPhone19,1"] { #expect(SatelliteDevice.isSupported(model) == true, "\(model)") }
        // iPhone 13 and the third iPhone SE.
        for model in ["iPhone14,5", "iPhone14,6", "iPhone13,2"] { #expect(SatelliteDevice.isSupported(model) == false, "\(model)") }
        for model in ["", "iPad14,3", "arm64"] { #expect(SatelliteDevice.isSupported(model) == nil, "\(model)") }
    }

    @Test func `the steps follow the functions of the countries`() {
        #expect(SatelliteStep.steps(for: []).isEmpty)
        #expect(SatelliteStep.steps(for: [.sos]) == [.update, .contacts, .demo])
        #expect(SatelliteStep.steps(for: [.sos, .messages]) == SatelliteStep.allCases)
        #expect(SatelliteStep.steps(for: [.sos, .roadside]) == [.update, .contacts, .sim, .demo])
    }

    @Test func `the current country is first and each country occurs once`() {
        #expect(locale("GE", travel: ["US", "GE"]).satelliteCountries == ["GE", "US"])
        #expect(locale(AppLocale.worldwide, travel: ["DE"]).satelliteCountries == ["DE"])
        #expect(locale(AppLocale.worldwide).satelliteCountries.isEmpty)
    }

    /// The app cannot check the preparation, so the line never looks ready.
    @MainActor @Test func `the readiness line gives only information`() {
        func line(_ app: AppLocale, supported: Bool? = true) -> (String, ReadinessLine.State) {
            ReadinessFacts.satellite(app, catalog: .bundled, isSupported: supported)
        }
        for region in ["DE", "US", "GE", AppLocale.worldwide] {
            for supported in [true, false, nil] { #expect(line(locale(region), supported: supported).1 == .info, "\(region)") }
        }
        #expect(line(locale("GE", travel: ["DE"])).0 == "Georgia — not in the lists of Apple\nGermany — Emergency SOS")
        #expect(!line(locale("DE"), supported: false).0.contains("Emergency SOS"))
        #expect(ReadinessFacts.satellite(locale("DE"), catalog: nil, isSupported: true).1 == .unknown)
    }
}
