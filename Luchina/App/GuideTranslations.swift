import Foundation
import Synchronization

/// The guide text in the languages that the guide files do not contain. `docs/GUIDE_TRANSLATIONS.md` describes the files.
struct GuideTranslation: Decodable {
    /// The names of the files for the text outside the guides.
    static let regions = "app.regions", shelter = "app.shelter"

    let text: [String: String]
    /// In the order of the English phrases in `GuidePhrases.json`.
    let phrases: [String]

    private static let loaded = Mutex<[String: [String: Self?]]>([:])

    /// The app reads a file only when a screen needs it. Some checks ask for one guide in all languages, and one language has hundreds of files.
    static func file(_ id: String, _ language: String) -> Self? {
        guard AppLanguage(rawValue: language).map({ !AppLanguage.sourceLanguages.contains($0) }) == true else { return nil }
        return loaded.withLock { cache in
            if let found = cache[language]?[id] { return found }
            let file = Bundle.main.url(forResource: id, withExtension: "json", subdirectory: "GuideTranslations/\(language)")
                .flatMap { try? JSONDecoder().decode(Self.self, from: Data(contentsOf: $0)) }
            cache[language, default: [:]].updateValue(file, forKey: id)
            return file
        }
    }

    static func all(_ language: String) -> [String: Self] {
        GuideLibrary.names("GuideTranslations/\(language)").reduce(into: [:]) { $0[$1] = file($1, language) }
    }
}

/// One text of a guide. A guide file has it in English and Russian. A text of a bundled guide also knows its place in the translation files.
struct GuideText: Decodable {
    static let guide = CodingUserInfoKey(rawValue: "guide")!

    private let source: [String: String]
    private let guide: String?
    private let path: String

    init(from decoder: Decoder) throws {
        source = try decoder.singleValueContainer().decode([String: String].self)
        guide = decoder.userInfo[Self.guide] as? String
        path = guide == nil ? "" : decoder.codingPath.reduce("") { $0 + "/" + ($1.intValue.map(String.init) ?? $1.stringValue) }
    }

    var values: Dictionary<String, String>.Values { source.values }

    subscript(language: String) -> String? {
        source[language] ?? guide.flatMap { GuideTranslation.file($0, language)?.text[path] }
    }
}
