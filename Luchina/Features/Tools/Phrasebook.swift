import Foundation

struct Phrase: Decodable, Identifiable {
    enum Topic: String, Decodable, CaseIterable {
        case medical, danger, allergies, water, shelter, way, family, communication
    }

    let id: String
    let topic: Topic
    let urgent: Bool
}

struct Phrasebook {
    static let languages = ["en", "ru", "de", "fr", "es", "it", "pl", "uk", "ka",
                            "pt", "nl", "ro", "cs", "el", "bg", "hu",
                            "kk", "hy", "az", "be", "uz", "ky",
                            "lt", "lv", "et", "sv", "da", "fi", "sl", "tg", "tk"]

    let phrases: [Phrase]
    private let texts: [String: [String: String]]

    static let bundled: Phrasebook = {
        return Phrasebook(files: read("Phrasebook"))
    }()

    static func read(_ folder: String) -> [String: Data] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? []
        return urls.reduce(into: [:]) { $0[$1.deletingPathExtension().lastPathComponent] = try? Data(contentsOf: $1) }
    }

    init(files: [String: Data]) {
        struct Index: Decodable { let format: Int; let phrases: [Phrase] }
        struct File: Decodable { let format: Int; let language: String; let phrases: [String: String] }
        guard let indexData = files["index"], let index = try? JSONDecoder().decode(Index.self, from: indexData), index.format == 1 else {
            phrases = []
            texts = [:]
            return
        }
        phrases = index.phrases
        var texts: [String: [String: String]] = [:]
        for language in Self.languages {
            guard let data = files[language], let file = try? JSONDecoder().decode(File.self, from: data),
                  file.format == 1, file.language == language, Set(file.phrases.keys) == Set(index.phrases.map(\.id)),
                  file.phrases.values.allSatisfy({ $0.contains { !$0.isWhitespace } }) else { continue }
            texts[language] = file.phrases
        }
        self.texts = texts
    }

    var available: [String] { Self.languages.filter { texts[$0] != nil } }

    func text(_ phrase: Phrase, in language: String) -> String? {
        texts[language]?[phrase.id]
    }

    func meaning(_ phrase: Phrase, for language: AppLanguage) -> String {
        texts[language.rawValue]?[phrase.id] ?? texts["en"]?[phrase.id] ?? phrase.id
    }

    func isTranslation(_ language: String, for interface: AppLanguage) -> Bool {
        language != "en" || interface != .english
    }

    func suggestion(for app: AppLocale) -> String? {
        guard app.region != AppLocale.worldwide,
              let code = Locale.Language(identifier: Locale.Language(identifier: "und-\(app.region)").maximalIdentifier).languageCode?.identifier,
              code != app.language.rawValue, available.contains(code) else { return nil }
        return code
    }
}
