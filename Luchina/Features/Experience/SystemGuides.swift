import AppIntents
import CoreSpotlight
import CryptoKit
import Foundation

struct GuideEntity: IndexedEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("Guide", table: "System"))
    static let defaultQuery = GuideQuery()

    let id: String
    let title: String
    let symbol: String
    let otherTitle: String?
    let words: [String]

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", image: .init(systemName: symbol), synonyms: otherTitle.map { ["\($0)"] } ?? [])
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.title = title
        attributes.displayName = title
        attributes.alternateNames = otherTitle.map { [$0] }
        attributes.keywords = words
        return attributes
    }

    static func all(_ app: AppLocale, system: AppLanguage = .suggested(from: Locale.preferredLanguages), library: GuideLibrary = .bundled) -> [Self] {
        let documents = Dictionary(library.guides.map { ($0.id, $0) }) { first, _ in first }
        return Guide.catalog(app, library: library).filter { !$0.discreet }.map { guide in
            let document = documents[guide.id]
            let other = document.map { $0.render($0.title, $0.language(system)) }
            let otherWords = document.map { $0.render($0.terms, $0.language(system)) } ?? ""
            let languages = Array(Set([guide.language, system])).sorted { $0.rawValue < $1.rawValue }
            let text = [guide.keywords, otherWords, SearchTerms.join(guide.id, languages, \.names)].joined(separator: " ")
            var seen: Set<String> = []
            return Self(id: guide.id, title: guide.title, symbol: guide.icon, otherTitle: other == guide.title ? nil : other,
                        words: text.split(whereSeparator: \.isWhitespace).map(String.init).filter { seen.insert($0.lowercased()).inserted })
        }
    }
}

struct GuideQuery: EntityStringQuery, IndexedEntityQuery {
    static let suggestions = 50

    static var app: AppLocale { AppLocale(identifier: UserDefaults.standard.string(forKey: "appLocale") ?? "") ?? .suggested }

    func entities(for identifiers: [String]) async throws -> [GuideEntity] {
        let wanted = Set(identifiers)
        return GuideEntity.all(Self.app).filter { wanted.contains($0.id) }
    }

    func suggestedEntities() async throws -> [GuideEntity] { Array(GuideEntity.all(Self.app).prefix(Self.suggestions)) }

    func entities(matching string: String) async throws -> [GuideEntity] { Self.find(string, Self.app) }

    static func find(_ text: String, _ app: AppLocale, library: GuideLibrary = .bundled) -> [GuideEntity] {
        let found = GuideSearch.shared(app, library: library).find(text)
        guard found.first?.discreet == false else { return [] }
        let entities = Dictionary(GuideEntity.all(app, library: library).map { ($0.id, $0) }) { first, _ in first }
        return found.compactMap { entities[$0.id] }
    }

    func reindexEntities(for identifiers: [String], indexDescription: CSSearchableIndexDescription) async throws {
        await SystemGuides.shared.update(Self.app, force: true)
    }

    func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {
        await SystemGuides.shared.update(Self.app, force: true)
    }
}

struct OpenGuideIntent: OpenIntent {
    static let title = LocalizedStringResource("Open a guide", table: "System")
    static let description = IntentDescription(LocalizedStringResource("Opens a guide of Luchina. It does not read the family plan.", table: "System"))
    static let supportedModes: IntentModes = .foreground(.immediate)

    @Parameter(title: LocalizedStringResource("Guide", table: "System")) var target: GuideEntity

    init() {}
    init(_ target: GuideEntity) { self.target = target }

    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$target)", table: "System") }

    @MainActor func perform() async throws -> some IntentResult {
        FunctionRequests.shared.next = .guide(target.id)
        return .result()
    }
}

actor SystemGuides {
    static let shared = SystemGuides()
    private static let saved = URL.cachesDirectory.appending(path: "SystemGuides.txt")

    private var work: Task<Void, Never>?

    func update(_ app: AppLocale, force: Bool = false) async {
        let earlier = work
        let task = Task(priority: .utility) {
            await earlier?.value
            await Self.replace(GuideEntity.all(app), force: force)
        }
        work = task
        await task.value
    }

    private static func replace(_ guides: [GuideEntity], force: Bool) async {
        let version = version(guides)
        guard force || (try? String(contentsOf: saved, encoding: .utf8)) != version else { return }
        try? FileManager.default.removeItem(at: saved)
        LuchinaShortcuts.updateAppShortcutParameters()
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        do {
            let index = CSSearchableIndex.default()
            try await index.deleteAppEntities(ofType: GuideEntity.self)
            try await index.indexAppEntities(guides)
            try version.write(to: saved, atomically: true, encoding: .utf8)
        } catch {}
    }

    static func version(_ guides: [GuideEntity]) -> String {
        let text = guides.map { ([$0.id, $0.title, $0.symbol, $0.otherTitle ?? ""] + $0.words).joined(separator: "\u{1f}") }.joined(separator: "\u{1e}")
        return SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
