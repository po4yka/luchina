import Foundation

/// The search words for the guides and the kinds of places in all interface languages. The guides themselves have them only in English and Russian.
/// `docs/SEARCH.md` describes the file.
struct SearchTerms {
    struct Words: Decodable {
        let names: String?
        let terms: String?
    }

    static let call = "emergency-call"

    static let bundled: [String: [String: Words]] = Bundle.main.url(forResource: "SearchTerms", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: Words]].self, from: Data(contentsOf: $0)) } ?? [:]

    /// The urgent subjects, also of the guides that wait for a review.
    static let urgent = GuideLibrary.bundledFiles.compactMap { try? GuideDocument.load($0.value, id: $0.key) }.filter { $0.urgency == .immediate }

    static func join(_ id: String, _ languages: [AppLanguage], _ words: KeyPath<Words, String?>) -> String {
        languages.compactMap { bundled[id]?[$0.rawValue]?[keyPath: words] }.joined(separator: " ")
    }
}

/// Example phrases for each guide, as people type them, in English and Russian. They are not a part of the content of a guide. `docs/ANSWERS.md` describes the file.
struct GuidePhrases: Decodable {
    let text: String
    /// The phrase describes danger to life now, but its guide is not urgent.
    let danger: Bool

    static let bundled: [String: [String: [GuidePhrases]]] = Bundle.main.url(forResource: "GuidePhrases", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: [GuidePhrases]]].self, from: Data(contentsOf: $0)) } ?? [:]

    /// Also has the guides that wait for a review, so that a similar guide does not take their place.
    fileprivate static let indexes: [String: PhraseIndex] = bundled.mapValues { guides in
        PhraseIndex(phrases: guides.sorted { $0.key < $1.key }.flatMap { id, phrases in phrases.map { ExamplePhrase(id: id, text: $0.text, danger: $0.danger) } })
    }
}

/// Searches the guides that the user can open. The title and the text of a hidden or withdrawn guide are not in the index.
struct GuideSearch: Sendable {
    private let guides: [String: Guide]
    private let index: SearchIndex
    private let phrases: PhraseIndex?
    /// The urgent guides that the user cannot open.
    private let hidden: Set<String>

    init(_ app: AppLocale, library: GuideLibrary = .bundled) {
        let guides = Guide.catalog(app, library: library)
        // The words of the user can be in the language of the interface, in the language of the guides or in English.
        let languages = [app.language, app.guides.language, .english].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        let shown = Set(guides.map(\.id))
        phrases = GuidePhrases.indexes[app.language.rawValue]
        hidden = Set(SearchTerms.urgent.map(\.id)).subtracting(shown)
        self.guides = Dictionary(guides.map { ($0.id, $0) }) { first, _ in first }
        func terms(_ guide: GuideDocument) -> String {
            (languages.compactMap { guide.terms[$0.rawValue] } + [SearchTerms.join(guide.id, languages, \.terms)]).joined(separator: " ")
        }
        // The text of a guide that the user cannot open gives the emergency call and not a guide with a similar name.
        let calls = SearchTerms.urgent.filter { !shown.contains($0.id) }.map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0.id, languages, \.names), terms: terms($0), text: "", urgent: true, general: false)
        }
        // The first of two equal results wins.
        index = SearchIndex(entries: calls + guides.map { guide in
            let isCall = guide.id == SearchTerms.call
            let names = SearchTerms.join(guide.id, languages, \.names)
            return SearchEntry(id: guide.id, title: guide.title,
                               names: isCall ? names + " " + guide.keywords : names,
                               terms: isCall ? SearchTerms.urgent.map { SearchTerms.join($0.id, languages, \.names) + " " + terms($0) }.joined(separator: " ")
                                   : guide.keywords + " " + SearchTerms.join(guide.id, languages, \.terms),
                               text: ([guide.scope ?? ""] + guide.steps.map(\.text)).joined(separator: " "),
                               urgent: guide.urgency == .immediate, general: isCall)
        })
    }

    /// The subjects of a complete text. The emergency call is not a subject.
    func subjects(_ text: String) -> [(guide: Guide, subject: TextSubject)] {
        index.subjects(text: text).compactMap { subject in guides[subject.id].map { ($0, subject) } }
    }

    /// A guide for a question. `isDanger` is true if the question can be about danger to life now.
    struct Near {
        let guide: Guide
        let isDanger: Bool
        let score: Float
    }

    /// The guides for a question, best first: the example phrases together with the ordinary search. Almost each text finds a guide, so this is not a sign of an answer.
    func near(_ text: String) -> [Near] {
        let ordinary = index.search(query: text)
        let found = phrases?.find(text: text, ordinary: ordinary) ?? ordinary.enumerated().map { PhraseMatch(id: $1, score: 0.1 / Float($0 + 1), danger: false) }
        // As in `find`: the call takes the place of a hidden urgent guide, and without a number a similar guide can be wrong.
        func id(_ match: PhraseMatch) -> String { hidden.contains(match.id) ? SearchTerms.call : match.id }
        if let first = found.first, id(first) == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var known = Set<String>()
        return found.compactMap { match in
            guard known.insert(id(match)).inserted, let guide = guides[id(match)] else { return nil }
            return Near(guide: guide, isDanger: guide.urgency == .immediate || match.danger, score: match.score)
        }
    }

    func find(_ text: String) -> [Guide] {
        let found = index.search(query: text)
        // The best match is a hidden urgent guide and there is no number to call. A similar guide can be wrong, for example for a baby.
        if found.first == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var shown = Set<String>()
        return found.filter { shown.insert($0).inserted }.compactMap { guides[$0] }
    }
}

/// Tells which subject a text has, also if its guide waits for a review. Use the result only to decide what the app must not write. Never show it.
struct SubjectCheck: Sendable {
    /// A withdrawn guide is still a dangerous subject.
    private static let guides = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: Data(#"{"format":1,"withdrawn":[]}"#.utf8), showHidden: true)
    private let search: GuideSearch

    init(_ app: AppLocale) { search = GuideSearch(app, library: Self.guides) }

    /// The index reads only a short text, so a long one has several parts.
    private func parts(_ text: String) -> [String] {
        text.split(whereSeparator: { ".!?;\n".contains($0) }).flatMap { sentence in
            stride(from: 0, to: sentence.count, by: 150).map { String(sentence.dropFirst($0).prefix(200)) }
        }
    }

    func isUrgent(_ text: String) -> Bool { parts(text).contains { search.subjects($0).contains { $0.guide.urgency == .immediate && $0.subject.isCertain } } }

    /// The guides about the subject of the text.
    func certain(_ text: String) -> Set<String> { Set(parts(text).flatMap { search.subjects($0) }.filter { $0.subject.isCertain }.map { $0.guide.id }) }

    /// A subject that needs a review of its medical and safety content.
    func needsReview(_ text: String) -> Bool { isAboutHealth(text: text) || isUrgent(text) || parts(text).contains { search.subjects($0).contains { $0.guide.medical && $0.subject.isCertain } } }
}

/// Finds the kinds of places for a text, also with another word form or writing system.
struct PlaceKindSearch: Sendable {
    private let index: SearchIndex

    init(_ app: AppLocale) {
        index = SearchIndex(entries: PlaceKind.allCases.map { kind in
            SearchEntry(id: kind.rawValue, title: kind.title(app), names: kind.single(app), terms: SearchTerms.join("place." + kind.rawValue, [app.language, .english], \.terms),
                        text: "", urgent: false, general: false)
        })
    }

    func find(_ text: String) -> [PlaceKind] { index.search(query: text).compactMap(PlaceKind.init) }
}

/// Keeps the index for one language and one state of the installed guides.
@MainActor
final class GuideSearchCache {
    private var saved: (app: AppLocale, revision: Int, search: GuideSearch)?

    func search(_ app: AppLocale, revision: Int) -> GuideSearch {
        if let saved, saved.app == app, saved.revision == revision { return saved.search }
        let search = GuideSearch(app)
        saved = (app, revision, search)
        return search
    }
}
