import Foundation

struct Checklist: Decodable, Identifiable {
    enum Kind: String, Decodable, CaseIterable {
        case now, prepare, pack, regular
    }

    enum Fact: String, Decodable {
        case contact, point
    }

    struct Basis: Decodable, Hashable {
        let guide: String
        let step: Int
    }

    struct Note: Decodable {
        let text: [String: String]
        let basis: [Basis]
    }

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

    var isPublic: Bool { kind == .now }
    var hasUrgentNote: Bool { kind == .now || kind == .prepare }
    var items: [Item] { groups.flatMap(\.items) }
    var guideIDs: [String] {
        (note.basis + items.flatMap(\.basis)).map(\.guide).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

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
    static let threats = ["power-cut", "storm"]
    let lists: [Checklist]

    static let bundled: Self = Bundle.main.url(forResource: "Checklists", withExtension: "json")
        .flatMap { try? JSONDecoder().decode(Self.self, from: Data(contentsOf: $0)) } ?? Self(lists: [])

    @MainActor static func current(_ library: GuideLibrary = .bundled) -> [Checklist] {
        let guides = Set(library.guides.map(\.id))
        return bundled.lists.compactMap { $0.supported(by: guides) }
    }
}

enum ChecklistMark: String, Codable {
    case done, skipped
}

struct OwnChecklistItem: Codable, Equatable, Identifiable {
    static let limit = 200
    var id = UUID()
    var text: String
    var mark: ChecklistMark?

    var valid: Bool { !text.trimmed.isEmpty && text.count <= Self.limit }
}

struct ChecklistRecord: Codable, Equatable, Identifiable {
    static let itemLimit = 100
    let id: String
    var marks: [String: ChecklistMark] = [:]
    var own: [OwnChecklistItem] = []
    var checked: Date?
    var interval: Int?

    var valid: Bool {
        !id.isEmpty && (1 ... 365).contains(interval ?? 1) && marks.count <= 1000 && own.count <= Self.itemLimit && own.allSatisfy(\.valid) && Set(own.map(\.id)).count == own.count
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

    var hasCheckIntervals: Bool { checklists?.contains { $0.interval != nil } == true }

    func nextCheck(_ id: String, in zone: TimeZone = .current) -> Date? {
        let record = self[checklist: id]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return record.checked.flatMap { calendar.date(byAdding: .day, value: record.interval ?? inventory.reviewDays, to: $0) }
            .flatMap { calendar.date(bySettingHour: 9, minute: 0, second: 0, of: $0) }
    }

    func isDue(_ id: String, at date: Date) -> Bool {
        guard let next = nextCheck(id), let checked = self[checklist: id].checked else { return false }
        return next <= date || checked > date
    }

    func dueChecks(_ lists: [Checklist], at date: Date) -> [Checklist] {
        lists.filter { list in
            !list.isPublic && isDue(list.id, at: date)
        }
    }

    subscript(checklist id: String) -> ChecklistRecord {
        get { checklists?.first { $0.id == id } ?? ChecklistRecord(id: id) }
        set {
            var records = checklists ?? []
            if let index = records.firstIndex(where: { $0.id == id }) { records[index] = newValue } else { records.append(newValue) }
            checklists = records
        }
    }
}

@Observable @MainActor
final class ChecklistStore {
    typealias Marks = [String: [String: ChecklistMark]]
    static let shared = ChecklistStore()

    private(set) var marks: Marks = [:]
    private(set) var damaged = false
    private let file: LocalFile<Marks>

    init(folder: URL? = nil) {
        file = folder.map { LocalFile(folder: $0) } ?? LocalFile("Checklists")
        load()
    }

    func load() {
        do {
            marks = try file.read() ?? [:]
            damaged = false
        } catch {
            marks = [:]
            damaged = true
        }
    }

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
    }

    private func save(_ next: Marks) throws {
        try file.write(next)
        marks = next
    }
}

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

    var remaining: Int? {
        canMark ? list.items.count { marks[$0.id] == nil } + own.count { $0.mark == nil } : nil
    }

    func missing(_ name: ([String: String]) -> String) -> [StockItem] {
        guard let plan else { return [] }
        func code(_ name: String, _ group: StockGroup) -> String { group.rawValue + "/" + name.trimmed.lowercased() }
        let items = plan.inventory.purchases.map(\.item) + plan.inventory.batches.filter { $0.amount > 0 }.map(\.item)
        var known = Set(items.map { code($0.name, $0.group) })
        return list.items.filter { marks[$0.id] == nil }.flatMap { $0.buy ?? [] }.compactMap { thing in
            let codes = thing.text.values.map { code($0, thing.group) }
            guard known.isDisjoint(with: codes) else { return nil }
            known.formUnion(codes)
            return StockItem(name: name(thing.text), group: thing.group, unit: .piece)
        }
    }

    var hasMarks: Bool { list.items.contains { marks[$0.id] != nil } || own.contains { $0.mark != nil } }
}
