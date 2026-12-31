import Foundation
import Synchronization

/// The guide text in the languages that the guide files do not contain. `docs/GUIDE_TRANSLATIONS.md` describes the files.
struct GuideTranslation: Decodable {
    /// The names of the files for the text outside the guides.
    static let regions = "app.regions", shelter = "app.shelter"

    let text: [String: String]
    /// In the order of the English phrases in `GuidePhrases.json`.
    let phrases: [String]

    private static let loaded = Mutex<[String: [String: Self]]>([:])

    /// The app reads a language only when a screen needs it.
    static func all(_ language: String) -> [String: Self] {
        guard AppLanguage(rawValue: language).map({ !AppLanguage.sourceLanguages.contains($0) }) == true else { return [:] }
        return loaded.withLock { cache in
            if let found = cache[language] { return found }
            let files = GuideLibrary.read("GuideTranslations/\(language)").compactMapValues { try? JSONDecoder().decode(Self.self, from: $0) }
            cache[language] = files
            return files
        }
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
        source[language] ?? guide.flatMap { GuideTranslation.all(language)[$0]?.text[path] }
    }
}
