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

/// Searches the guides that the user can open. The title and the text of a hidden or withdrawn guide are not in the index.
struct GuideSearch {
    private let guides: [String: Guide]
    private let index: SearchIndex

    init(_ app: AppLocale, library: GuideLibrary = .bundled) {
        let guides = Guide.catalog(app, library: library)
        // The words of the user can be in the language of the interface, in the language of the guides or in English.
        let languages = [app.language, app.guides.language, .english].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        let shown = Set(guides.map(\.id))
        self.guides = Dictionary(guides.map { ($0.id, $0) }) { first, _ in first }
        func terms(_ guide: GuideDocument) -> String {
            (languages.compactMap { guide.terms[$0.rawValue] } + [SearchTerms.join(guide.id, languages, \.terms)]).joined(separator: " ")
        }
        // The text of a guide that the user cannot open gives the emergency call and not a guide with a similar name.
        let calls = SearchTerms.urgent.filter { !shown.contains($0.id) }.map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0.id, languages, \.names), terms: terms($0), text: "", urgent: true, general: false)
        }
        // A birth or a suicide has no guide. Without an entry of its own, a guide with a similar word would be first.
        let subjects = SearchTerms.bundled.keys.filter { $0.hasPrefix("call.") }.sorted().map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0, languages, \.names), terms: SearchTerms.join($0, languages, \.terms), text: "", urgent: true, general: false)
        }
        // The first of two equal results wins.
        index = SearchIndex(entries: subjects + calls + guides.map { guide in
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

    func find(_ text: String) -> [Guide] {
        let found = index.search(query: text)
        // The best match is a hidden urgent guide and there is no number to call. A similar guide can be wrong, for example for a baby.
        if found.first == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var shown = Set<String>()
        return found.filter { shown.insert($0).inserted }.compactMap { guides[$0] }
    }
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
