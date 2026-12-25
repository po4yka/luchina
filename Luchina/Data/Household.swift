import Foundation

enum Category: String, Codable, CaseIterable, Identifiable {
    case water, food, medicine, cash, power
    var id: Self { self }

    var resource: Resource {
        switch self {
        case .water: .water
        case .food: .food
        case .medicine: .medicine
        case .cash: .cash
        case .power: .power
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .water: app.text("Water")
        case .food: app.text("Food")
        case .medicine: app.text("Medicines")
        case .cash: app.text("Cash")
        case .power: app.text("Power")
        }
    }

    func unit(_ app: AppLocale, existing: Stock?) -> String {
        switch self {
        case .water: app.text("L")
        case .food: app.text("servings")
        case .medicine: app.text("d")
        case .cash:
            if Self.cashCode(app, existing: existing) == "XXX" { app.text("currency units") }
            else { Self.cashCode(app, existing: existing) }
        case .power: app.text("Wh")
        }
    }

    /// Snapshots from the first build used lari and did not store a currency code.
    static func cashCode(_ app: AppLocale, existing: Stock?) -> String {
        existing.map { $0.currency ?? "GEL" } ?? app.currency ?? "XXX"
    }

    var icon: String {
        switch self {
        case .water: "drop.fill"
        case .food: "fork.knife"
        case .medicine: "cross.case.fill"
        case .cash: "banknote.fill"
        case .power: "bolt.fill"
        }
    }
}

struct Stock: Codable, Equatable {
    var amount: Double
    var person: Double
    var pet: Double?
    var expires: ExpirationDay?
    var updated = Date.now
    var currency: String?
    var legacyRateNeedsReview: Bool?

    /// Mirror the tolerance of units() in 0.1 and 0.2 only while reading old plans.
    mutating func normalizeLegacyValues() throws {
        func normalized(_ value: Double) throws -> Double {
            let scaled = value * 1000
            guard (0 ... 1_000_000_000).contains(value), abs(scaled.rounded() - scaled) <= 0.00025 else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return scaled.rounded() / 1000
        }
        amount = try normalized(amount)
        let previous = person
        person = try normalized(person)
        pet = try pet.map(normalized)
        // A pet rate could keep the old total positive when the human rate rounded to zero.
        if previous > 0, person == 0, (pet ?? 0) > 0 { legacyRateNeedsReview = true }
    }

    func valid(for kind: Category) -> Bool {
        guard amount.isStockNumber, person.isStockNumber, pet?.isStockNumber != false else { return false }
        if kind == .medicine { return amount.rounded() == amount }
        if kind == .cash, let currency, currency.wholeMatch(of: /[A-Z]{3}/) == nil { return false }
        if legacyRateNeedsReview == true { return person == 0 && (pet ?? 0) > 0 }
        return person > 0 || StockGroup(rawValue: kind.rawValue) != nil
    }

    func input(_ kind: Category, at date: Date) -> Supply {
        let validDays = expires?.inclusiveDays(from: date)
        return Supply(resource: kind.resource, amount: amount, perPerson: person, perPet: pet ?? 0, lots: [], individual: [], validDays: validDays)
    }
}

struct MeetingPoint: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var latitude: Double?
    var longitude: Double?
    var updated = Date.now
}

enum StatusKind: String, Codable {
    case safe, help, moving

    func title(_ app: AppLocale) -> String {
        switch self {
        case .safe: app.text("I’m OK")
        case .help: app.text("I need help")
        case .moving: app.text("Going to a meeting point")
        }
    }
}

struct CheckIn: Identifiable, Codable, Equatable {
    var id = UUID()
    let kind: StatusKind
    let place: String
    let created: Date

    func text(_ app: AppLocale) -> String {
        [kind.title(app), place, app.timestamp(created)]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

struct Household: Codable, Equatable {
    var city = ""
    var people = 1 {
        didSet { if oldValue != people { requireRateReview() } }
    }
    var pets = 0 {
        didSet { if oldValue != pets { requireRateReview() } }
    }
    var contact = ""
    var internationalPhone: String?
    var window = ""
    var hours = 6
    var fallback = ""
    var points: [MeetingPoint] = []
    var history: [CheckIn] = []
    var stocks: [Category: Stock] = [:]

    /// Only the selected balance contributes to the cash estimate. No exchange rates.
    var otherCash: [String: Stock]?
    private var cabinetData: [Medicine]? = []
    var medicines: [Medicine] {
        get { cabinetData ?? [] }
        set { cabinetData = newValue }
    }

    private var inventoryData: Inventory? = Inventory()
    var inventory: Inventory {
        get { inventoryData ?? Inventory() }
        set { inventoryData = newValue }
    }

    private mutating func requireRateReview() {
        for kind in inventory.individual.keys {
            inventory.individual[kind]?.needsReview = true
        }
    }

    mutating func migrateStock() throws {
        for kind in stocks.keys {
            try stocks[kind]?.normalizeLegacyValues()
        }
        if let balances = otherCash {
            for code in balances.keys {
                try otherCash?[code]?.normalizeLegacyValues()
            }
        }
        inventory = Inventory()
        for kind in Category.allCases {
            guard let group = StockGroup(rawValue: kind.rawValue), var entry = stocks[kind] else { continue }
            let item = StockItem(name: "", group: group, unit: group.units[0])
            inventory.batches.append(Batch(item: item, place: "", expires: entry.expires, amount: entry.amount, date: entry.updated))
            entry.amount = 0
            entry.expires = nil
            stocks[kind] = entry
        }
    }

    var valid: Bool {
        guard (1 ... 99).contains(people), (0 ... 99).contains(pets), (1 ... 168).contains(hours),
              let cabinetData, cabinetData.allSatisfy(\.valid),
              Set(cabinetData.map(\.id)).count == cabinetData.count,
              let inventoryData, inventoryData.valid,
              Set(points.map(\.id)).count == points.count, Set(history.map(\.id)).count == history.count,
              points.allSatisfy({ (-90 ... 90).contains($0.latitude ?? 0) && (-180 ... 180).contains($0.longitude ?? 0) }),
              inventoryData.individual.keys.allSatisfy({ stocks[$0] != nil }) else { return false }
        for (kind, entry) in stocks {
            guard entry.valid(for: kind) else { return false }
            if kind != .medicine, inventoryData.individual[kind] == nil, entry.person == 0, entry.legacyRateNeedsReview != true { return false }
            if StockGroup(rawValue: kind.rawValue) != nil, entry.amount != 0 || entry.expires != nil { return false }
        }
        return (otherCash ?? [:]).allSatisfy { code, value in
            value.valid(for: .cash) && (value.currency ?? "GEL") == code &&
                (stocks[.cash] == nil || (stocks[.cash]?.currency ?? "GEL") != code)
        }
    }

    func cash(in code: String) -> Stock? {
        if let active = stocks[.cash], (active.currency ?? "GEL") == code { return active }
        return otherCash?[code]
    }

    mutating func selectCash(_ entry: Stock) {
        guard let code = entry.currency else { return }
        if let active = stocks[.cash], (active.currency ?? "GEL") != code {
            if otherCash == nil { otherCash = [:] }
            otherCash?[active.currency ?? "GEL"] = active
        }
        otherCash?[code] = nil
        stocks[.cash] = entry
    }

    func hasBatches(_ kind: Category) -> Bool {
        StockGroup(rawValue: kind.rawValue) == nil || inventory.batches.contains { $0.item.group.category == kind }
    }

    func report(at date: Date) -> Readiness {
        let supplies = stocks.compactMap { kind, entry -> Supply? in
            guard entry.legacyRateNeedsReview != true, hasBatches(kind) || entry.amount > 0 else { return nil }
            var input = entry.input(kind, at: date)
            if let rates = inventory.individual[kind] {
                guard rates.needsReview != true, rates.people.count == people, rates.pets.count == pets else { return nil }
                input.individual = rates.people + rates.pets
            } else if pets > 0, entry.pet == nil, kind != .medicine { return nil }
            input.lots = inventory.batches.compactMap { batch in
                guard batch.item.group.category == kind else { return nil }
                return Lot(amount: batch.amount, validDays: batch.expires?.inclusiveDays(from: date))
            }
            return input
        }
        return readiness(supplies: supplies, people: UInt32(people), pets: UInt32(pets), targetDays: UInt32(inventory.target))
    }
}

/// The envelope is inside the authenticated payload. A read never rewrites a plan.
struct PlanSnapshot: Codable {
    let version: Int
    let plan: Household

    init(plan: Household) {
        version = 4
        self.plan = plan
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        var decoded: Household
        if fields.contains(.version) || fields.contains(.plan) {
            version = try fields.decode(Int.self, forKey: .version)
            guard (2 ... 4).contains(version) else { throw CocoaError(.fileReadUnsupportedScheme) }
            decoded = try fields.decode(Household.self, forKey: .plan)
        } else {
            version = 1
            decoded = try Household(from: decoder)
        }
        if version < 3 { try decoded.migrateStock() }
        if version < 4 {
            guard decoded.medicines.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            decoded.medicines = []
        }
        plan = decoded
        guard plan.valid else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
}
