import Foundation

/// The search words for the guides and the kinds of places in all interface languages. The guides themselves have them only in English and Russian.
/// `docs/SEARCH.md` describes the file.
struct SearchTerms {
    struct Words: Decodable {
        let names: String?
        let terms: String?
        /// Complete queries only. A word such as "ice" must not select "ice storm".
        let exact: [String]?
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
        let urgent = Set(SearchTerms.urgent.map(\.id))
        // As in the index of `GuideSearch`, a key with "call." is a subject without a guide.
        return PhraseIndex(phrases: guides.sorted { $0.key < $1.key }.flatMap { id, phrases in phrases.map { ExamplePhrase(id: id.hasPrefix("call.") ? SearchTerms.call : id, text: $0.text, danger: $0.danger || urgent.contains(id)) } })
    }
}

/// Searches the guides that the user can open. The title and the text of a hidden or withdrawn guide are not in the index.
struct GuideSearch: Sendable {
    private let guides: [String: Guide]
    private let index: SearchIndex
    private let exact: [String: String]
    // Verbs such as "hit" and common nouns such as "current" also describe assault or electrical injury.
    // Index the hazard names and complete phrases for these guides, without isolated words from the steps.
    private static let phraseSubjects: Set<String> = ["lightning-strike", "swept-away"]

    private static func key(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "ё", with: "е")
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    private func exactGuide(_ id: String) -> Guide? {
        guides[hidden.contains(id) ? SearchTerms.call : id]
    }
    private let phrases: PhraseIndex?
    /// The urgent guides that the user cannot open.
    private let hidden: Set<String>
    private let language: String
    private let direct: [String: String]
    private let details: SearchIndex
    private let signals: [String: Set<String>]
    private static let distinguishingWords: [String: Set<String>] = causes.mapValues {
        Set(normalize($0).split(separator: " ").map(String.init))
    }

    /// These guides need a specific cause or setting. "Hit" alone does not imply lightning,
    /// and an unspecified overdose does not establish opioid use.
    private static let specific: Set<String> = [
        "avalanche-caught", "lightning-strike", "wildfire-outdoors", "rockfall", "sinking-car", "strong-wind",
        "unresponsive", "difficulty-breathing", "minor-wound", "fainting", "internal-bleeding", "embedded-object",
        "open-chest", "spine-injury", "amputation", "crush-injury", "opioid-overdose", "swallowed-battery-magnet",
        "chemical-burn", "smoke-inhalation", "febrile-seizure", "maternal-emergency",
        "tooth-injury", "insect-sting", "abdominal-pain", "suicide-risk"
    ]

    private static let causes: [String: String] = [
        "opioid-overdose": "opioid opioids heroin fentanyl naloxone героин фентанил налоксон опиоиды опиоидов",
        "chemical-burn": "chemical acid alkali химический кислотой щёлочью",
        "swallowed-battery-magnet": "battery magnet magnets батарейку магниты магнит",
        "smoke-inhalation": "smoke fumes дымом надышался угорел",
        "open-chest": "sucking свистит пузырится",
        "unresponsive": "unresponsive collapsed",
        "difficulty-breathing": "breathless breathlessness одышка задыхаюсь",
        "spine-injury": "spine spinal позвоночник позвоночника",
        "amputation": "amputation amputated ампутация оторвало",
    ]

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    // A hidden choking guide can otherwise displace the available child CPR guide.
    // Require an explicit age AND absence of breathing. Breathlessness alone is different.
    private static let children = Set(normalize("""
        child kid baby infant newborn toddler daughter son ребёнок младенец малыш грудничок новорождённый дочка дочь
        malysh rebenok kind säugling baby neugeborenes enfant bébé nourrisson niño niña bebé hijo hija
        bambino bambina neonato dziecko niemowlę noworodek дитина дитинка немовля малюк ბავშვი ბავშვმა ჩვილი bavshvi
        """).split(separator: " ").map(String.init))
    private static let absentBreathing = ["not breathing", "stopped breathing", "no breathing", "не дышит", "нет дыхания",
        "перестал дышать", "перестала дышать", "ne dyshit", "atmet nicht", "ne respire plus", "ne respire pas",
        "no respira", "non respira", "nie oddycha", "не дихає", "არ სუნთქავს", "ar suntqavs"]

    /// Keep a broad symptom ahead of a specific diagnosis unless there is evidence for that diagnosis.
    private func ranked(_ text: String) -> [String] {
        let general = index.search(query: text)
        let words = Set(Self.normalize(text).split(separator: " ").map(String.init))
        guard !words.isEmpty else { return [] }
        let candidates = details.search(query: text).filter { id in
            guard let terms = signals[id] else { return false }
            return !terms.isDisjoint(with: words)
        }
        guard let id = candidates.first else { return general }
        let hasCause = Self.distinguishingWords[id]?.isDisjoint(with: words) == false
        if general.isEmpty || hasCause || (words.count > 1 && words.isSubset(of: signals[id] ?? [])) {
            return candidates + general
        }
        // Keep the general route first, including the emergency call for a missing guide.
        return general + candidates
    }

    private func priority(_ text: String) -> String? {
        let query = Self.normalize(text)
        guard !query.isEmpty else { return nil }
        if !Self.children.isDisjoint(with: query.split(separator: " ").map(String.init)),
           Self.absentBreathing.contains(where: { " \(query) ".contains(" \($0) ") }) {
            return "cpr-child"
        }
        let words = Set(query.split(separator: " ").map(String.init))
        if !words.isDisjoint(with: ["кровь", "крови", "кровотечение", "кров"]),
           !words.isDisjoint(with: ["хлещет", "сильно", "сильное", "фонтаном", "тече", "рясно"]) {
            return "severe-bleeding"
        }
        if let id = exact[Self.key(text)] { return id }
        guard let id = direct[query], guides[id] != nil || hidden.contains(id) else { return nil }
        return id
    }

    func isUnavailableEmergency(_ text: String) -> Bool {
        if let id = priority(text) { return hidden.contains(id) }
        return ranked(text).first == SearchTerms.call && guides[SearchTerms.call] == nil
    }

    init(_ app: AppLocale, library: GuideLibrary = .bundled) {
        let guides = Guide.catalog(app, library: library)
        // The words of the user can be in the language of the interface, in the language of the guides or in English.
        let languages = [app.language, app.guides.language, .english].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        var aliases: [String: String] = [:]
        for (id, entries) in SearchTerms.bundled {
            for language in languages {
                for query in entries[language.rawValue]?.exact ?? [] {
                    aliases[Self.key(query)] = id
                }
            }
        }
        for id in Self.phraseSubjects {
            for language in languages {
                for phrase in GuidePhrases.bundled[language.rawValue]?[id] ?? [] {
                    aliases[Self.key(phrase.text)] = id
                }
            }
        }
        exact = aliases
        var matches: [String: Set<String>] = [:]
        for id in FirstAidSection.identifiers.union(Self.specific) {
            for language in languages {
                if let name = SearchTerms.bundled[id]?[language.rawValue]?.names {
                    matches[Self.normalize(name), default: []].insert(id)
                }
            }
        }
        for id in Self.specific {
            for language in languages {
                for phrase in GuidePhrases.bundled[language.rawValue]?[id] ?? [] {
                    matches[Self.normalize(phrase.text), default: []].insert(id)
                }
            }
        }
        for guide in guides where Self.specific.contains(guide.id) {
            matches[Self.normalize(guide.title), default: []].insert(guide.id)
        }
        direct = matches.compactMapValues { $0.count == 1 ? $0.first : nil }
        let shown = Set(guides.map(\.id))
        language = app.language.rawValue
        phrases = GuidePhrases.indexes[language]
        hidden = Set(SearchTerms.urgent.map(\.id)).subtracting(shown)
        self.guides = Dictionary(guides.map { ($0.id, $0) }) { first, _ in first }
        func terms(_ guide: GuideDocument) -> String {
            if Self.phraseSubjects.contains(guide.id) { return "" }
            return (languages.compactMap { guide.terms[$0.rawValue] } + [SearchTerms.join(guide.id, languages, \.terms)]).joined(separator: " ")
        }
        // The text of a guide that the user cannot open gives the emergency call and not a guide with a similar name.
        let broad = SearchTerms.urgent.filter { !Self.specific.contains($0.id) }
        let calls = broad.filter { !shown.contains($0.id) }.map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0.id, languages, \.names), terms: terms($0), text: "", urgent: true, general: false)
        }
        // A report of imminent suicide or birth still needs the emergency call first.
        let subjects = SearchTerms.bundled.keys.filter { $0.hasPrefix("call.") }.sorted().map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0, languages, \.names), terms: SearchTerms.join($0, languages, \.terms), text: "", urgent: true, general: false)
        }
        // The first of two equal results wins.
        let entries = guides.map { guide in
            let isCall = guide.id == SearchTerms.call
            let names = SearchTerms.join(guide.id, languages, \.names)
            if Self.phraseSubjects.contains(guide.id) {
                return SearchEntry(id: guide.id, title: "", names: names, terms: "", text: "",
                                   urgent: guide.urgency == .immediate, general: false)
            }
            return SearchEntry(id: guide.id, title: guide.title,
                               names: isCall ? names + " " + guide.keywords : names,
                               terms: isCall ? broad.map { SearchTerms.join($0.id, languages, \.names) + " " + terms($0) }.joined(separator: " ")
                                   : guide.keywords + " " + SearchTerms.join(guide.id, languages, \.terms),
                               text: ([guide.scope ?? ""] + guide.steps.map(\.text)).joined(separator: " "),
                               urgent: guide.urgency == .immediate, general: isCall)
        }
        index = SearchIndex(entries: subjects + calls + entries.filter { !Self.specific.contains($0.id) })
        var variants = entries.filter { Self.specific.contains($0.id) }
        variants += SearchTerms.urgent.filter { Self.specific.contains($0.id) && !shown.contains($0.id) }.map {
            SearchEntry(id: $0.id, title: "", names: SearchTerms.join($0.id, languages, \.names),
                        terms: terms($0), text: "", urgent: true, general: false)
        }
        signals = Dictionary(uniqueKeysWithValues: variants.map { entry in
            let terms = [entry.title, entry.names, Self.causes[entry.id] ?? ""].joined(separator: " ")
            let words = Self.normalize(terms).split(separator: " ").filter { $0.count >= 4 }.map(String.init)
            return (entry.id, Set(words))
        })
        details = SearchIndex(entries: variants)
    }

    /// The subjects of a complete text. The emergency call is not a subject.
    func subjects(_ text: String) -> [(guide: Guide, subject: TextSubject)] {
        if let id = exact[Self.key(text)] {
            guard let guide = guides[id] else { return [] }
            return [(guide, TextSubject(id: id, isCertain: true))]
        }
        return (index.subjects(text: text, language: language) + details.subjects(text: text, language: language)).compactMap { subject in guides[subject.id].map { ($0, subject) } }
    }

    /// A guide for a question. `isDanger` is true if the question can be about danger to life now.
    struct Near {
        let guide: Guide
        let isDanger: Bool
        let score: Float
    }

    /// The guides for a question, best first: the example phrases together with the ordinary search. Almost each text finds a guide, so this is not a sign of an answer.
    func near(_ text: String) -> [Near] {
        if let id = priority(text) {
            guard let guide = guides[id] ?? guides[SearchTerms.call] else { return [] }
            return [Near(guide: guide, isDanger: guide.urgency == .immediate, score: 1)]
        }
        let ordinary = ranked(text)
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

    /// The nearest phrase describes danger to life. Only English and Russian have phrases.
    func isNearDanger(_ text: String) -> Bool {
        if let id = priority(text), hidden.contains(id) || guides[id]?.urgency == .immediate { return true }
        return phrases?.isDanger(text: text, ordinary: ranked(text)) ?? false
    }

    /// The first guide for an urgent text. `certain` has its subjects from `SubjectCheck`. The emergency call is first if no guide is certainly about the text, because a guide about another subject is wrong.
    func urgent(_ text: String, certain: Set<String>) -> Guide? {
        if let id = priority(text), hidden.contains(id) || guides[id]?.urgency == .immediate {
            return guides[id] ?? guides[SearchTerms.call]
        }
        let ordinary = ranked(text)
        let found = phrases?.find(text: text, ordinary: ordinary).map { ($0.id, $0.score) } ?? ordinary.map { ($0, 0) }
        func guide(_ id: String) -> Guide? { guides[id].flatMap { $0.urgency == .immediate ? $0 : nil } }
        if let id = found.first(where: { certain.contains($0.0) && (hidden.contains($0.0) || guide($0.0) != nil) })?.0 { return guide(id) ?? guides[SearchTerms.call] }
        // A sign without a guide, such as a fall from a window, needs a nearer phrase than a text without such a sign.
        if let (id, score) = found.first, isNearDanger(text), score >= (tellsDanger(text: text, language: language) ? 0.55 : 0) { return guide(id) ?? guides[SearchTerms.call] }
        return guides[SearchTerms.call]
    }

    func find(_ text: String) -> [Guide] {
        if let id = priority(text) { return [exactGuide(id)].compactMap(\.self) }
        let found = ranked(text).map { hidden.contains($0) ? SearchTerms.call : $0 }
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
    private let language: String

    init(_ app: AppLocale) {
        search = GuideSearch(app, library: Self.guides)
        language = app.language.rawValue
    }

    /// The index reads only a short text, so a long one has several parts.
    private func parts(_ text: String) -> [String] {
        text.split(whereSeparator: { ".!?;\n".contains($0) }).flatMap { sentence in
            stride(from: 0, to: sentence.count, by: 150).map { String(sentence.dropFirst($0).prefix(200)) }
        }
    }

    /// A false mark shows the emergency call above the answer, and a missed emergency can cost a life. So the example phrases also count, although they mark some ordinary questions.
    func isUrgent(_ text: String) -> Bool { namesDanger(text) || parts(text).contains(where: search.isNearDanger) }

    /// Only the words of the text, without the example phrases. A false mark stops a translation completely.
    func namesDanger(_ text: String) -> Bool {
        parts(text).contains { part in
            tellsDanger(text: part, language: language) || search.subjects(part).contains { $0.guide.urgency == .immediate && $0.subject.isCertain }
        }
    }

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
