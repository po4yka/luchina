import Foundation

/// The countries in which Apple offers its satellite functions. The lists are in the signed app and can be older than the lists of Apple.
struct SatelliteCatalog: Decodable {
    struct Entry: Decodable {
        let id: SatelliteService
        let source: URL
        let published: String
        let countries: Set<String>
    }

    /// Each source is on this site.
    static let host = "support.apple.com"

    let version: Int
    let checked: String
    /// The general page about the connection and the demo.
    let source: URL
    let services: [Entry]

    static let bundled: Self? = {
        guard let url = Bundle.main.url(forResource: "Satellite", withExtension: "json"), let data = try? Data(contentsOf: url) else { return nil }
        return try? load(data)
    }()

    static func load(_ data: Data) throws -> Self {
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        let sources = catalog.services.map(\.source) + [catalog.source]
        guard catalog.version == 1, catalog.services.map(\.id) == SatelliteService.allCases,
              ([catalog.checked] + catalog.services.map(\.published)).allSatisfy({ (try? Date($0, strategy: .iso8601.year().month().day())) != nil }),
              sources.allSatisfy({ $0.scheme == "https" && $0.host == host }),
              catalog.services.allSatisfy({ !$0.countries.isEmpty && $0.countries.isSubset(of: AppLocale.regions) })
        else { throw CocoaError(.fileReadCorruptFile) }
        return catalog
    }

    func services(in country: String) -> [SatelliteService] { services.filter { $0.countries.contains(country) }.map(\.id) }
}

enum SatelliteService: String, Decodable, CaseIterable {
    case sos, messages, roadside
}

/// What the user can do before a trip. The app cannot check these steps.
enum SatelliteStep: String, CaseIterable {
    case update, contacts, iMessage, sim, carrier, demo

    /// Only the steps for the functions that at least one of the countries has.
    static func steps(for services: Set<SatelliteService>) -> [Self] {
        guard !services.isEmpty else { return [] }
        return allCases.filter { step in
            switch step {
            case .update, .demo: true
            case .contacts: services.contains(.sos)
            case .iMessage, .carrier: services.contains(.messages)
            case .sim: services.contains(.messages) || services.contains(.roadside)
            }
        }
    }
}

enum SatelliteDevice {
    /// The satellite functions of Apple need iPhone 14 or later. `nil` means that the model is not known.
    static func isSupported(_ model: String = current) -> Bool? {
        guard let match = model.wholeMatch(of: /iPhone([0-9]+),([0-9]+)/), let major = Int(match.1), let minor = Int(match.2) else { return nil }
        // iPhone14,7 is the first iPhone 14. The smaller numbers are iPhone 13 and the third iPhone SE.
        return major > 14 || major == 14 && minor >= 7
    }

    static let current: String = {
        #if targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""
        #else
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        #endif
    }()
}

extension AppLocale {
    /// The current country and the saved travel destinations.
    var satelliteCountries: [String] {
        ([region] + travelRegions.filter { $0 != region }).filter { $0 != Self.worldwide }
    }
}
