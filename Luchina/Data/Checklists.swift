import Foundation

/// One bundled checklist. `docs/CHECKLISTS.md` describes each field.
struct Checklist: Decodable, Identifiable {
    enum Kind: String, Decodable, CaseIterable {
        case now, pack, regular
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

    struct Item: Decodable, Identifiable {
        let id: String
        let text: [String: String]
        let basis: [Basis]
        let fact: Fact?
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
    /// The ID of the bundled list.
    let id: String
    var marks: [String: ChecklistMark] = [:]
    var own: [OwnChecklistItem] = []
    var checked: Date?

    var valid: Bool {
        !id.isEmpty && marks.count <= 1000 && own.count <= Self.itemLimit && own.allSatisfy(\.valid) && Set(own.map(\.id)).count == own.count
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

    /// Reading creates no record.
    subscript(checklist id: String) -> ChecklistRecord {
        get { checklists?.first { $0.id == id } ?? ChecklistRecord(id: id) }
        set {
            var records = checklists ?? []
            if let index = records.firstIndex(where: { $0.id == id }) { records[index] = newValue } else { records.append(newValue) }
            checklists = records
        }
    }
}

/// The marks of the lists for an urgent situation. The file has no text of the user.
@Observable @MainActor
final class ChecklistStore {
    typealias Marks = [String: [String: ChecklistMark]]
    static let shared = ChecklistStore()

    private(set) var marks: Marks = [:]
    /// The file exists but is not readable. A mark does not replace it, but a new start does.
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

    func mark(_ item: Checklist.Item) -> ChecklistMark? { marks[item.id] }

    /// No value if the app cannot read the marks.
    var remaining: Int? {
        canMark ? list.items.count { marks[$0.id] == nil } + own.count { $0.mark == nil } : nil
    }

    var hasMarks: Bool { list.items.contains { marks[$0.id] != nil } || own.contains { $0.mark != nil } }
}
