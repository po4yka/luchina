import Foundation

struct Medicine: Codable, Hashable, Identifiable {
    var id = UUID()
    var name = ""
    var genericName = "" {
        didSet { if genericName != oldValue { genericConfirmed = false } }
    }
    var genericConfirmed = false
    var manufacturer = ""
    var package = ""
    var code = ""
    var owner = ""
    /// A confirmed link to a member or a pet. The label stays readable without it.
    var ownerID: UUID?
    var instructions = ""
    var schedule = ""
    var place = ""
    var storage = ""
    var expires: ExpirationDay?
    var quantity: Double?
    var unit = ""
    var threshold: Double?
    var photos: [LabelPhoto] = []

    var valid: Bool {
        !name.trimmed.isEmpty && (genericName.trimmed.isEmpty || genericConfirmed) &&
            quantity?.isStockNumber != false && threshold?.isStockNumber != false &&
            Set(photos.map(\.id)).count == photos.count && photos.allSatisfy(\.valid)
    }

    var needsRefill: Bool {
        guard let quantity else { return false }
        return quantity <= (threshold ?? 0)
    }

    var hasStock: Bool { quantity != 0 }

    func warnings(at date: Date, app: AppLocale) -> [String] {
        var results: [String] = []
        if needsRefill { results.append(app.text("Replenish stock")) }
        if hasStock, let days = expires?.inclusiveDays(from: date), days <= ExpirationDay.warningDays {
            results.append(days == 0 ? app.text("Expired") : app.text("Expires soon"))
        }
        return results
    }

    func matches(_ query: String) -> Bool {
        query.isEmpty || [name, genericName, code, owner, manufacturer, package, place].contains {
            $0.localizedStandardContains(query)
        }
    }
}

struct LabelPhoto: Identifiable, Codable, Hashable {
    let id: UUID
    let jpeg: Data
    static let limit = 900 * 1024

    init(jpeg: Data) throws {
        guard LabelRecognition.validImage(jpeg) else { throw VaultError.corrupted }
        id = UUID()
        self.jpeg = jpeg
    }

    private enum CodingKeys: CodingKey { case id, jpeg }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        id = try fields.decode(UUID.self, forKey: .id)
        jpeg = try fields.decode(Data.self, forKey: .jpeg)
        guard LabelRecognition.validImage(jpeg, isStored: true) else { throw VaultError.corrupted }
    }

    var valid: Bool { !jpeg.isEmpty && jpeg.count <= Self.limit }
}

enum LabelField: CaseIterable, Identifiable {
    case name, genericName, manufacturer, package, code, instructions, storage
    var id: Self { self }

    var path: WritableKeyPath<Medicine, String> {
        switch self {
        case .name: \.name
        case .genericName: \.genericName
        case .manufacturer: \.manufacturer
        case .package: \.package
        case .code: \.code
        case .instructions: \.instructions
        case .storage: \.storage
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .name: app.text("Trade name")
        case .genericName: app.text("Generic name")
        case .manufacturer: app.text("Manufacturer")
        case .package: app.text("Package")
        case .code: app.text("Package code")
        case .instructions: app.text("Label instructions")
        case .storage: app.text("Storage conditions")
        }
    }
}

struct LabelCandidate: Hashable, Identifiable {
    let value: String
    let isCode: Bool
    var id: Self { self }
    var fields: [LabelField] { isCode ? [.code] : LabelField.allCases }

    func confirm(_ field: LabelField, in draft: inout Medicine) {
        guard fields.contains(field), !value.trimmed.isEmpty else { return }
        if field == .genericName { draft.genericConfirmed = false }
        if field == .instructions || field == .storage {
            let current = draft[keyPath: field.path]
            draft[keyPath: field.path] = current.isEmpty ? value : current + "\n" + value
        } else {
            draft[keyPath: field.path] = value
        }
    }
}
