import SwiftUI

enum AppLanguage: String, CaseIterable, Codable {
    case english = "en"
    case russian = "ru"
    case german = "de"
    case french = "fr"
    case spanish = "es"
    case italian = "it"
    case polish = "pl"
    case ukrainian = "uk"
    case georgian = "ka"
    case romanian = "ro"
    case portuguese = "pt"
    case greek = "el"
    case hungarian = "hu"
    case czech = "cs"
    case uzbek = "uz"
    case kazakh = "kk"
    case lithuanian = "lt"
    case latvian = "lv"
    case estonian = "et"
    case swedish = "sv"
    case danish = "da"
    case finnish = "fi"
    case slovenian = "sl"
    case armenian = "hy"
    case azerbaijani = "az"
    case kyrgyz = "ky"
    case tajik = "tg"
    case turkmen = "tk"

    /// The languages in the guide files. The other languages are in the translation files.
    static let sourceLanguages: [Self] = [.english, .russian]

    var nativeName: String {
        Locale(identifier: rawValue).localizedString(forLanguageCode: rawValue)?.capitalized ?? rawValue
    }

    var voice: String {
        switch self {
        case .english: "en-US"
        case .russian: "ru-RU"
        case .portuguese: "pt-PT"
        default: rawValue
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
struct AppLocale: Equatable, Codable {
    static let worldwide = "001"
    static let regions = Locale.Region.isoRegions.map(\.identifier).filter {
        $0.count == 2 && $0.allSatisfy(\.isLetter)
    }

    static let suggested = AppLocale(language: .suggested(from: Locale.preferredLanguages), region: worldwide)

    var language: AppLanguage
    var region: String

    var homeRegion: String
    var guideLanguage: AppLanguage?
    var homeTimeZone: String?
    var travelRegions: [String] = []
    var formatRegion: String?

    init(language: AppLanguage, region: String) {
        self.language = language
        self.region = region
        homeRegion = region
    }

    init?(identifier: String) {
        if identifier.hasPrefix("v2:") {
            guard let value = try? JSONDecoder().decode(Self.self, from: Data(identifier.dropFirst(3).utf8)),
                  Self.valid(value.region), Self.valid(value.homeRegion),
                  value.formatRegion.map(Self.valid) ?? true,
                  value.homeTimeZone.map({ TimeZone(identifier: $0) != nil }) ?? true,
                  value.travelRegions.allSatisfy({ Self.regions.contains($0) }),
                  Set(value.travelRegions).count == value.travelRegions.count else { return nil }
            self = value
            return
        }
        // 0.1 saved one region. Preserve it for both home and current country.
        let parts = identifier.components(separatedBy: "-")
        guard parts.count == 2, let language = AppLanguage(rawValue: parts[0]),
              Self.valid(parts[1]) else { return nil }
        self.init(language: language, region: parts[1])
    }

    private static func valid(_ code: String) -> Bool {
        code == worldwide || regions.contains(code)
    }

    var identifier: String {
        if self == AppLocale(language: language, region: region) { return "\(language.rawValue)-\(region)" }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(self) else { return "" }
        return "v2:" + String(decoding: data, as: UTF8.self)
    }

    var currentLocale: Locale { Locale(identifier: "\(language.rawValue)-\(region)") }

    var locale: Locale {
        guard let formatRegion else { return currentLocale }
        return Locale(identifier: Locale.Language(identifier: "und-\(formatRegion)").maximalIdentifier)
    }

    var guides: Self {
        var value = self
        value.language = guideLanguage ?? language
        return value
    }

    var currency: String? { region == Self.worldwide ? nil : currentLocale.currency?.identifier }

    func regionName(_ code: String) -> String {
        if code == Self.worldwide { return text("Worldwide") }
        return currentLocale.localizedString(forRegionCode: code) ?? code
    }

    func text(_ value: String.LocalizationValue) -> String {
        text(value, table: "Localizable")
    }

    /// Reads a string catalog that belongs to one feature.
    func text(_ value: String.LocalizationValue, table: String) -> String {
        let bundle = Bundle.main.url(forResource: language.rawValue, withExtension: "lproj")
            .flatMap(Bundle.init(url:)) ?? .main
        return String(localized: value, table: table, bundle: bundle, locale: currentLocale)
    }

    func timestamp(_ date: Date) -> String {
        // Read the default zone for each timestamp. It can change while the app runs.
        var style = Date.FormatStyle.dateTime.day().month().year().hour().minute().locale(locale)
        style.timeZone = NSTimeZone.default
        return date.formatted(style)
    }

    var resources: RegionalResources { RegionalCatalog.bundled?.resources(for: region) ?? .general }

    func homeTimestamp(_ date: Date) -> String? {
        guard let homeTimeZone, let zone = TimeZone(identifier: homeTimeZone) else { return nil }
        var style = Date.FormatStyle.dateTime.day().month().hour().minute().locale(locale)
        style.timeZone = zone
        return date.formatted(style) + " · " + homeTimeZone
    }
}

extension EnvironmentValues {
    @Entry var appLocale: AppLocale = .suggested
}
