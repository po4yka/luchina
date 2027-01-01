import Foundation
import Synchronization

struct GuideTranslation: Decodable {
    static let regions = "app.regions", shelter = "app.shelter"

    let text: [String: String]
    let phrases: [String]

    private static let loaded = Mutex<[String: [String: Self]]>([:])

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
