import Foundation

/// A part of a guide or a book, with a link to its exact place.
struct AnswerPassage: Identifiable, Equatable {
    let target: SearchTarget
    let title: String
    let section: String
    /// Other words for the subject. The user does not see them.
    var terms = ""
    let text: String
    /// The date of the source as `YYYY-MM-DD`.
    let date: String?
    /// The language of the text, if the source has only one.
    var language: String? = nil
    /// A model can use this text. Reviewed instructions and medical books are only for reading.
    var isForModel: Bool
    var isEnough = false
    var id: String { target.id + " " + text }

    var isGuide: Bool { if case .step = target { true } else { false } }

    var input: Passage { Passage(context: title + " " + section, terms: terms, text: text, language: language) }

    /// A match on a later instruction cannot establish that the first step answers the question.
    /// The guide can still qualify through its subject. Always start with the safety conditions.
    var safeEntry: Self {
        guard case let .step(guide, index) = target, guide.medical, index > 0, let first = guide.steps.first else { return self }
        return Self(target: .step(guide, 0), title: title, section: section, terms: terms, text: first.text,
                    date: date, language: language, isForModel: false, isEnough: false)
    }

    /// VoiceOver reads the text with a voice for its language.
    var spoken: AttributedString {
        var value = AttributedString(text)
        if case let .step(guide, _) = target, guide.discreet, let scope = guide.scope {
            value += AttributedString(" " + scope)
        }
        value.languageIdentifier = language
        return value
    }

    /// A source without a new edition for two years.
    func isOld(at now: Date = .now) -> Bool {
        guard let date, let day = try? Date(date, strategy: .iso8601.year().month().day()) else { return false }
        return now.timeIntervalSince(day) > 2 * 365 * 86400
    }

    static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.isEnough == b.isEnough }
}

/// A model of meaning, if the user has the package.
struct MeaningSource: Sendable {
    let question: @Sendable (String) async -> QuestionMeaning?
    /// How near each passage is to the question. Empty without a value.
    var passages: @Sendable (String, [String]) async -> [Float] = { _, _ in [] }
}

/// Finds the passages for a question in the visible guides and the installed books. It keeps nothing on the disk and does not read the plan.
@Observable @MainActor
final class AnswerFinder {
    struct Result {
        let question: String
        /// The guide or the call that must be first. The app then generates no text.
        var urgent: Guide?
        /// Also true if the region has no number and no guide is available.
        var isUrgent = false
        var needsReview = false
        var passages: [AnswerPassage] = []
        /// Guides that are near the question and not in `danger`. They are only links below "No answer found", not an answer.
        var guides: [Guide] = []
        /// The best guides for danger to life. The check of the words can miss an emergency, so each question shows them.
        var danger: [Guide] = []
        /// Books that gave no answer.
        var damaged: [InstalledPackage] = []
        /// Books that needed more time than the limit.
        var slow: [InstalledPackage] = []

        /// The identity of the row for `urgent`.
        static let firstGuide = "answers.first"

        /// The first row that gives help: a number, or a guide if the region has no number.
        func help(_ contacts: [EmergencyContact]) -> String {
            if urgent?.isAnimal == true { return Self.firstGuide }
            return contacts.first?.id ?? (urgent == nil ? danger.first?.id ?? EmergencyCall.noNumber : Self.firstGuide)
        }

        /// The first passage is a step of a guide about the subject of the question, with the example phrases as a second sign.
        var hasGuide = false

        var isEnough: Bool { hasGuide || passages.contains(where: \.isEnough) }
        /// The evidence for a generated text. The subject of a guide is not sufficient here.
        var evidence: [AnswerPassage] {
            isUrgent || needsReview ? [] : Array(passages.filter { $0.isEnough && $0.isForModel }.prefix(4))
        }
    }

    nonisolated static let limit = 5
    /// The similarity for a guide about danger beside an urgent question. The value comes from the own test set.
    private nonisolated static let nearGuide: Float = 0.3
    /// A link below "No answer found" needs more. Most questions about other subjects stay below it, but a part of a word can be the same: "championship" and "relationship".
    private nonisolated static let linkedGuide: Float = 0.35
    /// The nearest phrase must be so similar that its guide can be an answer. Lower values gave more false answers in the test sets.
    private nonisolated static let similar: Float = 0.45
    /// A guide with a lower value is not near the question. Its steps have some of the words only.
    private nonisolated static let nearStep: Float = 0.3
    private nonisolated static let pageLimit = 6
    /// Each open book needs memory.
    private nonisolated static let bookLimit = 3
    /// For one book. It limits the work for a hostile page, because nothing can stop the ranking.
    private nonisolated static let passageLimit = 2000
    private nonisolated static let meaningTime: Duration = .seconds(1)
    /// A passage of a book with this similarity to the question is evidence without all its words: "boat" and "ferry". Most questions without an answer in the test book stay below it.
    private nonisolated static let meaningEvidence: Float = 0.84
    /// A guide that is much nearer than the passage is a better source.
    private nonisolated static let meaningGuide: Float = 0.05
    /// The model reads only the best passages of the words, because each one needs time.
    private nonisolated static let meaningPassages = 6

    private(set) var result: Result?
    private(set) var isSearching = false
    private let timeout: Duration
    @ObservationIgnored private var number = 0

    @ObservationIgnored private var prepared: (app: AppLocale, subjects: Task<SubjectCheck, Never>)?

    init(timeout: Duration = .seconds(10)) { self.timeout = timeout }

    /// Build the safety index while the user types. It includes withdrawn subjects.
    /// Only the separate search for visible guides depends on installed updates.
    func prepareSubjects(for app: AppLocale) {
        guard prepared?.app != app else { return }
        prepared = (app, Task.detached(priority: .userInitiated) { SubjectCheck(app) })
    }

    /// A new question replaces an earlier one.
    func ask(_ text: String, app: AppLocale, library: GuideLibrary = .bundled, packages: [InstalledPackage], meaning: MeaningSource? = nil) async {
        let question = String(text.trimmed.prefix(BookReader.queryLimit))
        number += 1
        let number = number
        (result, isSearching) = (nil, !question.isEmpty)
        guard !question.isEmpty else { return }
        // The model is an addition. A slow start of the model must not delay the call and the urgent guides.
        let values = if let meaning { await Self.limited(Self.meaningTime) { await meaning.question(question) }.value ?? nil } else { QuestionMeaning?.none }
        guard number == self.number else { return }
        // A model can add a sign of danger for this question only.
        let preparedSubjects = values == nil && prepared?.app == app ? prepared?.subjects : nil
        let found = await Task.detached(priority: .userInitiated) { () -> (Result, [AnswerPassage], Set<String>, GuideSearch.Near?, [String]?) in
            let search = GuideSearch(app, library: library, meaning: values)
            let subjects = await preparedSubjects?.value ?? SubjectCheck(app, meaning: values)
            let certain = subjects.certain(question), isUrgent = subjects.isUrgent(question)
            // A pet name alone does not indicate an emergency. A question about camp rules
            // can match the text of a veterinary guide before it matches the book.
            let isBuilding = LibraryTopics.isBuilding(question)
            func relevant(_ guide: Guide) -> Bool {
                if isBuilding, LibraryTopics.ids.contains(guide.id) { return false }
                return isUrgent || !guide.isAnimal || guide.urgency != .immediate || certain.contains(guide.id)
            }
            let near = search.near(question).filter { relevant($0.guide) }
            let urgent = isUrgent ? search.urgent(question, certain: certain) : nil
            // For an urgent question, a guide about another subject is wrong.
            let danger = near.filter { $0.isDanger && $0.guide.id != urgent?.id && $0.guide.id != SearchTerms.call && (!isUrgent || $0.score >= Self.nearGuide || certain.contains($0.guide.id)) }
                .prefix(2).map(\.guide)
            // Shared words such as “phone number” can select a digital subject without a matching situation.
            // Keep emergency results above independent of this check.
            let candidates = near.filter { $0.guide.digitalSection == nil || $0.score >= GuideSearch.digitalSimilarity }
            let result = Result(question: question, urgent: urgent, isUrgent: isUrgent, needsReview: isUrgent || subjects.needsReview(question),
                                guides: Array(candidates.filter { $0.score >= Self.linkedGuide }.map(\.guide).filter { guide in guide.urgency != .immediate && !danger.contains { $0.id == guide.id } }.prefix(3)), danger: danger)
            let best = candidates.first.flatMap { $0.score >= Self.similar && certain.contains($0.guide.id) ? $0 : nil }
            // A place and a means of transport can match several steps without indicating coercion.
            // Keep emergency routing independent of this filter for ordinary answers.
            // The steps of all guides have almost each word, so only the guides near the question can give a passage. The index has no guide that only a package has.
            let ranked = search.best(question)
            let nearIDs = ranked.map { Set($0.filter { $0.score >= Self.nearStep }.map(\.guide.id)) }
            // An urgent guide is not an answer to an ordinary question: "How much is a ferry ticket?" is not about an accident. It is in `danger`.
            // If the nearest guide is not an answer, a guide after it is about a part of the question only.
            // Two guides leave the third place for a book.
            let answers = ranked.map { isUrgent || $0.first?.isAnswer != true ? [] : $0.filter { $0.isAnswer && $0.guide.urgency != .immediate }.prefix(2).map(\.guide.id) }
            let guides = Guide.catalog(app, library: library).filter { guide in
                relevant(guide) && (guide.digitalSection == nil || guide.id == best?.guide.id)
                    && (nearIDs?.contains(guide.id) != false || !GuideSearch.bundled.contains(guide.id))
                    && (isUrgent || !CoercionTopics.ids.contains(guide.id) || certain.contains(guide.id) || answers?.contains(guide.id) == true)
            }
            return (result, Self.steps(guides, app), certain, best, answers)
        }.value
        guard number == self.number else { return }
        var next = found.0
        // The urgent guides and the call do not wait for the books.
        result = next
        // Each book has its own time limit. A damaged index can keep the library busy forever, and nothing can stop it.
        let books = packages.filter { $0.manifest.type == .book }.sorted { $0.id < $1.id }
        var fromBooks: [AnswerPassage] = []
        for start in stride(from: 0, to: books.count, by: Self.bookLimit) {
            let answers = books[start...].prefix(Self.bookLimit).map { book in (book, Self.limited(timeout) { await Self.passages(question, in: book, app) }) }
            await withTaskCancellationHandler {
                for (book, answer) in answers {
                    switch await answer.value {
                    case let .some(.some(passages)): fromBooks += passages
                    case .some(.none): next.damaged.append(book)
                    case .none: next.slow.append(book)
                    }
                }
            } onCancel: { answers.forEach { $0.1.cancel() } }
            guard number == self.number else { return }
        }
        let all = found.1 + fromBooks
        var confirmed = Set<String>()
        if let meaning, let values, !fromBooks.isEmpty {
            let work = Self.limited(Self.meaningTime) { [fromBooks] in await Self.confirmed(question, fromBooks, values, meaning, language: app.language.rawValue) }
            // An old question must not use the time of the model that the next one needs.
            confirmed = await withTaskCancellationHandler { await work.value ?? [] } onCancel: { work.cancel() }
        }
        guard number == self.number else { return }
        next.passages = await Task.detached(priority: .userInitiated) { [confirmed] in Self.rank(question, all, confirmed: confirmed, language: app.language.rawValue) }.value
        guard number == self.number else { return }
        if found.4 == nil, let first = next.passages.first, case let .step(guide, _) = first.target {
            // If the user sees a different step, the nearest example must also confirm the guide.
            next.hasGuide = first == first.safeEntry ? found.2.contains(guide.id) : found.3?.guide.id == guide.id
        }
        // A passage about the same words can rank above a complete guide query.
        // Keep explicit destinations first without changing emergency or evidence checks.
        if found.4 == nil, let match = found.3, !next.isEnough || (match.isExact && !next.isUrgent) {
            let best = match.guide.id
            let steps = found.1.filter { if case let .step(guide, _) = $0.target { guide.id == best } else { false } }
            if let step = Self.rank(question, steps, language: app.language.rawValue).first ?? steps.first {
                next.passages = Array(([step] + next.passages.filter { $0 != step }).prefix(Self.limit))
                next.hasGuide = true
            }
        }
        let steps = (found.4 ?? []).compactMap { id in
            let steps = found.1.filter { if case let .step(guide, _) = $0.target { guide.id == id } else { false } }
            return Self.rank(question, steps, language: app.language.rawValue).first ?? steps.first
        }
        if let answers = found.4 {
            // The words of a step alone do not make its guide an answer.
            for index in next.passages.indices {
                if case let .step(guide, _) = next.passages[index].target, !answers.contains(guide.id), GuideSearch.bundled.contains(guide.id) { next.passages[index].isEnough = false }
            }
            next.passages = steps + next.passages
            next.hasGuide = !steps.isEmpty
        }
        var seen = Set<String>()
        next.passages = Array(next.passages.map(\.safeEntry).filter { seen.insert($0.id).inserted }.prefix(Self.limit))
        (result, isSearching) = (next, false)
    }

    func clear() {
        number += 1
        (result, isSearching) = (nil, false)
    }

    /// Reviewed guides are before books, and passages with enough evidence are before all others.
    /// `confirmed` has the passages that a model of meaning found sufficient. They are only for reading, because no rule checked that the words of the question are in them.
    nonisolated static func rank(_ question: String, _ all: [AnswerPassage], confirmed: Set<String> = [], language: String) -> [AnswerPassage] {
        let ranked = rankPassages(question: question, passages: all.map(\.input), language: language).map { item in
            var passage = all[Int(item.index)]
            passage.isEnough = item.isEnough
            if !item.isEnough, confirmed.contains(passage.id) { (passage.isEnough, passage.isForModel) = (true, false) }
            return passage
        }
        var known = Set<String>()
        let ordered = ranked.filter { $0.isEnough && $0.isGuide } + ranked.filter { $0.isEnough && !$0.isGuide } + ranked.filter { !$0.isEnough }
        return Array(ordered.filter { known.insert($0.text).inserted }.prefix(limit))
    }

    /// The best passages of the books that are about the same as the question, without a wrong name or number.
    private nonisolated static func confirmed(_ question: String, _ books: [AnswerPassage], _ values: QuestionMeaning, _ meaning: MeaningSource, language: String) async -> Set<String> {
        let best = rankPassages(question: question, passages: books.map(\.input), language: language).filter(\.hasDetails).prefix(meaningPassages).map { books[Int($0.index)] }
        guard !best.isEmpty else { return [] }
        let found = await meaning.passages(question, best.map { [$0.title, $0.section, $0.text].filter { !$0.isEmpty }.joined(separator: ". ") })
        let least = max(meaningEvidence, (values.guides.map(\.score).max() ?? 0) - meaningGuide)
        return Set(zip(best, found).filter { $1 >= least }.map(\.0.id))
    }

    nonisolated static func steps(_ guides: [Guide], _ app: AppLocale) -> [AnswerPassage] {
        let languages = [app.language, app.guides.language].reduce(into: [AppLanguage]()) { if !$0.contains($1) { $0.append($1) } }
        return guides.flatMap { guide in
            let names = SearchTerms.join(guide.id, languages, \.names)
            // A hotel room or a parked car alone must not supply an answer about fire.
            let fire = GuideTopics.fireIDs.contains(guide.id)
            let terms = fire ? names
                : guide.keywords + " " + names + " " + SearchTerms.join(guide.id, languages, \.terms)
            // Never present a treatment quantity without the source exclusions or the applicable warning.
            // Match all the steps, but never skip a decision that makes a later instruction safe.
            let includeScope = guide.readScopeAtEachStep
            let startAtBeginning = guide.digitalSection != nil || includeScope || guide.hasChoices
            let entries = startAtBeginning || guide.steps.contains(where: \.end) ? guide.steps.prefix(1) : guide.steps[...]
            let searchTerms = startAtBeginning && !fire ? ([terms] + guide.steps.map(\.text)).joined(separator: " ") : terms
            return entries.enumerated().map { index, step in
                let text = includeScope ? [guide.scope, step.text].compactMap { $0 }.joined(separator: " ") : step.text
                return AnswerPassage(target: .step(guide, index), title: guide.title, section: "", terms: searchTerms, text: text,
                              date: guide.updated ?? guide.sources.first?.checked, language: app.guides.language.rawValue, isForModel: !guide.medical && guide.urgency != .immediate)
            }
        }
    }

    /// `nil` if the book is damaged.
    private nonisolated static func passages(_ question: String, in book: InstalledPackage, _ app: AppLocale) async -> [AnswerPassage]? {
        guard let url = book.book, let reader = await BookReader.open(url) else { return nil }
        var pages: [BookHit] = []
        for query in queries(questionWords(question: question, language: app.language.rawValue)) {
            // Without an answer, a newer search in this book replaced this one, for example the last one of an earlier question.
            var answer = await reader.search(query)
            for _ in 0 ..< 3 where answer == nil && !Task.isCancelled { answer = await reader.search(query) }
            guard !Task.isCancelled else { return [] }
            guard let hits = answer else { continue }
            guard !hits.failed else { return nil }
            for hit in hits.titles.prefix(3) + hits.text.prefix(pageLimit) where !pages.contains(where: { $0.path == hit.path }) { pages.append(hit) }
            if pages.count >= pageLimit { break }
        }
        var found: [AnswerPassage] = []
        let isForModel = !BookSet.isMedical(book.id), languages = book.manifest.languages ?? []
        // A manifest can have "rus" for "ru".
        let language = languages.count == 1 ? Locale.canonicalLanguageIdentifier(from: languages[0]) : nil
        let bookLanguage = language.flatMap { Locale(identifier: $0).language.languageCode?.identifier } ?? app.language.rawValue
        let healthLanguages = healthLanguages(languages, app.language)
        let isMedical = { (text: String) in healthLanguages.contains { isAboutHealth(text: text, language: $0) } }
        for hit in pages.prefix(pageLimit) {
            guard !Task.isCancelled else { return [] }
            guard let page = await reader.page(hit.path), page.type.hasPrefix("text/html") else { continue }
            let parts = pagePassages(html: page.data, language: bookLanguage)
            // A general book also has medical articles. The first passage tells the subject, and a later one can have no word about health.
            let isForModel = isForModel && !isMedical(hit.title + ". " + (parts.first?.text ?? ""))
            found += parts.prefix(passageLimit - found.count).map { part in
                AnswerPassage(target: .passage(book, hit, start(part.text)), title: hit.title, section: part.section == hit.title ? "" : part.section, text: part.text,
                              date: book.manifest.published, language: language, isForModel: isForModel)
            }
        }
        guard !Task.isCancelled else { return [] }
        // The best of this book are sufficient for the common order.
        return rankPassages(question: question, passages: found.map(\.input), language: app.language.rawValue).prefix(20).map { item in
            let passage = found[Int(item.index)]
            // The title can have the only word about health, for example the name of a medicine.
            let all = [passage.title, passage.section, passage.text].joined(separator: ". ")
            guard isMedical(all) || addressesAModel(text: all) else { return passage }
            return AnswerPassage(target: passage.target, title: passage.title, section: passage.section, text: passage.text, date: passage.date, language: passage.language, isForModel: false)
        }
    }

    /// The languages whose words about health count in a book, because a missed word can hurt a person.
    /// A book that does not tell its language can be in any of them.
    nonisolated static func healthLanguages(_ declared: [String], _ app: AppLanguage) -> [String] {
        let known = declared.compactMap { Locale(identifier: Locale.canonicalLanguageIdentifier(from: $0)).language.languageCode?.identifier }
        let isKnown = !known.isEmpty && known.count == declared.count && !known.contains { ["und", "mul"].contains($0) }
        return Array(Set(known + [app.rawValue] + (isKnown ? [] : AppLanguage.allCases.map(\.rawValue)))).sorted()
    }

    /// The index of a book finds only pages with all words. A question has more words than its answer, so each next text has fewer.
    nonisolated static func queries(_ words: [String]) -> [String] {
        let words = Array(words.prefix(6))
        var all = [words.joined(separator: " ")]
        if words.count > 2 { all += words.indices.map { skip in words.indices.filter { $0 != skip }.map { words[$0] }.joined(separator: " ") } }
        if words.count > 1 { all += words.sorted { $0.count > $1.count }.prefix(4) }
        return all.filter { !$0.isEmpty }
    }

    /// The start of the passage, because the reader finds only a text without a break.
    private nonisolated static func start(_ text: String) -> String {
        // The core puts the text before a list in front of each item.
        let item = text.range(of: ": ", options: .backwards).map { String(text[$0.upperBound...]) } ?? text
        let text = item.count < 10 ? text : item
        guard text.count > 60 else { return text }
        let part = text.prefix(60)
        return String(part.lastIndex(of: " ").map { part[..<$0] } ?? part)
    }

    /// The work continues without its result after the time limit.
    private nonisolated static func limited<Value: Sendable>(_ time: Duration, _ work: @escaping @Sendable () async -> Value) -> Task<Value?, Never> {
        // Without time there is no result, also if the work is as fast as the clock.
        guard time > .zero else { return Task { nil } }
        let (results, report) = AsyncStream.makeStream(of: Value?.self)
        let task = Task { report.yield(await work()) }
        return Task {
            defer { task.cancel() }
            let clock = Task { try? await Task.sleep(for: time); report.yield(nil) }
            defer { clock.cancel(); report.finish() }
            for await value in results { return value }
            return nil
        }
    }
}
