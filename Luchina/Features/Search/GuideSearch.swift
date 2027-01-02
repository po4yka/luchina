import Foundation
import Synchronization

struct SearchTerms {
    struct Words: Decodable {
        let names: String?
        let phrase: String?
        let terms: String?
        let exact: [String]?
    }

    static let call = "emergency-call"

    static let fireSubjects = GuideTopics.fireIDs.union(["wildfire-outdoors", "storage-fire"])

    static let bundled: [String: [String: Words]] = Bundle.main.url(forResource: "SearchTerms", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: Words]].self, from: Data(contentsOf: $0)) } ?? [:]

    static let specific = Set(GuideTopics.membership.compactMap { id, groups in
        groups.contains(.family) ? id : nil
    }).subtracting(["child-fever", "child-dehydration", "older-fall", "infant-feeding", "pets",
                    "sudden-confusion", "missing-child", "missing-relative", "family-drill", "family-separated",
                    "family-tracing", "lost-child", "missed-check-in", "missing-vulnerable-adult", "school-reunification", "hot-car"])

    static let urgent = GuideLibrary.bundledDocuments.values.filter { $0.urgency == .immediate }

    static func join(_ id: String, _ languages: [AppLanguage], _ words: KeyPath<Words, String?>) -> String {
        languages.compactMap { bundled[id]?[$0.rawValue]?[keyPath: words] }.joined(separator: " ")
    }
}

extension String {
    fileprivate var withoutArmenianSigns: String { filter { !"\u{55B}\u{55C}\u{55E}".contains($0) } }

    fileprivate var withoutLettersOfOneCase: String {
        var result = String.UnicodeScalarView()
        for letter in precomposedStringWithCanonicalMapping.unicodeScalars {
            switch letter {
            case "ё": result.append("е")
            case "ß": result.append(contentsOf: "ss".unicodeScalars)
            case "ı": result.append("i")
            case "\u{307}": break
            case "և": result.append(contentsOf: "եւ".unicodeScalars)
            case "ς": result.append("σ")
            case "ά": result.append("α")
            case "έ": result.append("ε")
            case "ή": result.append("η")
            case "ί", "ϊ", "ΐ": result.append("ι")
            case "ό": result.append("ο")
            case "ύ", "ϋ", "ΰ": result.append("υ")
            case "ώ": result.append("ω")
            default: result.append(letter)
            }
        }
        return String(result)
    }
}

struct GuidePhrases: Decodable {
    let text: String
    let danger: Bool

    static let bundled: [String: [String: [GuidePhrases]]] = Bundle.main.url(forResource: "GuidePhrases", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: [GuidePhrases]]].self, from: Data(contentsOf: $0)) } ?? [:]

    fileprivate static func translated(_ language: String) -> [String: String] {
        var matches = [String: Set<String>]()
        for (id, translation) in GuideTranslation.all(language) {
            let english = bundled["en"]?[id] ?? []
            guard english.count == translation.phrases.count else { continue }
            for (text, phrase) in zip(translation.phrases, english) {
                let isCall = id.hasPrefix("call.") || phrase.danger && !GuideLibrary.urgentOrder.contains(id)
                matches[key(text), default: []].insert(isCall ? SearchTerms.call : id)
            }
        }
        return matches.compactMapValues { $0.count == 1 ? $0.first : nil }
    }

    fileprivate static func key(_ text: String) -> String {
        text.lowercased().withoutLettersOfOneCase
            .withoutArmenianSigns.split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    fileprivate static let exact: [String: [String: String]] = {
        var result = [String: [String: String]]()
        for language in AppLanguage.allCases.map(\.rawValue) {
            var matches = [String: Set<String>]()
            for (id, words) in SearchTerms.bundled where !id.contains(".") {
                if let name = words[language]?.phrase { matches[key(name), default: []].insert(id) }
            }
            for (id, phrases) in bundled[language] ?? [:] {
                for phrase in phrases {
                    matches[key(phrase.text), default: []].insert(id.hasPrefix("call.") ? SearchTerms.call : id)
                }
            }
            result[language] = matches.compactMapValues {
                guard $0.count == 1, let id = $0.first, CoercionTopics.ids.contains(id) else { return nil }
                return id
            }
        }
        return result
    }()

    fileprivate static let danger = bundled.mapValues { guides in
        Set(guides.values.joined().filter(\.danger).map { key($0.text) })
    }

    private static let firePhrases: [String: String] = {
        var result: [String: String] = [:]
        for guides in bundled.values {
            for (id, phrases) in guides where SearchTerms.fireSubjects.contains(id) {
                for phrase in phrases { result[key(phrase.text)] = id }
            }
        }
        return result
    }()

    fileprivate static func fireGuide(for text: String) -> String? { firePhrases[key(text)] }

    fileprivate static let indexes: [String: PhraseIndex] = bundled.mapValues { guides in
        let urgent = Set(SearchTerms.urgent.map(\.id))
        return PhraseIndex(phrases: guides.filter { !SearchTerms.specific.contains($0.key) }.sorted { $0.key < $1.key }.flatMap { id, phrases in phrases.map { ExamplePhrase(id: id.hasPrefix("call.") ? SearchTerms.call : id, text: $0.text, danger: $0.danger || urgent.contains(id)) } })
    }
}

enum OrdinaryQuestions {
    static let bundled: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "OrdinaryQuestions", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: [String]].self, from: data)) ?? [:]
    }()
}

/// The guides for people that the answers compare with a question, also the withdrawn ones.
/// The tested limits and the vectors of the model do not include `safe-location-sharing`. Test the answers again before you add it.
private let answerDocuments = GuideLibrary.bundledDocuments.values.filter { !$0.id.hasPrefix("pet-") && $0.id != "safe-location-sharing" }.sorted { $0.id < $1.id }

struct GuideMeaningText: Sendable {
    let id: String?
    let danger: Bool
    let text: String

    static let bundled: [Self] = {
        let documents = answerDocuments
        let urgent = Set(SearchTerms.urgent.map(\.id))
        return GuidePhrases.bundled.sorted { $0.key < $1.key }.flatMap { language, guides in
            documents.compactMap { guide in
                guide.title[language].map { Self(id: guide.id, danger: urgent.contains(guide.id), text: MeaningModel.document($0 + ". " + (guide.scope?[language] ?? ""))) }
            } + guides.filter { !$0.key.hasPrefix("pet-") }.sorted { $0.key < $1.key }.flatMap { id, phrases in
                phrases.map { Self(id: id.hasPrefix("call.") ? SearchTerms.call : id, danger: $0.danger || id.hasPrefix("call.") || urgent.contains(id), text: MeaningModel.question($0.text)) }
            } + (OrdinaryQuestions.bundled[language] ?? []).map { Self(id: nil, danger: false, text: MeaningModel.question($0)) }
        }
    }()
}

private let guideIndexes: [String: GuideIndex] = {
    let documents = answerDocuments
    let urgent = Set(SearchTerms.urgent.map(\.id))
    return Dictionary(uniqueKeysWithValues: GuidePhrases.bundled.map { language, guides in
        let phrases = guides.filter { !$0.key.hasPrefix("pet-") }.sorted { $0.key < $1.key }.flatMap { id, phrases in
            phrases.map { ExamplePhrase(id: id.hasPrefix("call.") ? SearchTerms.call : id, text: $0.text, danger: $0.danger || id.hasPrefix("call.") || urgent.contains(id)) }
        } + documents.compactMap { guide in guide.title[language].map { ExamplePhrase(id: guide.id, text: $0, danger: urgent.contains(guide.id)) } }
        let words = documents.map { guide in
            let terms = SearchTerms.bundled[guide.id]?[language]
            return GuideWords(id: guide.id, text: [guide.title[language], guide.scope?[language], guide.terms[language], terms?.names, terms?.terms].compactMap(\.self).joined(separator: " "))
        }
        return (language, GuideIndex(phrases: phrases, words: words, ordinary: OrdinaryQuestions.bundled[language] ?? [], language: language))
    })
}()

struct GuideSearch: Sendable {
    /// The guides of the app.
    static let bundled = GuideLibrary.names("Guides")
    private static let hiddenFire = "call.fire"
    private static let nearUrgent: Float = 0.3
    private static let nearPart: Float = 0.7
    private static let scenarioPhrases = GuidePhrases.bundled.mapValues { guides in
        let urgent = Set(SearchTerms.urgent.map(\.id))
        return PhraseIndex(phrases: guides.keys.sorted().filter { SearchTerms.specific.contains($0) }.flatMap { id in
            (guides[id] ?? []).map { ExamplePhrase(id: id, text: $0.text, danger: $0.danger || urgent.contains(id)) }
        })
    }

    let hasMedical: Bool
    private let guides: [String: Guide]
    private let index: SearchIndex
    private let scenarioNames: [String: String]
    private let topicIndex: SearchIndex
    private let specificIndex: SearchIndex
    private let specificPhrases: PhraseIndex?
    private let animalIndex: SearchIndex
    private let exact: [String: String]
    private let completeTexts: [String: [String]]
    private let injuries: [String: (id: String, danger: Bool)]
    private static let phraseSubjects: Set<String> = ["lightning-strike", "swept-away", "botulism", "wild-food", "food-plan"]

    private static func key(_ text: String) -> String {
        GuidePhrases.key(text)
    }

    private static let violencePhrases: [String: String] = {
        var result = [String: String]()
        for language in GuidePhrases.bundled.values {
            for (id, examples) in language where GuideTopics.membership[id]?.contains(.violence) == true {
                for example in examples { result[key(example.text)] = id }
            }
        }
        return result
    }()

    static func violenceGuide(_ text: String) -> String? { violencePhrases[key(text)] }

    private static func injuryAliases(_ languages: [AppLanguage]) -> [String: (id: String, danger: Bool)] {
        var result: [String: (String, Bool)] = [:]
        let urgent = Set(SearchTerms.urgent.map(\.id))
        var ambiguous: Set<String> = []
        func add(_ text: String, _ id: String, danger: Bool) {
            let key = Self.key(text)
            guard !key.isEmpty, !ambiguous.contains(key) else { return }
            if let previous = result[key], previous.0 != id {
                result.removeValue(forKey: key)
                ambiguous.insert(key)
                return
            }
            result[key] = (id, danger || result[key]?.1 == true)
        }
        for (id, groups) in GuideTopics.membership where groups.contains(.injuries) {
            for language in languages {
                let code = language.rawValue
                if let name = SearchTerms.bundled[id]?[code]?.names {
                    add(name, id, danger: urgent.contains(id))
                }
                for phrase in GuidePhrases.bundled[code]?[id] ?? [] {
                    add(phrase.text, id, danger: urgent.contains(id) || phrase.danger)
                }
                if let texts = GuideTranslation.file(id, code)?.phrases,
                   let source = GuidePhrases.bundled["en"]?[id], texts.count == source.count {
                    for (text, phrase) in zip(texts, source) where phrase.danger {
                        add(text, id, danger: true)
                    }
                }
            }
        }
        return result
    }

    func isUnavailable(_ text: String) -> Bool {
        guard let match = injuries[Self.key(text)] else { return false }
        return guides[match.id] == nil
    }

    private func exactGuide(_ id: String, text: String) -> Guide? {
        if let injury = injuries[Self.key(text)], injury.id == id, guides[id] == nil {
            return injury.danger ? guides[SearchTerms.call] : nil
        }
        if guides[id] == nil, GuideTopics.membership[id]?.contains(.violence) == true { return guides[SearchTerms.call] }
        if guides[id] == nil, id == "older-fall" { return guides[SearchTerms.call] }
        return guides[hidden.contains(id) ? SearchTerms.call : id]
    }
    private let phrases: PhraseIndex?
    static let digitalSimilarity: Float = 0.75
    private let hasDigitalGuides: Bool
    private let hidden: Set<String>
    private let language: String
    private let meaning: QuestionMeaning?
    private let direct: [String: String]

    private static func normalize(_ text: String, language: String) -> String {
        switch language {
        case "uz": normalize(text.filter { !"'’‘ʻʼ`".contains($0) })
        case "ro": normalize(text.lowercased().replacing(/[țţ]/, with: "tz"))
        default: normalize(text)
        }
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .withoutLettersOfOneCase.withoutArmenianSigns.split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    private static let children = Set(normalize("""
        child kid baby infant newborn toddler daughter son ребёнок младенец малыш грудничок новорождённый дочка дочь
        malysh rebenok kind säugling baby neugeborenes enfant bébé nourrisson niño niña bebé hijo hija
        bambino bambina neonato dziecko niemowlę noworodek дитина дитинка немовля малюк ბავშვი ბავშვმა ჩვილი bavshvi
        """).split(separator: " ").map(String.init))
    private static let venues = Set([
        "hotel", "hotels", "гостиница", "отель", "hôtel", "albergo", "готель", "სასტუმრო",
        "library", "библиотека", "Bibliothek", "bibliothèque", "biblioteca", "biblioteka", "бібліотека", "ბიბლიოთეკა",
    ].map(normalize))

    private static let falls: Set = ["fell", "упал", "упала", "gestürzt", "tombé", "tombée", "cayó", "caduto", "caduta", "upadek", "впав", "впала", "падіння", "დაეცა"]

    private static let absentBreathing = ["not breathing", "stopped breathing", "no breathing", "не дышит", "нет дыхания",
        "перестал дышать", "перестала дышать", "ne dyshit", "atmet nicht", "ne respire plus", "ne respire pas",
        "no respira", "non respira", "nie oddycha", "не дихає", "არ სუნთქავს", "ar suntqavs"]

    private static let electricShock = [
        "electric shock", "electrocuted", "electrocution", "удар током", "ударило током", "током ударило", "бьёт током",
        "Stromschlag", "Stromunfall", "choc électrique", "électrisé", "descarga eléctrica", "electrocutado",
        "folgorazione", "scossa elettrica", "porażenie prądem", "poraził prąd", "удар струмом", "вдарило струмом",
        "დენის დარტყმა", "დენმა დაარტყა",
    ].map(normalize)

    private static let afterDrowning = [
        "after drowning", "after a drowning", "после утопления", "извлекли из воды",
        "nach dem Ertrinken", "nach Ertrinken", "aus dem Wasser gezogen",
        "après une noyade", "après noyade", "sorti de l’eau", "sortie de l’eau",
        "tras un ahogamiento", "tras ahogamiento", "sacaron del agua",
        "dopo un annegamento", "dopo annegamento", "tirato fuori dall’acqua", "tirata fuori dall’acqua",
        "po podtopieniu", "po utonięciu", "wyciągnięte z wody",
        "після утоплення", "витягли з води", "წყლიდან ამოიყვანეს", "დახრჩობის შემდეგ",
    ].map(normalize)

    private struct OwnWords {
        let children: Set<String>
        let absentBreathing, electricShock, afterDrowning: [String]
        let animals: Set<Substring>
        let notAnimals: [Substring]
    }

    private static let ownWords: [String: OwnWords] = LanguageWords.bundled.reduce(into: [:]) { result, item in
        let words = item.value
        func plain(_ text: String) -> String { normalize(text, language: item.key) }
        func isLatin(_ word: String) -> Bool { word.unicodeScalars.allSatisfy(\.isASCII) }
        let children = plain(words.children).split(separator: " ").map(String.init)
        let animals = words.animals.foldedForSearch.split(whereSeparator: \.isWhitespace)
        result[item.key] = OwnWords(
            children: Set(children).union(Self.children.filter { !isLatin($0) }),
            absentBreathing: words.absentBreathing.map(plain), electricShock: words.electricShock.map(plain), afterDrowning: words.afterDrowning.map(plain),
            animals: Set(animals).union(Self.animals.filter { !isLatin(String($0)) }),
            notAnimals: (words.bites + " " + words.people).foldedForSearch.split(whereSeparator: \.isWhitespace)
        )
    }

    private func priority(_ text: String) -> String? {
        let query = Self.normalize(text, language: language)
        guard !query.isEmpty else { return nil }
        let words = " \(query) ", own = Self.ownWords[language]
        func has(_ common: [String], _ list: KeyPath<OwnWords, [String]>) -> Bool {
            (common + (own?[keyPath: list] ?? [])).contains { words.contains(" \($0) ") }
        }
        if has(Self.absentBreathing, \.absentBreathing) {
            if has(Self.electricShock, \.electricShock) { return "electric-shock" }
            if !Self.animalQuery(text, language: language), WaterSearch.match(text) == "after-drowning" || has(Self.afterDrowning, \.afterDrowning) {
                return "after-drowning"
            }
            if !(own?.children ?? Self.children).isDisjoint(with: query.split(separator: " ").map(String.init)) { return "cpr-child" }
        }
        if let id = exact[Self.key(text)] { return id }
        guard let id = direct[Self.normalize(text)], guides[id] != nil || hidden.contains(id) else { return nil }
        return id
    }

    func isUnavailableEmergency(_ text: String) -> Bool {
        if let id = priority(text) { return hidden.contains(id) || id == SearchTerms.call && guides[id] == nil }
        return index.search(query: text).first == SearchTerms.call && guides[SearchTerms.call] == nil
    }

    private static func hasRolePhrase(_ id: String) -> Bool {
        SearchTerms.bundled[id]?["en"]?.phrase != nil && id != "kidnapped"
    }

    private static let prepared = PreparedGuides<GuideSearch>()

    /// The index for the shared library. All screens use the same one.
    static func shared(_ app: AppLocale, library: GuideLibrary = .bundled) -> GuideSearch {
        prepared.value(app, library.revision) { GuideSearch(app, library: library) }
    }

    /// The index for the shared library, or nothing while it is not ready.
    static func ready(_ app: AppLocale) -> GuideSearch? {
        GuideLibrary.loaded?.revision.flatMap { prepared.ready(app, $0) }
    }

    /// Makes the guides and the index before a screen needs them.
    @concurrent static func prepare(_ app: AppLocale) async { _ = shared(app) }

    init(_ app: AppLocale, library: GuideLibrary = .bundled, meaning: QuestionMeaning? = nil) {
        self.meaning = meaning
        let guides = Guide.catalog(app, library: library)
        hasMedical = guides.contains(where: \.medical)
        let languages = [app.language, app.guides.language, .english].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        var candidates: [String: Set<String>] = [:]
        for (id, entries) in SearchTerms.bundled {
            let food = FoodGuideSection.allIDs.contains(id)
            for language in languages {
                let words = entries[language.rawValue]
                var queries = words?.exact ?? []
                if food, let name = words?.names { queries.append(name) }
                if food {
                    let phrases = GuidePhrases.bundled[language.rawValue]?[id] ?? []
                    queries.append(contentsOf: phrases.map(\.text))
                }
                for query in queries { candidates[Self.key(query), default: []].insert(id) }
            }
        }
        let safety = SafetySection.allCases.flatMap(\.ids).filter { !CoercionTopics.ids.contains($0) }
        for id in Self.phraseSubjects.union(safety).union(Guide.heatingGuides).union(DigitalSection.sections.keys).sorted() {
            for language in languages {
                for phrase in GuidePhrases.bundled[language.rawValue]?[id] ?? [] {
                    let target = phrase.danger && !GuideLibrary.urgentOrder.contains(id) ? SearchTerms.call : id
                    candidates[Self.key(phrase.text), default: []].insert(target)
                }
            }
        }
        for guide in guides where guide.digitalSection != nil || FoodGuideSection.allIDs.contains(guide.id)
            || SearchTerms.fireSubjects.contains(guide.id) || CoercionTopics.ids.contains(guide.id) || Self.phraseSubjects.contains(guide.id) {
            candidates[Self.key(guide.title), default: []].insert(guide.id)
        }
        let aliases = candidates.compactMapValues { $0.count == 1 ? $0.first.map { $0.hasPrefix("call.") ? SearchTerms.call : $0 } : nil }
        let injuryTerms = Self.injuryAliases(languages).filter { candidates[$0.key] == nil || aliases[$0.key] == $0.value.id }
        injuries = injuryTerms
        exact = aliases.merging(injuryTerms.mapValues { $0.id }) { original, _ in original }
            .merging(languages.reduce(into: [:]) { $0.merge(GuidePhrases.translated($1.rawValue)) { first, _ in first } }) { original, _ in original }
        var matches: [String: Set<String>] = [:]
        for id in FirstAidSection.identifiers {
            for language in languages {
                if let name = SearchTerms.bundled[id]?[language.rawValue]?.names {
                    matches[Self.normalize(name), default: []].insert(id)
                }
            }
        }
        direct = matches.compactMapValues { $0.count == 1 ? $0.first : nil }
        var texts: [String: [String]] = [:]
        for guide in guides where guide.id != SearchTerms.call {
            for text in Set([guide.title, guide.keywords] + guide.steps.map(\.text)) where !text.isEmpty {
                texts[text, default: []].append(guide.id)
            }
        }
        let documents = Dictionary(uniqueKeysWithValues: library.guides.map { ($0.id, $0) })
        if app.guides.language != .english {
            for guide in guides where guide.language != .english {
                guard let document = documents[guide.id] else { continue }
                let source = [document.title, document.terms] + document.steps.map { $0.regional?[app.region]?.text ?? $0.text }
                for field in source {
                    let text = document.render(field, .english)
                    if !text.isEmpty, !texts[text, default: []].contains(document.id) {
                        texts[text, default: []].append(document.id)
                    }
                }
            }
        }
        completeTexts = texts
        let shown = Set(guides.map(\.id))
        language = app.language.rawValue
        hasDigitalGuides = guides.contains { $0.digitalSection != nil }
        phrases = GuidePhrases.indexes[language]
        specificPhrases = Self.scenarioPhrases[language]
        hidden = Set(SearchTerms.urgent.map(\.id)).subtracting(shown)
        self.guides = Dictionary(guides.map { ($0.id, $0) }) { first, _ in first }
        func terms(_ guide: GuideDocument) -> String {
            if Self.phraseSubjects.contains(guide.id) || Self.hasRolePhrase(guide.id) { return "" }
            let extra = SearchTerms.join(guide.id, languages, \.terms)
            if SearchTerms.fireSubjects.contains(guide.id) { return extra }
            return (languages.filter(AppLanguage.sourceLanguages.contains).compactMap { guide.terms[$0.rawValue] } + [extra]).joined(separator: " ")
        }
        let translations = languages.filter { !AppLanguage.sourceLanguages.contains($0) }
        func translated(_ guide: GuideDocument, withTitle: Bool = false) -> String {
            if SearchTerms.fireSubjects.contains(guide.id) || Self.phraseSubjects.contains(guide.id) || Self.hasRolePhrase(guide.id) { return "" }
            return translations.flatMap { (withTitle ? [guide.render(guide.title, $0)] : []) + [guide.render(guide.terms, $0)] }.joined(separator: " ")
        }
        let calls = SearchTerms.urgent.filter { !SearchTerms.specific.contains($0.id) && !shown.contains($0.id) }.map { guide in
            SearchEntry(id: SearchTerms.fireSubjects.contains(guide.id) ? Self.hiddenFire : SearchTerms.call,
                        title: "", names: SearchTerms.join(guide.id, languages, \.names), terms: terms(guide),
                        translated: translated(guide), text: "", urgent: true, general: false)
        }
        let callTerms = SearchTerms.urgent.filter { !SearchTerms.fireSubjects.contains($0.id) && !SearchTerms.specific.contains($0.id) }.map {
            SearchTerms.join($0.id, languages, \.names) + " " + terms($0)
        }.joined(separator: " ")
        let subjects = SearchTerms.bundled.keys.filter { $0.hasPrefix("call.") }.sorted().map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0, languages, \.names), terms: SearchTerms.join($0, languages, \.terms), translated: "", text: "", urgent: true, general: false)
        }
        let noRegion = ""
        let callTitle = languages.map { AppLocale(language: $0, region: app.region) }
            .map { $0.text("Emergency call · \(noRegion)") + " " + $0.text("Emergency call", table: "Visualizations") }.joined(separator: " ")
        let missing = shown.contains(SearchTerms.call) ? [] : [SearchEntry(id: SearchTerms.call, title: callTitle, names: "", terms: "", translated: "", text: "", urgent: false, general: true)]
        let specialized = Set(WaterSafetySection.allCases.flatMap(\.ids)).subtracting(["person-in-water", "fell-through-ice", "rip-current", "cold-water", "river-crossing"])
        let ranked = guides.filter { !specialized.contains($0.id) } + guides.filter { specialized.contains($0.id) }
        let entries = ranked.map { guide in
            let isCall = guide.id == SearchTerms.call
            let names = SearchTerms.join(guide.id, languages, \.names)
            if Self.phraseSubjects.contains(guide.id) || Self.hasRolePhrase(guide.id) {
                return SearchEntry(id: guide.id, title: "", names: names, terms: "", translated: "", text: "",
                                   urgent: guide.urgency == .immediate, general: false)
            }
            let fire = SearchTerms.fireSubjects.contains(guide.id)
            let document = documents[guide.id]
            let source = AppLanguage.sourceLanguages.contains(guide.language) ? nil : document
            let title = source.map { $0.render($0.title, .english) } ?? guide.title
            let keywords = source.map { $0.render($0.terms, .english) } ?? guide.keywords
            return SearchEntry(id: guide.id, title: isCall ? callTitle : (fire ? "" : title),
                               names: isCall ? names + " " + keywords : names,
                               terms: isCall ? callTerms
                                   : (fire ? "" : keywords) + " " + SearchTerms.join(guide.id, languages, \.terms),
                               translated: document.map { translated($0, withTitle: true) } ?? "",
                               text: CoercionTopics.ids.contains(guide.id) || FoodGuideSection.allIDs.contains(guide.id) ? "" : ([guide.scope ?? "", fire ? guide.title : ""] + guide.steps.map(\.text)).joined(separator: " "),
                               urgent: guide.urgency == .immediate, general: isCall)
        }
        var familyNames = [String: String]()
        for id in SearchTerms.specific.sorted() {
            if let name = SearchTerms.bundled[id]?[app.language.rawValue]?.names {
                familyNames[name.foldedForSearch] = id
            }
            if let guide = guides.first(where: { $0.id == id }) { familyNames[guide.title.foldedForSearch] = id }
        }
        scenarioNames = familyNames
        specificIndex = SearchIndex(entries: entries.filter { SearchTerms.specific.contains($0.id) && !$0.id.hasPrefix("pet-") }.map {
            SearchEntry(id: $0.id, title: $0.title, names: $0.names, terms: $0.terms, translated: $0.translated, text: "", urgent: $0.urgent, general: false)
        }, language: app.language.rawValue)
        animalIndex = SearchIndex(entries: entries.filter { $0.id.hasPrefix("pet-") || $0.id == "pets" }, language: app.language.rawValue)
        let ordinary = subjects + calls + missing + entries.filter { !SearchTerms.specific.contains($0.id) }
        index = SearchIndex(entries: ordinary, language: app.language.rawValue)
        topicIndex = SearchIndex(entries: ordinary.map {
            SearchEntry(id: $0.id, title: $0.title, names: $0.names, terms: $0.terms, translated: $0.translated, text: "", urgent: $0.urgent, general: $0.general)
        }, language: app.language.rawValue)
    }

    private static let animals: Set<Substring> = Set("""
        bird birds rabbit livestock parrot hamster turtle horse horses reptile reptiles
        ветеринар питомцы птица птиц кролик хомяк скот попугай кошек собак животных животные животное
        лошадь лошадей рептилий питомцем питомцу питомцами животными
        dog dogs cat cats kitten puppy pet pets hund katze chien chat perro gato cane gatto pies kot psa kota
        собака собаку собаки собаке собакой кот кошка кошку кошки кота коту кошке кошкой котёнок щенок пёс питомец питомца
        кіт кішка цуценя пес ძაღლი კატა ცხოველი
        """.foldedForSearch.split(whereSeparator: \.isWhitespace))

    private static let bites = ["bite", "bit", "scratch", "укус", "куса", "царап", "biss", "gebissen", "mord", "mors", "gryz", "ugry", "pogry", "вкус", "უკბ"]
    static func animalQuery(_ text: String, language: String) -> Bool {
        let own = ownWords[language]
        let words = text.foldedForSearch.split { !$0.isLetter }
        guard !(own?.animals ?? animals).isDisjoint(with: words), GuidePhrases.fireGuide(for: text) == nil else { return false }
        let people = ["child", "baby", "man", "woman", "person", "ребен", "младен", "человек", "женщин", "мужчин"]
        return !words.contains { word in
            bites.contains { word.hasPrefix($0) } || people.contains { word.hasPrefix($0) } || own?.notAnimals.contains { word.hasPrefix($0) } == true
        }
    }

    private func animalResults(_ text: String) -> [Guide] {
        let matches = animalIndex.search(query: text)
        let ranked = specificPhrases?.find(text: text, ordinary: matches) ?? []
        if let best = ranked.first, best.id.hasPrefix("pet-"), best.score >= 0.55 {
            return guides[best.id].map { [$0] } ?? []
        }
        return matches.compactMap { guides[$0] }
    }

    private func scenario(_ text: String) -> PhraseMatch? {
        let ordinary = specificIndex.search(query: text)
        guard let match = specificPhrases?.find(text: text, ordinary: ordinary).first,
              !match.id.hasPrefix("pet-"), match.score >= 0.74 else { return nil }
        if match.id == "febrile-seizure" {
            let fever = ["fever", "febril", "hot", "температур", "жар", "фебрил", "лихорад"]
            guard text.foldedForSearch.split(whereSeparator: { !$0.isLetter }).contains(where: { word in
                fever.contains { word.hasPrefix($0) }
            }) else { return nil }
        }
        if let nearest = phrases?.find(text: text, ordinary: index.search(query: text)).first,
           nearest.id != match.id, !nearest.id.hasPrefix("pet-"), nearest.score > match.score { return nil }
        return match
    }

    private func mentionsOfflineLibrary(_ text: String) -> Bool {
        let words = Self.key(text).split(separator: " ")
        if words.count == 1, let word = words.first,
           let terms = SearchTerms.bundled["offline-library"]?[language]?.terms,
           Self.key(terms).split(separator: " ").contains(word) { return false }
        guard words.contains(where: { $0.hasPrefix("librar") || $0.hasPrefix("библиотек") }) else { return true }
        let hints = ["offline", "kiwix", "zim", "download", "digital", "internet", "wikipedia",
                     "офлайн", "кивикс", "скача", "цифров", "интернет", "википед", "архив"]
        return words.contains { word in hints.contains { word.hasPrefix($0) } }
    }

    func matches(_ text: String) -> [String] {
        if let ids = completeTexts[text] { return ids }
        if let id = GuidePhrases.fireGuide(for: text) {
            if guides[id] != nil { return [id] }
            return hidden.contains(id) ? [SearchTerms.call] : []
        }
        let ids = index.search(query: text).filter { $0 != "offline-library" || mentionsOfflineLibrary(text) }
        if ids.first == Self.hiddenFire { return [SearchTerms.call] }
        return ids.map { $0 == Self.hiddenFire ? SearchTerms.call : $0 }
    }

    private func rolePhrase(_ text: String) -> String? {
        GuidePhrases.exact[language]?[GuidePhrases.key(text)]
    }

    private func danger(_ text: String) -> Bool {
        GuidePhrases.danger[language]?.contains(GuidePhrases.key(text)) == true
    }

    func subjects(_ text: String) -> [(guide: Guide, subject: TextSubject)] {
        if let id = priority(text) ?? rolePhrase(text) {
            guard id != SearchTerms.call, let guide = guides[id] else { return [] }
            return [(guide, TextSubject(id: id, isCertain: true))]
        }
        return (Self.animalQuery(text, language: language) ? animalIndex : index).subjects(text: text, language: language).compactMap { subject in guides[subject.id].map { ($0, subject) } }
    }

    struct Near {
        let guide: Guide
        let isDanger: Bool
        let score: Float
        var isExact = false
        var isAnswer = false
    }

    func near(_ text: String) -> [Near] {
        if let id = priority(text) {
            guard let guide = exactGuide(id, text: text) else { return [] }
            return [Near(guide: guide, isDanger: guide.urgency == .immediate || injuries[Self.key(text)]?.danger == true, score: 1, isExact: true)]
        }
        if let match = rolePhrase(text) {
            if let guide = guides[match] {
                return [Near(guide: guide, isDanger: guide.urgency == .immediate || danger(text), score: 1)]
            }
            guard hidden.contains(match) || danger(text) else { return [] }
            guard let call = guides[SearchTerms.call] else { return [] }
            return [Near(guide: call, isDanger: true, score: 1)]
        }
        if let id = WaterSearch.match(text) {
            guard let guide = exactGuide(id, text: text) else { return [] }
            return [Near(guide: guide, isDanger: guide.urgency == .immediate, score: 1)]
        }
        if Self.animalQuery(text, language: language) {
            return animalResults(text).map { Near(guide: $0, isDanger: $0.urgency == .immediate, score: 0) }
        }
        if let match = scenario(text) {
            let id = hidden.contains(match.id) ? SearchTerms.call : match.id
            return guides[id].map { [Near(guide: $0, isDanger: match.danger, score: match.score)] } ?? []
        }
        let ordinary = matches(text)
        let found = phrases?.find(text: text, ordinary: ordinary) ?? ordinary.enumerated().map { PhraseMatch(id: $1, score: 0.1 / Float($0 + 1), danger: false) }
        func id(_ match: PhraseMatch) -> String { hidden.contains(match.id) ? SearchTerms.call : match.id }
        if let first = found.first, id(first) == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var known = Set<String>()
        return found.compactMap { match in
            guard !match.id.hasPrefix("pet-"), known.insert(id(match)).inserted, let guide = guides[id(match)] else { return nil }
            return Near(guide: guide, isDanger: guide.urgency == .immediate || match.danger, score: match.score)
        }
    }

    private func hasRule(_ text: String) -> Bool { priority(text) != nil || rolePhrase(text) != nil || WaterSearch.match(text) != nil }

    private func index(for text: String) -> GuideIndex? {
        guard GuidePhrases.bundled[language] != nil, let own = guideIndexes[language] else { return nil }
        guard language == AppLanguage.russian.rawValue, text.contains(where: { $0.isASCII && $0.isLetter }), let english = guideIndexes[AppLanguage.english.rawValue] else { return own }
        return (english.find(text: text, meaning: nil).first?.score ?? 0) > (own.find(text: text, meaning: nil).first?.score ?? 0) ? english : own
    }

    private func isUrgentID(_ id: String) -> Bool { id == SearchTerms.call || hidden.contains(id) || guides[id]?.urgency == .immediate }

    func best(_ text: String) -> [Near]? {
        if !hasRule(text), Self.animalQuery(text, language: language) { return nil }
        guard let index = index(for: text) else { return nil }
        guard !hasRule(text) else { return near(text).map { Near(guide: $0.guide, isDanger: $0.isDanger, score: $0.score, isAnswer: true) } }
        func guide(_ id: String) -> Guide? { guides[hidden.contains(id) ? SearchTerms.call : id] }
        let found = index.find(text: text, meaning: meaning)
        if found.first?.id == "offline-library", !mentionsOfflineLibrary(text) { return [] }
        guard let first = found.first, guide(first.id) != nil else { return [] }
        return found.compactMap { match in guide(match.id).map { Near(guide: $0, isDanger: match.danger, score: match.score, isAnswer: match.isAnswer) } }
    }

    func isDanger(_ text: String, isNamed: Bool) -> Bool {
        let hasSign = isNamed || isNearDanger(text)
        guard !hasRule(text), !Self.animalQuery(text, language: language), let index = index(for: text) else { return hasSign }
        func marks(_ meaning: QuestionMeaning?) -> Bool {
            index.isDanger(text: text, hasSign: hasSign, meaning: meaning)
                && (hasSign || index.find(text: text, meaning: meaning).first.map { !CoercionTopics.ids.contains($0.id) } == true)
        }
        return marks(nil) || meaning.map(marks) == true
    }

    func isNearDanger(_ text: String) -> Bool {
        if let id = priority(text) { return id == SearchTerms.call || hidden.contains(id) || guides[id]?.urgency == .immediate || injuries[Self.key(text)]?.danger == true }
        if let match = rolePhrase(text) { return hidden.contains(match) || guides[match]?.urgency == .immediate || danger(text) }
        if let id = WaterSearch.match(text), hidden.contains(id) || guides[id]?.urgency == .immediate { return true }
        if Self.animalQuery(text, language: language) { return specificPhrases?.isDanger(text: text, ordinary: animalIndex.search(query: text), language: language) ?? false }
        return scenario(text)?.danger == true || (phrases?.isDanger(text: text, ordinary: matches(text), language: language) ?? false)
    }

    func urgent(_ text: String, certain: Set<String>) -> Guide? {
        if let id = priority(text) {
            return guides[id]?.urgency == .immediate ? guides[id] : guides[SearchTerms.call]
        }
        if let id = rolePhrase(text) {
            if hidden.contains(id) || (danger(text) && guides[id]?.urgency != .immediate) {
                return guides[SearchTerms.call]
            }
            if let match = guides[id], match.urgency == .immediate { return match }
        }
        if let id = WaterSearch.match(text), hidden.contains(id) || guides[id]?.urgency == .immediate { return exactGuide(id, text: text) }
        // A description such as "she drank drain cleaner" tells the subject better than near letters do.
        if let id = describedDangers(text: text, language: language).first { return guides[id] ?? guides[SearchTerms.call] }
        if Self.animalQuery(text, language: language) { return animalResults(text).first { $0.urgency == .immediate } }
        if let match = scenario(text), match.danger { return guides[match.id] ?? guides[SearchTerms.call] }
        let found = index(for: text)?.find(text: text, meaning: meaning) ?? []
        let nearest = found.filter { isUrgentID($0.id) && $0.score >= Self.nearUrgent }
        if let first = nearest.first {
            let named = nearest.first { certain.contains($0.id) && $0.score >= Self.nearPart * first.score }
            if let id = named?.id ?? (first.score >= Self.nearPart * found[0].score ? first.id : nil) { return guides[id] ?? guides[SearchTerms.call] }
        }
        let ordinary = matches(text)
        let similar = phrases?.find(text: text, ordinary: ordinary).map { ($0.id, $0.score) } ?? ordinary.map { ($0, 0) }
        func guide(_ id: String) -> Guide? { guides[id].flatMap { $0.urgency == .immediate && !$0.isAnimal ? $0 : nil } }
        if let id = similar.first(where: { certain.contains($0.0) && (hidden.contains($0.0) || guide($0.0) != nil) })?.0 { return guide(id) ?? guides[SearchTerms.call] }
        if let (id, score) = similar.first, isNearDanger(text), score >= (tellsDanger(text: text, language: language) ? 0.55 : 0) { return guide(id) ?? guides[SearchTerms.call] }
        return guides[SearchTerms.call]
    }

    func find(_ text: String) -> [Guide] {
        if let matches = completeTexts[text] { return matches.compactMap { guides[$0] } }
        if Self.violenceGuide(text) == nil, let id = priority(text) {
            if let injury = injuries[Self.key(text)], injury.id == id, injury.danger,
               let guide = guides[id], guide.urgency != .immediate {
                return [guide, guides[SearchTerms.call]].compactMap(\.self)
            }
            let fall = id == SearchTerms.call && Self.falls.contains(Self.key(text)) ? guides["older-fall"] : nil
            return [fall, exactGuide(id, text: text)].compactMap(\.self)
        }
        if let id = rolePhrase(text) {
            if let guide = guides[id] { return [guide] }
            if hidden.contains(id) || danger(text) { return [guides[SearchTerms.call]].compactMap { $0 } }
            return []
        }
        if let id = WaterSearch.match(text) { return [exactGuide(id, text: text)].compactMap(\.self) }
        if let id = scenarioNames[text.foldedForSearch] {
            if let guide = guides[id] { return [guide] }
            return hidden.contains(id) && !id.hasPrefix("pet-") ? [guides[SearchTerms.call]].compactMap { $0 } : []
        }
        if Self.animalQuery(text, language: language) { return animalResults(text) }
        if Self.venues.contains(Self.normalize(text)) { return [] }
        var found = matches(text)
        let words = text.foldedForSearch.split { !$0.isLetter }
        let prefixes = { (stems: [String]) in words.contains { word in stems.contains { word.hasPrefix($0) } } }
        let first: String?
        if found.first == SearchTerms.call, Self.falls.contains(Self.key(text)) {
            first = "older-fall"
        } else if prefixes(["упал", "fell"]) && prefixes(["бабуш", "дедуш", "grandma", "grandpa"]) && !prefixes(["кров", "bleed", "лед", "ice"]) {
            first = "older-fall"
        } else if prefixes(["магнит", "magnet", "батарейк"]) && prefixes(["проглот", "съел", "swallow", "ate"]) {
            first = "swallowed-battery-magnet"
        } else if prefixes(["младен", "новорожден", "новорождён", "newborn"]) && prefixes(["вял", "floppy", "listless"]) {
            first = "newborn-ill"
        } else if (words.contains("смесь") || words.contains("смеси") || words.contains("formula"))
                    && prefixes(["развест", "приготов", "детск", "младен", "корм", "prepare", "mix", "baby", "infant"]) {
            first = "infant-feeding"
        } else if prefixes(["ребен", "ребён", "малыш", "младен", "baby", "toddler", "child"]) && prefixes(["рв", "вырв", "тошн", "vomit"]) {
            first = "child-dehydration"
        } else {
            let hasSubject = words.contains("i") || words.contains("я") || prefixes(["myself", "мне", "один", "одна", "alone"])
            let candidate = scenario(text)?.id
            first = candidate == "fall-alone" && !hasSubject ? nil : candidate
        }
        if let first, hidden.contains(first) || guides[first]?.urgency == .immediate || !prefixes(["яд", "отрав", "poison", "кров", "blood", "удар", "травм", "head", "injur", "дыш", "дых", "задых", "подав", "судорог", "сознани", "breat", "chok", "seiz", "unconscious", "взрыв", "горюч"]) {
            guard guides[first] != nil else { return [guides[SearchTerms.call]].compactMap { $0 } }
            found.insert(first, at: 0)
        }
        if words.count >= 2 && !found.isEmpty { found += specificIndex.search(query: text) }
        if words.count == 1, !found.isEmpty, !found.contains(SearchTerms.call),
           topicIndex.search(query: text).isEmpty { return [] }
        if let id = Self.violenceGuide(text) {
            guard guides[id] != nil else { return [guides[SearchTerms.call]].compactMap { $0 } }
            found.insert(id, at: 0)
        }
        if found.first == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var shown = Set<String>()
        var results = found.filter { shown.insert($0).inserted }.compactMap { guides[$0] }
        if results.first?.id == SearchTerms.call, results.count > 1,
           results[1].urgency != .immediate, SearchTerms.fireSubjects.contains(results[1].id),
           let names = SearchTerms.bundled[results[1].id] {
            let query = Set(text.lowercased().split { !$0.isLetter && !$0.isNumber })
            let codes = [language, results[1].language.rawValue, AppLanguage.english.rawValue]
            let matchesTopic = codes.contains { code in
                guard let name = names[code]?.names else { return false }
                let topic = Set(name.lowercased().split { !$0.isLetter && !$0.isNumber })
                return query.intersection(topic).count >= 2
            }
            if matchesTopic { results.swapAt(0, 1) }
        }
        if let first = results.first, first.urgency == .immediate, SearchTerms.fireSubjects.contains(first.id),
           text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).count > 1 {
            return results.filter { $0.id == first.id || $0.id == SearchTerms.call }
        }
        let key = Self.key(text)
        guard hasDigitalGuides, key.contains(" "), results.first?.urgency != .immediate,
              !tellsDanger(text: text, language: language),
              let best = phrases?.find(text: text, ordinary: []).first, best.score >= Self.digitalSimilarity,
              !best.danger, let guide = guides[best.id], guide.digitalSection != nil,
              results.first.map({ Self.key($0.title) }) != key else { return results }
        return [guide] + results.filter { $0.id != best.id }
    }
}

struct SubjectCheck: Sendable {
    private static let guides = GuideLibrary(documents: GuideLibrary.bundledDocuments, withdrawals: Data(#"{"format":1,"withdrawn":[]}"#.utf8))
    private let search: GuideSearch
    private let language: String

    init(_ app: AppLocale, meaning: QuestionMeaning? = nil) {
        search = GuideSearch(app, library: Self.guides, meaning: meaning)
        language = app.language.rawValue
    }

    private func parts(_ text: String) -> [String] {
        text.split(whereSeparator: { ".!?;։\n".contains($0) }).flatMap { sentence in
            stride(from: 0, to: sentence.count, by: 150).map { String(sentence.dropFirst($0).prefix(200)) }
        }
    }

    func isUrgent(_ text: String) -> Bool {
        // A description can go through several sentences, so this check reads the complete text. It knows the ordinary uses of its words, so a calm question does not remove its result.
        !describedDangers(text: text, language: language).isEmpty
            || !isCalm(text: text) && parts(text).contains { tellsDanger(text: $0, language: language) || search.isDanger($0, isNamed: names($0)) }
    }

    func namesDanger(_ text: String) -> Bool {
        parts(text).contains { part in
            tellsDanger(text: part, language: language) || names(part)
        }
    }

    private func names(_ part: String) -> Bool { search.subjects(part).contains { $0.guide.urgency == .immediate && $0.subject.isCertain } }

    func certain(_ text: String) -> Set<String> { Set(parts(text).flatMap { search.subjects($0) }.filter { $0.subject.isCertain }.map { $0.guide.id }) }

    func needsReview(_ text: String) -> Bool { isAboutHealth(text: text, language: language) || namesDanger(text) || parts(text).contains(where: search.isNearDanger) || isUrgent(text) || parts(text).contains { search.subjects($0).contains { $0.guide.medical && $0.subject.isCertain } } }
}

struct PlaceKindSearch: Sendable {
    private let index: SearchIndex

    init(_ app: AppLocale) {
        index = SearchIndex(entries: PlaceKind.allCases.map { kind in
            SearchEntry(id: kind.rawValue, title: kind.title(app), names: kind.single(app), terms: SearchTerms.join("place." + kind.rawValue, [app.language, .english], \.terms),
                        translated: "", text: "", urgent: false, general: false)
        }, language: app.language.rawValue)
    }

    func find(_ text: String) -> [PlaceKind] { index.search(query: text).compactMap(PlaceKind.init) }
}

/// Keeps what the app made from the shared library, for one selection of language and region and one revision of the library.
/// A screen waits at the lock for work that already runs, so the app does not do the same work two times.
final class PreparedGuides<Value: Sendable>: Sendable {
    /// The system can ask for the guides of the saved selection while a screen still has the earlier one.
    private static var limit: Int { 2 }
    private let saved = Mutex<[(app: AppLocale, revision: Int, value: Value)]>([])

    /// Without a revision, the library is not the shared one and the result is not kept.
    func value(_ app: AppLocale, _ revision: Int?, make: () -> Value) -> Value {
        guard let revision else { return make() }
        return saved.withLock { saved in
            if let found = saved.first(where: { $0.app == app && $0.revision == revision }) { return found.value }
            let value = make()
            // A late request for an earlier library must not remove the current guides.
            guard saved.allSatisfy({ $0.revision <= revision }) else { return value }
            saved = Array(([(app, revision, value)] + saved.filter { $0.revision == revision }).prefix(Self.limit))
            return value
        }
    }

    /// Nothing while the value is not ready. It does not wait.
    func ready(_ app: AppLocale, _ revision: Int) -> Value? {
        saved.withLockIfAvailable { $0.first { $0.app == app && $0.revision == revision }?.value } ?? nil
    }
}
