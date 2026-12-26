import Foundation

/// The text that a stranger can read without authentication. It has no connection to the encrypted plan.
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

    /// The fields with text.
    var filled: [Field] { Field.allCases.filter { !self[$0].trimmed.isEmpty } }
}

/// The card is on only while its file exists.
@Observable @MainActor
final class MedicalCardStore {
    static let shared = MedicalCardStore()

    private(set) var card: MedicalCard?
    /// The file exists but is not readable. The user can delete it.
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
            // Text that is still on this iPhone must not look like a card that is off.
            card = nil
            damaged = true
        }
    }

    /// Turns the card on or changes it.
    func save(_ card: MedicalCard) throws {
        try file.write(card)
        self.card = card
        damaged = false
    }

    /// Turns the card off and deletes all its data.
    func delete() throws {
        try file.delete()
        card = nil
        damaged = false
    }
}
