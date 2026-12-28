import CryptoKit
import Foundation

/// One entry of `Phrasebook/index.json`. `docs/PHRASEBOOK.md` describes the files and the review.
struct Phrase: Decodable, Identifiable {
    enum Topic: String, Decodable, CaseIterable {
        case medical, danger, allergies, water, shelter, way, family, communication
    }

    let id: String
    let topic: Topic
    /// A wrong translation can delay help or cause harm.
    let urgent: Bool
}

/// The review record of one language. It needs checks by models of two vendors and the decision of the owner, the same as a guide.
struct PhraseReview: Decodable {
    struct Check: Decodable {
        struct Finding: Decodable { let resolution: String? }
        let vendor: GuideReview.Vendor
        let content: String
        let findings: [Finding]
    }

    struct Decision: Decodable {
        let result: String
        /// Always `owner`. A model cannot approve.
        let by: String
        let content: String
    }

    let content: String
    let checks: [Check]
    let decision: Decision?

    func approves(_ content: String) -> Bool {
        guard let decision, decision.result == "approved", decision.by == "owner", decision.content == content,
              checks.allSatisfy({ $0.findings.allSatisfy { $0.resolution?.contains { !$0.isWhitespace } == true } }) else { return false }
        return Set(checks.filter { $0.content == content }.map(\.vendor)).count >= 2
    }

    /// Identifies the phrases of one language and the list with their topics and urgency.
    static func content(index: Data, language: Data) -> String {
        SHA256.hash(data: index + language).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

/// These languages are separate from the interface languages.
struct Phrasebook {
    /// The first 22 languages of the rollout in `docs/ROADMAP.md`, in the same order.
    static let languages = ["en", "ru", "de", "fr", "es", "it", "pl", "uk", "ka",
                            "pt", "nl", "ro", "cs", "el", "bg", "hu",
                            "kk", "hy", "az", "be", "uz", "ky"]

    let phrases: [Phrase]
    private let texts: [String: [String: String]]
    /// Languages with complete checks and an approval by the owner.
    let reviewed: Set<String>
    private let showHidden: Bool

    static let bundled: Phrasebook = {
        #if DEBUG
        let showHidden = ProcessInfo.processInfo.arguments.contains("-showHiddenPhrases")
        #else
        let showHidden = false
        #endif
        return Phrasebook(files: read("Phrasebook"), reviews: read("Phrasebook/Reviews"), showHidden: showHidden)
    }()

    static func read(_ folder: String) -> [String: Data] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? []
        return urls.reduce(into: [:]) { $0[$1.deletingPathExtension().lastPathComponent] = try? Data(contentsOf: $1) }
    }

    /// An invalid language file is left out.
    init(files: [String: Data], reviews: [String: Data], showHidden: Bool = false) {
        struct Index: Decodable { let format: Int; let phrases: [Phrase] }
        struct File: Decodable { let format: Int; let language: String; let phrases: [String: String] }
        self.showHidden = showHidden
        guard let indexData = files["index"], let index = try? JSONDecoder().decode(Index.self, from: indexData), index.format == 1 else {
            phrases = []
            texts = [:]
            reviewed = []
            return
        }
        phrases = index.phrases
        var texts: [String: [String: String]] = [:]
        var reviewed: Set<String> = []
        for language in Self.languages {
            guard let data = files[language], let file = try? JSONDecoder().decode(File.self, from: data),
                  file.format == 1, file.language == language, Set(file.phrases.keys) == Set(index.phrases.map(\.id)),
                  file.phrases.values.allSatisfy({ $0.contains { !$0.isWhitespace } }) else { continue }
            texts[language] = file.phrases
            if let review = reviews[language].flatMap({ try? JSONDecoder().decode(PhraseReview.self, from: $0) }),
               review.approves(PhraseReview.content(index: indexData, language: data)) { reviewed.insert(language) }
        }
        self.texts = texts
        self.reviewed = reviewed
    }

    var available: [String] { Self.languages.filter { texts[$0] != nil } }

    func hidesUrgent(_ language: String) -> Bool { !showHidden && !reviewed.contains(language) }

    /// The text for the other person. An urgent phrase has no text before the approval.
    func text(_ phrase: Phrase, in language: String) -> String? {
        phrase.urgent && hidesUrgent(language) ? nil : texts[language]?[phrase.id]
    }

    /// The same phrase in the interface language explains the meaning.
    func meaning(_ phrase: Phrase, for language: AppLanguage) -> String {
        texts[language.rawValue]?[phrase.id] ?? texts["en"]?[phrase.id] ?? phrase.id
    }

    /// No person checks the translations, so the warning also stays after the approval. English is the source.
    func isTranslation(_ language: String, for interface: AppLanguage) -> Bool {
        language != "en" || interface != .english
    }

    /// The usual language of the current country, if the phrasebook has it.
    func suggestion(for app: AppLocale) -> String? {
        guard app.region != AppLocale.worldwide,
              let code = Locale.Language(identifier: Locale.Language(identifier: "und-\(app.region)").maximalIdentifier).languageCode?.identifier,
              code != app.language.rawValue, available.contains(code) else { return nil }
        return code
    }
}
