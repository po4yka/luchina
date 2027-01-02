import Foundation

struct MedicalCard: Codable, Equatable {
    enum Field: String, Codable, CaseIterable, Identifiable {
        case name, birth, blood, allergies, conditions, medicines, contact, other
        var id: Self { self }
    }

    static let limit = 1000
    private var values: [Field: String] = [:]

    subscript(field: Field) -> String {
        get { values[field] ?? "" }
        set { values[field] = newValue.isEmpty ? nil : String(newValue.prefix(Self.limit)) }
    }

    var filled: [Field] { Field.allCases.filter { !self[$0].trimmed.isEmpty } }
}

@Observable @MainActor
final class MedicalCardStore {
    static let shared = MedicalCardStore()

    private(set) var card: MedicalCard?
    private(set) var damaged = false
    private let file: LocalFile<MedicalCard>

    init(folder: URL? = nil) {
        let name = "Card.json"
        file = folder.map { LocalFile(folder: $0, file: name) } ?? LocalFile("MedicalCard", file: name)
        load()
    }

    func load() {
        do {
            card = try file.read()
            damaged = false
        } catch {
            card = nil
            damaged = true
        }
    }

    func save(_ card: MedicalCard) throws {
        try file.write(card)
        self.card = card
        damaged = false
    }

    func delete() throws {
        try file.delete()
        card = nil
        damaged = false
    }
}
