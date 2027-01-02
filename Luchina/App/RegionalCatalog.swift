import Foundation

struct RegionalCatalog: Decodable {
    let version: Int
    let checked: String
    let countries: [String: String]
    private(set) var profiles: [String: RegionalResources]
    private(set) var nonVoice: [String: TextService]?

    struct TextService: Decodable {
        enum Kind: String, Decodable { case emergency, support }
        let kind: Kind
        let instructions: URL?
        let source: URL
        let checked: String
        var text: [String: String]
    }

    static let bundled: RegionalCatalog? = {
        guard let url = Bundle.main.url(forResource: "Regions", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? load(data).translated()
    }()

    private func translated() -> Self {
        var catalog = self
        for language in AppLanguage.allCases where !AppLanguage.sourceLanguages.contains(language) {
            guard let text = GuideTranslation.file(GuideTranslation.regions, language.rawValue)?.text else { continue }
            for (key, profile) in profiles {
                if let steps = profile.instructions?["en"] {
                    let translated = steps.indices.compactMap { text["/profiles/\(key)/instructions/\($0)"] }
                    if translated.count == steps.count { catalog.profiles[key]?.instructions?[language.rawValue] = translated }
                }
                catalog.profiles[key]?.silentHelp?.text[language.rawValue] = text["/profiles/\(key)/silentHelp/text"]
            }
            for key in (nonVoice ?? [:]).keys {
                catalog.nonVoice?[key]?.text[language.rawValue] = text["/nonVoice/\(key)/text"]
            }
        }
        return catalog
    }

    static func load(_ data: Data) throws -> Self {
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        guard catalog.version == 1, !catalog.checked.isEmpty,
              (catalog.nonVoice ?? [:]).allSatisfy({ code, service in
                  code != "001" && catalog.countries[code] != nil && service.source.scheme == "https"
                      && service.source.host != nil && !service.checked.isEmpty
                      && (service.instructions.map { $0.scheme == "https" && $0.host == service.source.host } ?? true)
                      && AppLanguage.sourceLanguages.allSatisfy { service.text[$0.rawValue]?.trimmed.isEmpty == false }
              }),
              catalog.countries["001"] == "world",
              catalog.profiles["world"]?.contacts.isEmpty == true,
              Set(catalog.countries.values) == Set(catalog.profiles.keys),
              catalog.profiles.allSatisfy({ key, profile in
                  (profile.silentHelp == nil || key == "GE") && profile.valid && (key == "world" || !profile.contacts.isEmpty)
                      && (profile.helplines ?? []).allSatisfy { $0.countries?.allSatisfy { catalog.countries[$0] == key } ?? true }
              })
        else { throw CocoaError(.fileReadCorruptFile) }
        return catalog
    }

    var helplineGuides: Set<String> {
        Set(profiles.values.flatMap { $0.helplines ?? [] }.flatMap(\.guides))
    }

    var officialHosts: [String] {
        let sources = profiles.values.flatMap { profile in
            [profile.emergencySource, profile.silentHelp?.source, profile.gasService?.source] + (profile.helplines ?? []).map(\.source)
        } + (nonVoice ?? [:]).values.map(\.source)
        return Set(sources.compactMap { $0?.host }).sorted()
    }

    func resources(for code: String) -> RegionalResources {
        var profile = profiles[countries[code] ?? "world"] ?? .general
        profile.helplines?.removeAll { $0.countries?.contains(code) == false }
        return profile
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

struct Helpline: Decodable, Identifiable {
    enum Audience: String, Decodable {
        case missingChild, domesticViolence, shelter, women, violence, trafficking, family, children, cybersecurity, onlineAbuseYouth

        func title(_ app: AppLocale) -> String {
            switch self {
            case .missingChild: app.text("Missing children and their families", table: "Helplines")
            case .domesticViolence: app.text("People who face domestic violence", table: "Helplines")
            case .shelter: app.text("People who face domestic violence and need shelter", table: "Helplines")
            case .women: app.text("Women and girls who face violence", table: "Helplines")
            case .violence: app.text("People who face violence", table: "Helplines")
            case .trafficking: app.text("People affected by human trafficking", table: "Helplines")
            case .family: app.text("Family matters, and the rights of women and children", table: "Helplines")
            case .cybersecurity: app.text("Help with online fraud, account theft and digital safety", table: "Helplines")
            case .onlineAbuseYouth: app.text("Online abuse affecting people up to age 25. Families and helpers can also call.", table: "Helplines")
            case .children: app.text("Children and parents who need support", table: "Helplines")
            }
        }
    }

    let number: String
    let countries: [String]?
    let audience: [Audience]
    let association: String?
    let guides: [String]
    let source: URL
    let checked: String
    let hours: String?
    let languages: [String]?
    let free: Bool?

    var id: String { number }
    var digits: String { number.filter { $0 != " " } }
    var spoken: String { digits.map(String.init).joined(separator: " ") }
    var host: String { source.host ?? "" }

    var valid: Bool {
        number.wholeMatch(of: /[0-9]+( [0-9]+)*|\+[1-9][0-9]*( [0-9]+){2,}/) != nil && (3 ... 12).contains(digits.count)
            && countries?.isEmpty != true && association?.isEmpty != true && !audience.isEmpty && !guides.isEmpty && guides.allSatisfy { !$0.isEmpty }
            && source.scheme == "https" && !host.isEmpty
            && (try? Date(checked, strategy: .iso8601.year().month().day())) != nil
            && hours.map { $0.wholeMatch(of: /24|regional|(weekdays )?[0-2][0-9]:[0-5][0-9]–[0-2][0-9]:[0-5][0-9]/) != nil } ?? true
            && languages.map { !$0.isEmpty && $0.allSatisfy { $0.wholeMatch(of: /[a-z]{2}/) != nil } } ?? true
    }

    func details(_ app: AppLocale) -> String {
        var lines = audience.map { $0.title(app) }
        if let association { lines.append(app.text("Non-governmental organization, not a state service: \(association)", table: "Helplines")) }
        if free == true { lines.append(app.text("Free call", table: "Helplines")) }
        switch hours {
        case nil: break
        case "24": lines.append(app.text("Open 24 hours a day", table: "Helplines"))
        case "regional": lines.append(app.text("The hours depend on the part of the country", table: "Helplines"))
        case let hours? where hours.hasPrefix("weekdays "):
            lines.append(app.text("Open Monday to Friday, \(String(hours.dropFirst(9)))", table: "Helplines"))
        case let hours?: lines.append(app.text("Open every day, \(hours)", table: "Helplines"))
        }
        if let languages {
            let names = languages.map { app.currentLocale.localizedString(forLanguageCode: $0) ?? $0 }.joined(separator: ", ")
            lines.append(app.text("Languages: \(names)", table: "Helplines"))
        }
        return lines.joined(separator: "\n")
    }
}

struct RegionalResources: Decodable {
    struct GasService: Decodable {
        let operatorName: String
        let number: String
        let source: URL
        let checked: String
    }

    var gasService: GasService? = nil
    let contacts: [EmergencyContact]
    let emergencySource: URL?
    var instructions: [String: [String]]?
    let probes: [String]?
    var helplines: [Helpline]?

    struct SilentHelp: Decodable {
        let source: URL
        let checked: String
        var text: [String: String]
    }

    var silentHelp: SilentHelp?

    static let general = Self(contacts: [], emergencySource: nil, instructions: nil, probes: nil, helplines: nil)

    func helplines(for guide: String) -> [Helpline] {
        helplines?.filter { $0.guides.contains(guide) } ?? []
    }

    static let internationalProbes = ["www.who.int", "www.apple.com"]

    var valid: Bool {
        if let service = gasService {
            guard !contacts.isEmpty, !service.operatorName.isEmpty,
                  service.number.wholeMatch(of: /[0-9]{3,6}/) != nil,
                  service.source.scheme == "https", service.source.host != nil,
                  (try? Date(service.checked, strategy: .iso8601.year().month().day())) != nil else { return false }
        }
        let hosts = (probes ?? []) + Self.internationalProbes
        guard Set(hosts).count == hosts.count, hosts.count <= 4,
              hosts.allSatisfy({ $0.wholeMatch(of: /[a-z0-9-]+(\.[a-z0-9-]+)+/) != nil }) else { return false }
        if contacts.isEmpty { return emergencySource == nil && instructions == nil && helplines == nil }
        if let help = silentHelp {
            guard help.source.scheme == "https", help.source.host == "112.gov.ge", !help.checked.isEmpty,
                  AppLanguage.sourceLanguages.allSatisfy({ help.text[$0.rawValue]?.trimmed.isEmpty == false }) else { return false }
        }
        let lines = helplines ?? []
        let targets = lines.flatMap { line in (line.countries ?? [""]).map { line.digits + $0 } }
        guard lines.allSatisfy(\.valid), Set(targets).count == targets.count,
              Set(lines.map(\.digits)).isDisjoint(with: contacts.map(\.number)) else { return false }
        guard emergencySource?.scheme == "https", emergencySource?.host != nil,
              Set(contacts.map(\.number)).count == contacts.count,
              contacts.allSatisfy({ $0.number.wholeMatch(of: /[0-9]{2,6}/) != nil })
        else { return false }
        return AppLanguage.sourceLanguages.allSatisfy { language in
            guard let steps = instructions?[language.rawValue], !steps.isEmpty,
                  steps.allSatisfy({ !$0.isEmpty }) else { return false }
            return contacts.allSatisfy { contact in steps.contains { $0.contains(contact.number) } }
        }
    }
}

struct WaterSupplier: Identifiable {
    let name: String
    let number: String
    var id: String { name }

    static func directory(region: String, guide: String) -> [Self] {
        guard region == "GE", ["no-running-water", "tap-water-notice", "water-restored", "sewer-backup"].contains(guide) else { return [] }
        return georgia
    }

    private static let georgia = [
        Self(name: "Georgian Water and Power", number: "+995 32 2 93 11 11"),
        Self(name: "United Water Supply Company of Georgia", number: "+995 32 2 93 00 00"),
    ]
}
