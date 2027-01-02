import Foundation

/// One checklist. `docs/CHECKLISTS.md` describes each field of a bundled list.
struct Checklist: Decodable, Identifiable {
    enum Kind: String, Decodable, CaseIterable {
        case now, prepare, pack, regular
        /// The user made this list. It is only in the plan.
        case own
    }

    /// A value of the plan that the app can show next to an item. It never changes the mark.
    enum Fact: String, Decodable {
        case contact, point
    }

    /// The guide step that supports a text. `scripts/verify-checklists.py` checks the code.
    struct Basis: Decodable, Hashable {
        let guide: String
        let step: Int
    }

    struct Note: Decodable {
        let text: [String: String]
        let basis: [Basis]
    }

    /// A thing for the shopping list. Water, food and power are not here, because the supplies calculate their amounts.
    struct Buy: Decodable {
        let group: StockGroup
        let text: [String: String]
    }

    struct Item: Decodable, Identifiable {
        let id: String
        let text: [String: String]
        let basis: [Basis]
        let fact: Fact?
        let buy: [Buy]?
    }

    struct Group: Decodable {
        let title: [String: String]
        var items: [Item]
    }

    let id: String
    let kind: Kind
    let symbol: String
    let title: [String: String]
    let note: Note
    var groups: [Group]

    /// The marks of this list work with a locked plan. They contain only the IDs of the bundled items.
    var isPublic: Bool { kind == .now }
    /// The note tells when to stop using the list. Its first guide has the instructions.
    var hasUrgentNote: Bool { kind == .now || kind == .prepare }
    var items: [Item] { groups.flatMap(\.items) }
    var guideIDs: [String] {
        (note.basis + items.flatMap(\.basis)).map(\.guide).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    /// A withdrawn guide supports nothing. A list without its safety note does not show.
    func supported(by guides: Set<String>) -> Self? {
        func holds(_ basis: [Basis]) -> Bool { !basis.isEmpty && basis.allSatisfy { guides.contains($0.guide) } }
        guard holds(note.basis) else { return nil }
        var list = self
        list.groups = groups.compactMap { group in
            var group = group
            group.items.removeAll { !holds($0.basis) }
            return group.items.isEmpty ? nil : group
        }
        return list.groups.isEmpty ? nil : list
    }
}

struct ChecklistCatalog: Decodable {
    static let leavingHome = "leaving-home"
    /// The lists for the Preparation mode.
    static let threats = ["power-cut", "storm"]
    let lists: [Checklist]

    static let bundled: Self = Bundle.main.url(forResource: "Checklists", withExtension: "json")
        .flatMap { try? JSONDecoder().decode(Self.self, from: Data(contentsOf: $0)) } ?? Self(lists: [])

    @MainActor static func current(_ library: GuideLibrary = .bundled) -> [Checklist] {
        let guides = Set(library.guides.map(\.id))
        return bundled.lists.compactMap { $0.supported(by: guides) }
    }

    /// A list of the user is available only while the plan is unlocked.
    @MainActor static func find(_ id: String, in plan: Household?) -> Checklist? {
        current().first { $0.id == id } ?? plan?.ownLists.first { $0.id == id }
    }
}

enum ChecklistMark: String, Codable {
    case done, skipped
}

/// An item that the user wrote. It is always in the encrypted plan.
struct OwnChecklistItem: Codable, Equatable, Identifiable {
    static let limit = 200
    var id = UUID()
    var text: String
    var mark: ChecklistMark?

    var valid: Bool { !text.trimmed.isEmpty && text.count <= Self.limit }
}

/// The private part of one checklist. An ID of an item that a later version removed has no effect.
struct ChecklistRecord: Codable, Equatable, Identifiable {
    static let itemLimit = 100
    static let listLimit = 50
    static let titleLimit = 80
    private static let ownPrefix = "own/"
    /// The ID of the bundled list, or a new ID with a prefix for a list of the user.
    let id: String
    /// Only a list of the user has it.
    var title: String?
    var marks: [String: ChecklistMark] = [:]
    var own: [OwnChecklistItem] = []
    var checked: Date?
    /// Days between two checks. No value means the interval of the supplies.
    var interval: Int?

    /// A bundled ID has no slash, so a later version cannot bring a list with the same ID.
    static func newID() -> String { ownPrefix + UUID().uuidString }
    static func isOwn(_ id: String) -> Bool { id.hasPrefix(ownPrefix) }
    static func valid(title: String) -> Bool { !title.trimmed.isEmpty && title.count <= titleLimit }

    var valid: Bool {
        !id.isEmpty && Self.isOwn(id) == (title != nil) && title.map(Self.valid(title:)) != false && (1 ... 365).contains(interval ?? 1) && marks.count <= 1000 && own.count <= Self.itemLimit && own.allSatisfy(\.valid) && Set(own.map(\.id)).count == own.count
    }

    mutating func move(_ item: UUID, by offset: Int) {
        guard let index = own.firstIndex(where: { $0.id == item }), own.indices.contains(index + offset) else { return }
        own.swapAt(index, index + offset)
    }

    mutating func clearMarks() {
        marks = [:]
        for index in own.indices { own[index].mark = nil }
    }
}

extension Household {
    var checklistsValid: Bool {
        let records = checklists ?? []
        return records.count <= 100 && records.allSatisfy(\.valid) && Set(records.map(\.id)).count == records.count
    }

    /// The first version with checklists does not know the interval and would remove it on the next save.
    var hasCheckIntervals: Bool { checklists?.contains { $0.interval != nil } == true }

    /// Version 11 would remove the title and then refuse the record.
    var hasOwnLists: Bool { checklists?.contains { $0.title != nil } == true }

    /// The lists of the user in the form of a bundled list. Their items are only in the record.
    var ownLists: [Checklist] {
        (checklists ?? []).compactMap { record in
            record.title.map { Checklist(id: record.id, kind: .own, symbol: "list.bullet", title: ["en": $0], note: .init(text: [:], basis: []), groups: []) }
        }
    }

    /// The day of the next check, at the same time as the other reminders. A list without a saved check has none.
    func nextCheck(_ id: String, in zone: TimeZone = .current) -> Date? {
        let record = self[checklist: id]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return record.checked.flatMap { calendar.date(byAdding: .day, value: record.interval ?? inventory.reviewDays, to: $0) }
            .flatMap { calendar.date(bySettingHour: 9, minute: 0, second: 0, of: $0) }
    }

    /// A check with a later date is an error of the clock, so its age is not known.
    func isDue(_ id: String, at date: Date) -> Bool {
        guard let next = nextCheck(id), let checked = self[checklist: id].checked else { return false }
        return next <= date || checked > date
    }

    func dueChecks(_ lists: [Checklist], at date: Date) -> [Checklist] {
        (lists + ownLists).filter { list in
            !list.isPublic && isDue(list.id, at: date)
        }
    }

    /// Reading creates no record.
    subscript(checklist id: String) -> ChecklistRecord {
        get { checklists?.first { $0.id == id } ?? ChecklistRecord(id: id) }
        set {
            var records = checklists ?? []
            if let index = records.firstIndex(where: { $0.id == id }) { records[index] = newValue } else { records.append(newValue) }
            checklists = records
        }
    }

    /// A plan without records goes back to its earlier version.
    mutating func removeChecklist(_ id: String) {
        checklists?.removeAll { $0.id == id }
        if checklists?.isEmpty == true { checklists = nil }
    }
}

/// The marks of the lists for an urgent situation. The file has no text of the user.
@Observable @MainActor
final class ChecklistStore {
    typealias Marks = [String: [String: ChecklistMark]]
    /// The steps of these screens depend on the iPhone and the countries, so they are not in the catalog.
    static let rehearsal = "rehearsal"
    static let satellite = "satellite"
    static let shared = ChecklistStore(old: PublicSettings.store)

    private static let steps = [(PublicSettings.rehearsalSteps, rehearsal), (PublicSettings.satelliteSteps, satellite)]

    private(set) var marks: Marks = [:]
    /// The file exists but is not readable. A mark does not replace it, but a new start does.
    private(set) var damaged = false
    private let file: LocalFile<Marks>
    private let old: UserDefaults?

    /// `old` has the steps of the rehearsal and the satellite screen from an earlier version.
    init(folder: URL? = nil, old: UserDefaults? = nil) {
        file = folder.map { LocalFile(folder: $0) } ?? LocalFile("Checklists")
        self.old = old
        load()
    }

    func load() {
        do {
            marks = try file.read() ?? [:]
            damaged = false
        } catch {
            marks = [:]
            damaged = true
            return
        }
        for (key, list) in Self.steps {
            guard let steps = old?.stringArray(forKey: key) else { continue }
            var next = marks
            // A newer mark wins. The old value stays until the file has the marks.
            next[list, default: [:]].merge(steps.map { ($0, .done) }) { new, _ in new }
            guard (try? save(next)) != nil else { continue }
            old?.removeObject(forKey: key)
        }
    }

    func done(_ list: String) -> Set<String> { Set((marks[list] ?? [:]).filter { $0.value == .done }.keys) }

    func set(_ mark: ChecklistMark?, item: String, in list: String) throws {
        if damaged { load() }
        guard !damaged else { throw CocoaError(.fileReadCorruptFile) }
        var next = marks
        next[list, default: [:]][item] = mark
        try save(next)
    }

    func clear(_ list: String) throws {
        if damaged { load() }
        var next = marks
        next[list] = nil
        try save(next)
        damaged = false
        // The steps of an earlier version must not come back after the user clears them.
        for (key, value) in Self.steps where value == list { old?.removeObject(forKey: key) }
    }

    private func save(_ next: Marks) throws {
        try file.write(next)
        marks = next
    }
}

/// The marks on the screen. No value of `plan` means that the plan is locked.
struct ChecklistState {
    let list: Checklist
    let plan: Household?
    let publicMarks: [String: ChecklistMark]

    private var record: ChecklistRecord? { plan?[checklist: list.id] }
    private var marks: [String: ChecklistMark] { list.isPublic ? publicMarks : record?.marks ?? [:] }
    var canMark: Bool { list.isPublic || plan != nil }
    var own: [OwnChecklistItem] { record?.own ?? [] }
    var checked: Date? { record?.checked }
    var next: Date? { plan?.nextCheck(list.id) }
    func isDue(at date: Date) -> Bool { plan?.isDue(list.id, at: date) == true }

    func mark(_ item: Checklist.Item) -> ChecklistMark? { marks[item.id] }

    /// No value if the app cannot read the marks.
    var remaining: Int? {
        canMark ? list.items.count { marks[$0.id] == nil } + own.count { $0.mark == nil } : nil
    }

    /// The things of the items without a mark that are not in the shopping list or the supplies.
    func missing(_ name: ([String: String]) -> String) -> [StockItem] {
        guard let plan else { return [] }
        func code(_ name: String, _ group: StockGroup) -> String { group.rawValue + "/" + name.trimmed.lowercased() }
        let items = plan.inventory.purchases.map(\.item) + plan.inventory.batches.filter { $0.amount > 0 }.map(\.item)
        var known = Set(items.map { code($0.name, $0.group) })
        // The user can change the language after the first purchase, so a name in each language counts.
        return list.items.filter { marks[$0.id] == nil }.flatMap { $0.buy ?? [] }.compactMap { thing in
            let codes = thing.text.values.map { code($0, thing.group) }
            guard known.isDisjoint(with: codes) else { return nil }
            known.formUnion(codes)
            return StockItem(name: name(thing.text), group: thing.group, unit: .piece)
        }
    }

    var hasMarks: Bool { list.items.contains { marks[$0.id] != nil } || own.contains { $0.mark != nil } }
}
