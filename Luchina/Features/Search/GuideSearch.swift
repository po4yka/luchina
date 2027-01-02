import Foundation
import Synchronization

/// The search words for the guides and the kinds of places in all interface languages. The guide files have them only in English and Russian.
/// `docs/SEARCH.md` describes the file.
struct SearchTerms {
    struct Words: Decodable {
        let names: String?
        let phrase: String?
        let terms: String?
        /// Complete queries only. A word such as "ice" must not select "ice storm".
        let exact: [String]?
    }

    static let call = "emergency-call"

    // Trail and home storage fires belong to other collections but compete with the home and car guides.
    static let fireSubjects = GuideTopics.fireIDs.union(["wildfire-outdoors", "storage-fire"])

    static let bundled: [String: [String: Words]] = Bundle.main.url(forResource: "SearchTerms", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: Words]].self, from: Data(contentsOf: $0)) } ?? [:]

    // A short word such as "fell" is not enough to decide who fell. Match specific family
    // scenarios separately so that their vocabulary cannot displace established emergency matches.
    static let specific = Set(GuideTopics.membership.compactMap { id, groups in
        groups.contains(.family) ? id : nil
    }).subtracting(["child-fever", "child-dehydration", "older-fall", "infant-feeding", "pets",
                    "sudden-confusion", "missing-child", "missing-relative", "family-drill", "family-separated",
                    "family-tracing", "lost-child", "missed-check-in", "missing-vulnerable-adult", "school-reunification", "hot-car"])

    /// Include urgent subjects even if a version is withdrawn.
    static let urgent = GuideLibrary.bundledDocuments.values.filter { $0.urgency == .immediate }

    static func join(_ id: String, _ languages: [AppLanguage], _ words: KeyPath<Words, String?>) -> String {
        languages.compactMap { bundled[id]?[$0.rawValue]?[keyPath: words] }.joined(separator: " ")
    }
}

extension String {
    /// Armenian has the signs of a question, a stress and an exclamation inside a word.
    fileprivate var withoutArmenianSigns: String { filter { !"\u{55B}\u{55C}\u{55E}".contains($0) } }

    /// Capital letters lose a part of a word: "ı" becomes "I", "ß" becomes "SS", "և" becomes "ԵՒ", and a reader types Greek capitals without accents.
    /// So both the query and the phrase lose this part.
    fileprivate var withoutLettersOfOneCase: String {
        var result = String.UnicodeScalarView()
        for letter in precomposedStringWithCanonicalMapping.unicodeScalars {
            switch letter {
            case "ё": result.append("е")
            case "ß": result.append(contentsOf: "ss".unicodeScalars)
            case "ı": result.append("i")
            // The lowercase form of "İ" has this dot as a separate character.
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

/// Example phrases for each guide, as people type them, in English and Russian. They are not a part of the content of a guide. `docs/ANSWERS.md` describes the file.
struct GuidePhrases: Decodable {
    let text: String
    /// The phrase describes danger to life now, but its guide is not urgent.
    let danger: Bool

    static let bundled: [String: [String: [GuidePhrases]]] = Bundle.main.url(forResource: "GuidePhrases", withExtension: "json")
        .flatMap { try? JSONDecoder().decode([String: [String: [GuidePhrases]]].self, from: Data(contentsOf: $0)) } ?? [:]

    /// The phrases of the other languages. They have no index with tested limits, so only a complete phrase selects a guide.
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

    // Match whole phrases before the word index drops details such as who was taken.
    // Do not match a fragment of a longer sentence. It can change the meaning.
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

    // A complete phrase can distinguish opposite actions even when most words match both guides.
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

    /// Also has withdrawn guides, so that a similar guide does not take their place.
    fileprivate static let indexes: [String: PhraseIndex] = bundled.mapValues { guides in
        let urgent = Set(SearchTerms.urgent.map(\.id))
        // As in the index of `GuideSearch`, a key with "call." is a subject without a guide.
        return PhraseIndex(phrases: guides.filter { !SearchTerms.specific.contains($0.key) }.sorted { $0.key < $1.key }.flatMap { id, phrases in phrases.map { ExamplePhrase(id: id.hasPrefix("call.") ? SearchTerms.call : id, text: $0.text, danger: $0.danger || urgent.contains(id)) } })
    }
}

/// Examples of questions that no guide answers, by language. Without them, each question is near some guide. `docs/ANSWERS.md` describes them.
enum OrdinaryQuestions {
    static let bundled: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "OrdinaryQuestions", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: [String]].self, from: data)) ?? [:]
    }()
}

/// The guides for people that the answers compare with a question, also the withdrawn ones.
/// The tested limits and the vectors of the model do not include `safe-location-sharing`. Test the answers again before you add it.
private let answerDocuments = GuideLibrary.bundledDocuments.values.filter { !$0.id.hasPrefix("pet-") && $0.id != "safe-location-sharing" }.sorted { $0.id < $1.id }

/// The texts that a model of meaning compares with a question: the title with the scope and each phrase of the guides for people, and the ordinary questions.
struct GuideMeaningText: Sendable {
    /// Nothing for an ordinary question.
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

/// All guides for people in one index, for the answers. `docs/ANSWERS.md` describes it. It also has withdrawn guides, so that a similar guide does not take their place.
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

/// Searches the guides that the user can open. The title and the text of a hidden or withdrawn guide are not in the index.
struct GuideSearch: Sendable {
    /// The guides of the app.
    static let bundled = GuideLibrary.names("Guides")
    private static let hiddenFire = "call.fire"
    /// A lower value of `best` does not select the first guide for an urgent text.
    private static let nearUrgent: Float = 0.3
    /// The first urgent guide needs this part of the value of the nearest guide.
    private static let nearPart: Float = 0.7
    private static let scenarioPhrases = GuidePhrases.bundled.mapValues { guides in
        let urgent = Set(SearchTerms.urgent.map(\.id))
        return PhraseIndex(phrases: guides.keys.sorted().filter { SearchTerms.specific.contains($0) }.flatMap { id in
            (guides[id] ?? []).map { ExamplePhrase(id: id, text: $0.text, danger: $0.danger || urgent.contains(id)) }
        })
    }

    /// The screen asks for it on each letter without a result, so do not build the catalog again.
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
    // Verbs such as "hit" and common nouns such as "current" also describe assault or electrical injury.
    // Index the hazard names and complete phrases for these guides, without isolated words from the steps.
    private static let phraseSubjects: Set<String> = ["lightning-strike", "swept-away", "botulism", "wild-food", "food-plan"]

    private static func key(_ text: String) -> String {
        GuidePhrases.key(text)
    }

    /// A complete phrase can describe an assault without any of the words in the title.
    /// Do not use partial matches here. Additional words can describe a different emergency.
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

    /// Only exact, public search aliases. Do not index instructions from a hidden guide.
    private static func injuryAliases(_ languages: [AppLanguage]) -> [String: (id: String, danger: Bool)] {
        var result: [String: (String, Bool)] = [:]
        let urgent = Set(SearchTerms.urgent.map(\.id))
        var ambiguous: Set<String> = []
        func add(_ text: String, _ id: String, danger: Bool) {
            let key = Self.key(text)
            guard !key.isEmpty, !ambiguous.contains(key) else { return }
            if let previous = result[key], previous.0 != id {
                // Keep the ordinary ranking for a phrase shared by two subjects.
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
                // Keep the injury and its danger flag together, as for the source phrase.
                // Ordinary search can show the guide. Urgent search still selects the call.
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
        // A fall can be an emergency, although its guide is not for immediate use.
        if guides[id] == nil, id == "older-fall" { return guides[SearchTerms.call] }
        return guides[hidden.contains(id) ? SearchTerms.call : id]
    }
    private let phrases: PhraseIndex?
    static let digitalSimilarity: Float = 0.75
    private let hasDigitalGuides: Bool
    /// The urgent guides that the user cannot open.
    private let hidden: Set<String>
    private let language: String
    /// The values of a model of meaning for one question. Nothing without the package.
    private let meaning: QuestionMeaning?
    private let direct: [String: String]

    private static func normalize(_ text: String, language: String) -> String {
        switch language {
        // These signs are a part of the letters "oʻ" and "gʻ" and of a word.
        case "uz": normalize(text.filter { !"'’‘ʻʼ`".contains($0) })
        // Without its accent, "fața" (the face) is "fata" (the girl).
        case "ro": normalize(text.lowercased().replacing(/[țţ]/, with: "tz"))
        default: normalize(text)
        }
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .withoutLettersOfOneCase.withoutArmenianSigns.split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    // A hidden choking guide can otherwise displace the available child CPR guide.
    // Require an explicit age AND absence of breathing. Breathlessness alone is different.
    private static let children = Set(normalize("""
        child kid baby infant newborn toddler daughter son ребёнок младенец малыш грудничок новорождённый дочка дочь
        malysh rebenok kind säugling baby neugeborenes enfant bébé nourrisson niño niña bebé hijo hija
        bambino bambina neonato dziecko niemowlę noworodek дитина дитинка немовля малюк ბავშვი ბავშვმა ჩვილი bavshvi
        """).split(separator: " ").map(String.init))
    // The name of a building alone does not describe a fire or a collection of files.
    private static let venues = Set([
        "hotel", "hotels", "гостиница", "отель", "hôtel", "albergo", "готель", "სასტუმრო",
        "library", "библиотека", "Bibliothek", "bibliothèque", "biblioteca", "biblioteka", "бібліотека", "ბიბლიოთეკა",
    ].map(normalize))

    // A report of a fall without a cause does not imply ice or a power line.
    // Keep the call when the guide is unavailable.
    private static let falls: Set = ["fell", "упал", "упала", "gestürzt", "tombé", "tombée", "cayó", "caduto", "caduta", "upadek", "впав", "впала", "падіння", "დაეცა"]

    private static let absentBreathing = ["not breathing", "stopped breathing", "no breathing", "не дышит", "нет дыхания",
        "перестал дышать", "перестала дышать", "ne dyshit", "atmet nicht", "ne respire plus", "ne respire pas",
        "no respira", "non respira", "nie oddycha", "не дихає", "არ სუნთქავს", "ar suntqavs"]

    // When electricity may still be live, the rescuer needs the isolation steps before CPR.
    private static let electricShock = [
        "electric shock", "electrocuted", "electrocution", "удар током", "ударило током", "током ударило", "бьёт током",
        "Stromschlag", "Stromunfall", "choc électrique", "électrisé", "descarga eléctrica", "electrocutado",
        "folgorazione", "scossa elettrica", "porażenie prądem", "poraził prąd", "удар струмом", "вдарило струмом",
        "დენის დარტყმა", "დენმა დაარტყა",
    ].map(normalize)

    // An explicit rescue or a recent drowning changes the first steps for every age.
    private static let afterDrowning = [
        "after drowning", "after a drowning", "после утопления", "извлекли из воды",
        "nach dem Ertrinken", "nach Ertrinken", "aus dem Wasser gezogen",
        "après une noyade", "après noyade", "sorti de l’eau", "sortie de l’eau",
        "tras un ahogamiento", "tras ahogamiento", "sacaron del agua",
        "dopo un annegamento", "dopo annegamento", "tirato fuori dall’acqua", "tirata fuori dall’acqua",
        "po podtopieniu", "po utonięciu", "wyciągnięte z wody",
        "після утоплення", "витягли з води", "წყლიდან ამოიყვანეს", "დახრჩობის შემდეგ",
    ].map(normalize)

    /// The prepared `LanguageWords`. "Kan" is blood in Uzbek and "can" in Swedish, so only the language of the interface counts.
    private struct OwnWords {
        let children: Set<String>
        let absentBreathing, electricShock, afterDrowning: [String]
        let animals: Set<Substring>
        /// The first letters of words for a bite and for a person. With them, the question is about a person.
        let notAnimals: [Substring]
    }

    /// A Latin word of another language can be an ordinary word: "cat" is "how much" in Romanian and "son" is "last" in Azerbaijani.
    /// So only the common words in other scripts stay.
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

    // Role phrases can contain common words such as "husband" or "cannot speak".
    // Only their specific names can compete with a medical or violence query.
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
        // The words of the user can be in the language of the interface, in the language of the guides or in English.
        let languages = [app.language, app.guides.language, .english].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        // One word of a complete phrase can refer to a different emergency.
        // A drooping face can indicate a stroke. The Russian word for menu resembles a pronoun.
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
        // A complete safety question can lack a distinctive keyword. Keep ordinary word search for these guides.
        let safety = SafetySection.allCases.flatMap(\.ids).filter { !CoercionTopics.ids.contains($0) }
        for id in Self.phraseSubjects.union(safety).union(Guide.heatingGuides).union(DigitalSection.sections.keys).sorted() {
            for language in languages {
                for phrase in GuidePhrases.bundled[language.rawValue]?[id] ?? [] {
                    let target = phrase.danger && !GuideLibrary.urgentOrder.contains(id) ? SearchTerms.call : id
                    candidates[Self.key(phrase.text), default: []].insert(target)
                }
            }
        }
        // A complete title must find its guide even when the word index uses only subject names.
        for guide in guides where guide.digitalSection != nil || FoodGuideSection.allIDs.contains(guide.id)
            || SearchTerms.fireSubjects.contains(guide.id) || CoercionTopics.ids.contains(guide.id) || Self.phraseSubjects.contains(guide.id) {
            candidates[Self.key(guide.title), default: []].insert(guide.id)
        }
        // Some calls have their own words, such as "call.birth", but no guide.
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
        // Keep a complete visible instruction searchable even when its individual words are too broad
        // for the emergency index. The same instruction can occur in several guides.
        var texts: [String: [String]] = [:]
        for guide in guides where guide.id != SearchTerms.call {
            for text in Set([guide.title, guide.keywords] + guide.steps.map(\.text)) where !text.isEmpty {
                texts[text, default: []].append(guide.id)
            }
        }
        // A reader can paste an English instruction into a translated catalog.
        // Use only the current library and the same regional variant as the visible guide.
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
        // The words of the translations were not compared with the words of the other guides.
        // They must find a guide, but the words of `SearchTerms` decide between two guides.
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
        // Fire entries already have their own fallback. Combining words from all of them can
        // give the emergency call a higher score than a preparation or recovery guide.
        let callTerms = SearchTerms.urgent.filter { !SearchTerms.fireSubjects.contains($0.id) && !SearchTerms.specific.contains($0.id) }.map {
            SearchTerms.join($0.id, languages, \.names) + " " + terms($0)
        }.joined(separator: " ")
        // Childbirth has no guide. Without an entry of its own, a guide with a similar word would be first.
        let subjects = SearchTerms.bundled.keys.filter { $0.hasPrefix("call.") }.sorted().map {
            SearchEntry(id: SearchTerms.call, title: "", names: SearchTerms.join($0, languages, \.names), terms: SearchTerms.join($0, languages, \.terms), translated: "", text: "", urgent: true, general: false)
        }
        // The name of the call, without the region: "fi" is the start of "fire" and of "Finland".
        let noRegion = ""
        let callTitle = languages.map { AppLocale(language: $0, region: app.region) }
            .map { $0.text("Emergency call · \(noRegion)") + " " + $0.text("Emergency call", table: "Visualizations") }.joined(separator: " ")
        // Without a number to call, only the name of the call finds this entry, and `find` then shows no similar guide.
        let missing = shown.contains(SearchTerms.call) ? [] : [SearchEntry(id: SearchTerms.call, title: callTitle, names: "", terms: "", translated: "", text: "", urgent: false, general: true)]
        // The first of two equal results wins.
        // A general seizure must precede the more specific seizure in water on a tie.
        let specialized = Set(WaterSafetySection.allCases.flatMap(\.ids)).subtracting(["person-in-water", "fell-through-ice", "rip-current", "cold-water", "river-crossing"])
        let ranked = guides.filter { !specialized.contains($0.id) } + guides.filter { specialized.contains($0.id) }
        let entries = ranked.map { guide in
            let isCall = guide.id == SearchTerms.call
            let names = SearchTerms.join(guide.id, languages, \.names)
            if Self.phraseSubjects.contains(guide.id) || Self.hasRolePhrase(guide.id) {
                return SearchEntry(id: guide.id, title: "", names: names, terms: "", translated: "", text: "",
                                   urgent: guide.urgency == .immediate, general: false)
            }
            // Names identify the fire scenario. Full instructions also mention unrelated dangers
            // (for example, abnormal breathing), so keep them in the lower-weight text.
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
        // Only editorial aliases, never hidden titles or step text, identify a hidden topic.
        var familyNames = [String: String]()
        for id in SearchTerms.specific.sorted() {
            if let name = SearchTerms.bundled[id]?[app.language.rawValue]?.names {
                familyNames[name.foldedForSearch] = id
            }
            if let guide = guides.first(where: { $0.id == id }) { familyNames[guide.title.foldedForSearch] = id }
        }
        scenarioNames = familyNames
        // A veterinary emergency must not compete with first aid for a person.
        specificIndex = SearchIndex(entries: entries.filter { SearchTerms.specific.contains($0.id) && !$0.id.hasPrefix("pet-") }.map {
            SearchEntry(id: $0.id, title: $0.title, names: $0.names, terms: $0.terms, translated: $0.translated, text: "", urgent: $0.urgent, general: false)
        }, language: app.language.rawValue)
        animalIndex = SearchIndex(entries: entries.filter { $0.id.hasPrefix("pet-") || $0.id == "pets" }, language: app.language.rawValue)
        let ordinary = subjects + calls + missing + entries.filter { !SearchTerms.specific.contains($0.id) }
        index = SearchIndex(entries: ordinary, language: app.language.rawValue)
        // Preserve prefix and spelling matches in titles and editorial terms.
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
        // A pet can be the reason someone wants to go back into a burning home.
        // Keep the full fire phrase ahead of a match on the animal alone.
        guard !(own?.animals ?? animals).isDisjoint(with: words), GuidePhrases.fireGuide(for: text) == nil else { return false }
        let people = ["child", "baby", "man", "woman", "person", "ребен", "младен", "человек", "женщин", "мужчин"]
        return !words.contains { word in
            bites.contains { word.hasPrefix($0) } || people.contains { word.hasPrefix($0) } || own?.notAnimals.contains { word.hasPrefix($0) } == true
        }
    }

    private func animalResults(_ text: String) -> [Guide] {
        let matches = animalIndex.search(query: text)
        let ranked = specificPhrases?.find(text: text, ordinary: matches) ?? []
        // Never substitute preparation tips when the matching urgent guide is hidden.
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
            // A seizure alone does not establish fever or identify the age of the patient.
            let fever = ["fever", "febril", "hot", "температур", "жар", "фебрил", "лихорад"]
            guard text.foldedForSearch.split(whereSeparator: { !$0.isLetter }).contains(where: { word in
                fever.contains { word.hasPrefix($0) }
            }) else { return nil }
        }
        // A nearer phrase of another guide is a better subject, for example "I lost my mother in a shop".
        if let nearest = phrases?.find(text: text, ordinary: index.search(query: text)).first,
           nearest.id != match.id, !nearest.id.hasPrefix("pet-"), nearest.score > match.score { return nil }
        return match
    }

    // A public library and a collection of offline files can have the same name.
    // Keep complete local aliases. In a longer question, look for a digital context.
    private func mentionsOfflineLibrary(_ text: String) -> Bool {
        let words = Self.key(text).split(separator: " ")
        if words.count == 1, let word = words.first,
           let terms = SearchTerms.bundled["offline-library"]?[language]?.terms,
           Self.key(terms).split(separator: " ").contains(word) { return false }
        // Only English and Russian have a phrase index for answers.
        guard words.contains(where: { $0.hasPrefix("librar") || $0.hasPrefix("библиотек") }) else { return true }
        let hints = ["offline", "kiwix", "zim", "download", "digital", "internet", "wikipedia",
                     "офлайн", "кивикс", "скача", "цифров", "интернет", "википед", "архив"]
        return words.contains { word in hints.contains { word.hasPrefix($0) } }
    }

    /// Ranked candidates before the list removes conflicting instructions.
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

    /// The subjects of a complete text. The emergency call is not a subject.
    func subjects(_ text: String) -> [(guide: Guide, subject: TextSubject)] {
        if let id = priority(text) ?? rolePhrase(text) {
            guard id != SearchTerms.call, let guide = guides[id] else { return [] }
            return [(guide, TextSubject(id: id, isCertain: true))]
        }
        return (Self.animalQuery(text, language: language) ? animalIndex : index).subjects(text: text, language: language).compactMap { subject in guides[subject.id].map { ($0, subject) } }
    }

    /// A guide for a question. `isDanger` is true if the question can be about danger to life now.
    struct Near {
        let guide: Guide
        let isDanger: Bool
        let score: Float
        var isExact = false
        /// Only for `best`.
        var isAnswer = false
    }

    /// The guides for a question, best first: the example phrases together with the ordinary search. Almost each text finds a guide, so this is not a sign of an answer.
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
        // As in `find`: the call takes the place of a hidden urgent guide, and without a number a similar guide can be wrong.
        func id(_ match: PhraseMatch) -> String { hidden.contains(match.id) ? SearchTerms.call : match.id }
        if let first = found.first, id(first) == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var known = Set<String>()
        return found.compactMap { match in
            guard !match.id.hasPrefix("pet-"), known.insert(id(match)).inserted, let guide = guides[id(match)] else { return nil }
            return Near(guide: guide, isDanger: guide.urgency == .immediate || match.danger, score: match.score)
        }
    }

    /// A complete phrase or a rule of its own selects the guide.
    private func hasRule(_ text: String) -> Bool { priority(text) != nil || rolePhrase(text) != nil || WaterSearch.match(text) != nil }

    /// The index for the text. In the Russian interface, a text in Latin letters is English or transliterated Russian.
    private func index(for text: String) -> GuideIndex? {
        // Do not build the indexes for a language without phrases.
        guard GuidePhrases.bundled[language] != nil, let own = guideIndexes[language] else { return nil }
        guard language == AppLanguage.russian.rawValue, text.contains(where: { $0.isASCII && $0.isLetter }), let english = guideIndexes[AppLanguage.english.rawValue] else { return own }
        return (english.find(text: text, meaning: nil).first?.score ?? 0) > (own.find(text: text, meaning: nil).first?.score ?? 0) ? english : own
    }

    private func isUrgentID(_ id: String) -> Bool { id == SearchTerms.call || hidden.contains(id) || guides[id]?.urgency == .immediate }

    /// The guides for an answer, best first, and how near each one is. Only English and Russian have an index. A text about an animal has its own search.
    func best(_ text: String) -> [Near]? {
        if !hasRule(text), Self.animalQuery(text, language: language) { return nil }
        guard let index = index(for: text) else { return nil }
        guard !hasRule(text) else { return near(text).map { Near(guide: $0.guide, isDanger: $0.isDanger, score: $0.score, isAnswer: true) } }
        func guide(_ id: String) -> Guide? { guides[hidden.contains(id) ? SearchTerms.call : id] }
        let found = index.find(text: text, meaning: meaning)
        if found.first?.id == "offline-library", !mentionsOfflineLibrary(text) { return [] }
        // If the nearest guide is not available, a similar guide can be wrong.
        guard let first = found.first, guide(first.id) != nil else { return [] }
        return found.compactMap { match in guide(match.id).map { Near(guide: $0, isDanger: match.danger, score: match.score, isAnswer: match.isAnswer) } }
    }

    /// `isNamed` is true if a word of the text is a name of an urgent guide. A complete phrase and a text about an animal have their own rules.
    func isDanger(_ text: String, isNamed: Bool) -> Bool {
        let hasSign = isNamed || isNearDanger(text)
        guard !hasRule(text), !Self.animalQuery(text, language: language), let index = index(for: text) else { return hasSign }
        func marks(_ meaning: QuestionMeaning?) -> Bool {
            // The name of a place or of a means of transport is near the guides about coercion.
            index.isDanger(text: text, hasSign: hasSign, meaning: meaning)
                && (hasSign || index.find(text: text, meaning: meaning).first.map { !CoercionTopics.ids.contains($0.id) } == true)
        }
        // The model can add a danger that the words do not show. It never removes one, because a missed emergency is worse than a false one.
        return marks(nil) || meaning.map(marks) == true
    }

    /// The nearest phrase describes danger to life. Only English and Russian have phrases.
    func isNearDanger(_ text: String) -> Bool {
        if let id = priority(text) { return id == SearchTerms.call || hidden.contains(id) || guides[id]?.urgency == .immediate || injuries[Self.key(text)]?.danger == true }
        if let match = rolePhrase(text) { return hidden.contains(match) || guides[match]?.urgency == .immediate || danger(text) }
        if let id = WaterSearch.match(text), hidden.contains(id) || guides[id]?.urgency == .immediate { return true }
        if Self.animalQuery(text, language: language) { return specificPhrases?.isDanger(text: text, ordinary: animalIndex.search(query: text), language: language) ?? false }
        return scenario(text)?.danger == true || (phrases?.isDanger(text: text, ordinary: matches(text), language: language) ?? false)
    }

    /// The first guide for an urgent text. `certain` has its subjects from `SubjectCheck`. The emergency call is first if no guide is certainly about the text, because a guide about another subject is wrong.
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
            // The guide that the text names is before a guide for a special case that is only a little nearer: "a person is choking" is not about a baby.
            // Compare the guides before the call takes the place of a hidden one, because a similar guide can be wrong.
            let named = nearest.first { certain.contains($0.id) && $0.score >= Self.nearPart * first.score }
            if let id = named?.id ?? (first.score >= Self.nearPart * found[0].score ? first.id : nil) { return guides[id] ?? guides[SearchTerms.call] }
        }
        let ordinary = matches(text)
        let similar = phrases?.find(text: text, ordinary: ordinary).map { ($0.id, $0.score) } ?? ordinary.map { ($0, 0) }
        func guide(_ id: String) -> Guide? { guides[id].flatMap { $0.urgency == .immediate && !$0.isAnimal ? $0 : nil } }
        if let id = similar.first(where: { certain.contains($0.0) && (hidden.contains($0.0) || guide($0.0) != nil) })?.0 { return guide(id) ?? guides[SearchTerms.call] }
        // A sign without a guide, such as a fall from a window, needs a nearer phrase than a text without such a sign.
        if let (id, score) = similar.first, isNearDanger(text), score >= (tellsDanger(text: text, language: language) ? 0.55 : 0) { return guide(id) ?? guides[SearchTerms.call] }
        return guides[SearchTerms.call]
    }

    func find(_ text: String) -> [Guide] {
        // A complete instruction can contain the words of another emergency, such as absent breathing.
        if let matches = completeTexts[text] { return matches.compactMap { guides[$0] } }
        // A violence guide starts with the emergency action. Keep its exact route in ordinary search.
        // The urgent and answer paths still use the danger flag.
        if Self.violenceGuide(text) == nil, let id = priority(text) {
            // A dangerous injury can have a non-urgent guide. Keep the call next to it.
            if let injury = injuries[Self.key(text)], injury.id == id, injury.danger,
               let guide = guides[id], guide.urgency != .immediate {
                return [guide, guides[SearchTerms.call]].compactMap(\.self)
            }
            // The example phrases of a translation can be one word, and the call alone would hide the guide.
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
        // Exact titles and phrases above still work. Do not infer a hazard from a venue alone.
        if Self.venues.contains(Self.normalize(text)) { return [] }
        var found = matches(text)
        // Short questions can have another meaning in isolation ("развести" also means to start a fire).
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
        // An isolated word in several unrelated instructions (for example a hotel in
        // travel safety and animal care) is insufficient to identify a subject.
        if words.count == 1, !found.isEmpty, !found.contains(SearchTerms.call),
           topicIndex.search(query: text).isEmpty { return [] }
        if let id = Self.violenceGuide(text) {
            // Never replace a hidden card with an unrelated emergency such as CPR.
            guard guides[id] != nil else { return [guides[SearchTerms.call]].compactMap { $0 } }
            found.insert(id, at: 0)
        }
        // The best match is a hidden urgent guide and there is no number to call. A similar guide can be wrong, for example for a baby.
        if found.first == SearchTerms.call, guides[SearchTerms.call] == nil { return [] }
        var shown = Set<String>()
        var results = found.filter { shown.insert($0).inserted }.compactMap { guides[$0] }
        // A general call can also match "fire" in a question about cleanup or a drill.
        // A hidden emergency matched above has only the call and cannot enter this path.
        if results.first?.id == SearchTerms.call, results.count > 1,
           results[1].urgency != .immediate, SearchTerms.fireSubjects.contains(results[1].id),
           let names = SearchTerms.bundled[results[1].id] {
            let query = Set(text.lowercased().split { !$0.isLetter && !$0.isNumber })
            // A reader can use the interface language, the guide language or English.
            let codes = [language, results[1].language.rawValue, AppLanguage.english.rawValue]
            let matchesTopic = codes.contains { code in
                guard let name = names[code]?.names else { return false }
                let topic = Set(name.lowercased().split { !$0.isLetter && !$0.isNumber })
                return query.intersection(topic).count >= 2
            }
            if matchesTopic { results.swapAt(0, 1) }
        }
        // For a specific fire, a second guide can give the opposite advice. For example,
        // shelter in a car during an external wildfire, but leave a burning car.
        if let first = results.first, first.urgency == .immediate, SearchTerms.fireSubjects.contains(first.id),
           text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).count > 1 {
            return results.filter { $0.id == first.id || $0.id == SearchTerms.call }
        }
        let key = Self.key(text)
        // A partial match cannot replace an emergency, a hidden guide or a more specific title.
        guard hasDigitalGuides, key.contains(" "), results.first?.urgency != .immediate,
              !tellsDanger(text: text, language: language),
              let best = phrases?.find(text: text, ordinary: []).first, best.score >= Self.digitalSimilarity,
              !best.danger, let guide = guides[best.id], guide.digitalSection != nil,
              results.first.map({ Self.key($0.title) }) != key else { return results }
        return [guide] + results.filter { $0.id != best.id }
    }
}

/// Tells which subject a text has, also if its guide is withdrawn. Use the result only to decide what the app must not write. Never show it.
struct SubjectCheck: Sendable {
    /// A withdrawn guide is still a dangerous subject.
    private static let guides = GuideLibrary(documents: GuideLibrary.bundledDocuments, withdrawals: Data(#"{"format":1,"withdrawn":[]}"#.utf8))
    private let search: GuideSearch
    private let language: String

    init(_ app: AppLocale, meaning: QuestionMeaning? = nil) {
        search = GuideSearch(app, library: Self.guides, meaning: meaning)
        language = app.language.rawValue
    }

    /// The index reads only a short text, so a long one has several parts.
    private func parts(_ text: String) -> [String] {
        text.split(whereSeparator: { ".!?;։\n".contains($0) }).flatMap { sentence in
            stride(from: 0, to: sentence.count, by: 150).map { String(sentence.dropFirst($0).prefix(200)) }
        }
    }

    /// A false mark shows the emergency call above the answer, and a missed emergency can cost a life. So the example phrases also count, although they mark some ordinary questions.
    func isUrgent(_ text: String) -> Bool {
        // A description can go through several sentences, so this check reads the complete text. It knows the ordinary uses of its words, so a calm question does not remove its result.
        !describedDangers(text: text, language: language).isEmpty
            || !isCalm(text: text) && parts(text).contains { tellsDanger(text: $0, language: language) || search.isDanger($0, isNamed: names($0)) }
    }

    /// Only the words of the text, without the example phrases. A false mark stops a translation completely.
    func namesDanger(_ text: String) -> Bool {
        parts(text).contains { part in
            tellsDanger(text: part, language: language) || names(part)
        }
    }

    /// The part has a name of an urgent guide.
    private func names(_ part: String) -> Bool { search.subjects(part).contains { $0.guide.urgency == .immediate && $0.subject.isCertain } }

    /// The guides about the subject of the text.
    func certain(_ text: String) -> Set<String> { Set(parts(text).flatMap { search.subjects($0) }.filter { $0.subject.isCertain }.map { $0.guide.id }) }

    /// A subject that needs a review of its medical and safety content.
    /// A generated text needs the wide check, because the index can reject a sign of danger.
    func needsReview(_ text: String) -> Bool { isAboutHealth(text: text, language: language) || namesDanger(text) || parts(text).contains(where: search.isNearDanger) || isUrgent(text) || parts(text).contains { search.subjects($0).contains { $0.guide.medical && $0.subject.isCertain } } }
}

/// Finds the kinds of places for a text, also with another word form or writing system.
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
