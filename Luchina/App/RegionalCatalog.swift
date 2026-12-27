import Foundation

/// Read-only data shipped in the signed application. No remote catalog is accepted.
struct RegionalCatalog: Decodable {
    let version: Int
    let checked: String
    let countries: [String: String]
    let profiles: [String: RegionalResources]

    static let bundled: RegionalCatalog? = {
        guard let url = Bundle.main.url(forResource: "Regions", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? load(data)
    }()

    static func load(_ data: Data) throws -> Self {
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        guard catalog.version == 1, !catalog.checked.isEmpty,
              catalog.countries["001"] == "world",
              catalog.profiles["world"]?.contacts.isEmpty == true,
              Set(catalog.countries.values) == Set(catalog.profiles.keys),
              catalog.profiles.allSatisfy({ key, profile in
                  profile.valid && (key == "world" || !profile.contacts.isEmpty)
              })
        else { throw CocoaError(.fileReadCorruptFile) }
        return catalog
    }

    func resources(for code: String) -> RegionalResources {
        profiles[countries[code] ?? "world"] ?? .general
    }
}

struct EmergencyContact: Decodable, Identifiable {
    enum Service: String, Decodable {
        case emergency, rescue, fire, police, ambulance

        func title(_ app: AppLocale) -> String {
            switch self {
            case .emergency: app.text("Emergency services")
            case .rescue: app.text("Rescue service")
            case .fire: app.text("Fire service")
            case .police: app.text("Police")
            case .ambulance: app.text("Ambulance")
            }
        }
    }

    let service: Service
    let number: String
    var id: String { number }
}

struct RegionalResources: Decodable {
    let contacts: [EmergencyContact]
    let emergencySource: URL?
    let instructions: [String: [String]]?
    /// Sites in the country for the manual network check.
    let probes: [String]?

    static let general = Self(contacts: [], emergencySource: nil, instructions: nil, probes: nil)

    /// Sites that people use in many countries. `docs/CONNECTIVITY.md` gives the reasons for each site.
    static let internationalProbes = ["www.wikipedia.org", "www.apple.com"]

    var valid: Bool {
        let hosts = (probes ?? []) + Self.internationalProbes
        guard Set(hosts).count == hosts.count, hosts.count <= 4,
              hosts.allSatisfy({ $0.wholeMatch(of: /[a-z0-9-]+(\.[a-z0-9-]+)+/) != nil }) else { return false }
        if contacts.isEmpty { return emergencySource == nil && instructions == nil }
        guard emergencySource?.scheme == "https", emergencySource?.host != nil,
              Set(contacts.map(\.number)).count == contacts.count,
              contacts.allSatisfy({ $0.number.wholeMatch(of: /[0-9]{2,6}/) != nil })
        else { return false }
        return AppLanguage.guideLanguages.allSatisfy { language in
            guard let steps = instructions?[language.rawValue], !steps.isEmpty,
                  steps.allSatisfy({ !$0.isEmpty }) else { return false }
            return contacts.allSatisfy { contact in steps.contains { $0.contains(contact.number) } }
        }
    }
}
