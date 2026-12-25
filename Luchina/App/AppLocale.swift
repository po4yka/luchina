import SwiftUI

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case russian = "ru"

    var nativeName: String {
        Locale(identifier: rawValue).localizedString(forLanguageCode: rawValue)?.capitalized ?? rawValue
    }

    var voice: String {
        switch self {
        case .english: "en-US"
        case .russian: "ru-RU"
        }
    }

    static func suggested(from languages: [String]) -> Self {
        for tag in languages {
            if let code = Locale(identifier: tag).language.languageCode?.identifier,
               let match = Self(rawValue: code) { return match }
        }
        return .english
    }
}

/// The language selects strings. The region selects formats and optional local resources.
struct AppLocale: Equatable {
    static let worldwide = "001"
    static let regions = Locale.Region.isoRegions.map(\.identifier).filter {
        $0.count == 2 && $0.allSatisfy(\.isLetter)
    }

    static let suggested = AppLocale(language: .suggested(from: Locale.preferredLanguages), region: worldwide)

    var language: AppLanguage
    var region: String

    init(language: AppLanguage, region: String) {
        self.language = language
        self.region = region
    }

    init?(identifier: String) {
        let parts = identifier.components(separatedBy: "-")
        guard parts.count == 2, let language = AppLanguage(rawValue: parts[0]),
              parts[1] == Self.worldwide || Self.regions.contains(parts[1]) else { return nil }
        self.init(language: language, region: parts[1])
    }

    var identifier: String { "\(language.rawValue)-\(region)" }
    var locale: Locale { Locale(identifier: identifier) }
    var currency: String? { region == Self.worldwide ? nil : locale.currency?.identifier }

    func regionName(_ code: String) -> String {
        if code == Self.worldwide { return text("Worldwide") }
        return locale.localizedString(forRegionCode: code) ?? code
    }

    func text(_ value: String.LocalizationValue) -> String {
        let bundle = Bundle.main.url(forResource: language.rawValue, withExtension: "lproj")
            .flatMap(Bundle.init(url:)) ?? .main
        return String(localized: value, bundle: bundle, locale: locale)
    }

    func timestamp(_ date: Date) -> String {
        date.formatted(.dateTime.day().month().year().hour().minute().locale(locale))
    }

    var resources: RegionalResources {
        switch region {
        case "GE": .georgia
        case "RU": .russia
        default: .general
        }
    }
}

enum RegionalResources {
    case general, georgia, russia

    var emergencyNumber: String? {
        switch self {
        case .general: nil
        case .georgia, .russia: "112"
        }
    }

    var emergencySource: URL? {
        switch self {
        case .general: nil
        case .georgia: URL(string: "https://112.gov.ge/?lang=en&page_id=1715")
        case .russia: URL(string: "https://16.mchs.gov.ru/deyatelnost/press-centr/vse-novosti/5544366")
        }
    }

    var firstHost: String {
        switch self {
        case .general: "www.wikipedia.org"
        case .georgia: "www.tsu.ge"
        case .russia: "www.msu.ru"
        }
    }

    var secondHost: String { "www.apple.com" }
}

extension EnvironmentValues {
    @Entry var appLocale: AppLocale = .suggested
}
