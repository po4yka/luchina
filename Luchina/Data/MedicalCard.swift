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
    private let folder: URL
    private var file: URL { folder.appending(path: "Card.json", directoryHint: .notDirectory) }

    init(folder: URL? = nil) {
        #if DEBUG && targetEnvironment(simulator)
        if folder == nil, Vault.usesTestStore {
            // Each interface test starts without a card and does not change the card of this simulator.
            self.folder = URL.cachesDirectory.appending(path: "TestMedicalCard", directoryHint: .isDirectory)
            try? FileManager.default.removeItem(at: self.folder)
            return
        }
        #endif
        self.folder = folder ?? URL.applicationSupportDirectory.appending(path: "MedicalCard", directoryHint: .isDirectory)
        load()
    }

    func load() {
        do {
            card = try JSONDecoder().decode(MedicalCard.self, from: Data(contentsOf: file))
            damaged = false
        } catch {
            card = nil
            // Text that is still on this iPhone must not look like a card that is off.
            damaged = FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
        }
    }

    /// Turns the card on or changes it.
    func save(_ card: MedicalCard) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        // An atomic write replaces the file and its flags, so the folder has the flag.
        var place = folder
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try place.setResourceValues(flags)
        try JSONEncoder().encode(card).write(to: file, options: [.atomic, .completeFileProtection])
        self.card = card
        damaged = false
    }

    /// Turns the card off and deletes all its data.
    func delete() throws {
        if FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) { try FileManager.default.removeItem(at: folder) }
        card = nil
        damaged = false
    }
}
