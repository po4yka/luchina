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

    func input(_ kind: Category, at date: Date) -> Supply {
        let validDays = expires?.inclusiveDays(from: date)
        return Supply(resource: kind.resource, amount: amount, perPerson: person, perPet: pet ?? 0, validDays: validDays)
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
    var people = 1
    var pets = 0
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

    func report(at date: Date) -> Readiness {
        let applicable = stocks.filter { pets == 0 || $0.value.pet != nil || $0.key == .medicine }
        return readiness(supplies: applicable.map { $0.value.input($0.key, at: date) },
                         people: UInt32(people), pets: UInt32(pets))
    }
}

/// The envelope is inside the authenticated payload. A read never rewrites a plan.
struct PlanSnapshot: Codable {
    let version: Int
    let plan: Household

    init(plan: Household) {
        version = 2
        self.plan = plan
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        if fields.contains(.version) || fields.contains(.plan) {
            version = try fields.decode(Int.self, forKey: .version)
            guard version == 2 else { throw CocoaError(.fileReadUnsupportedScheme) }
            plan = try fields.decode(Household.self, forKey: .plan)
        } else {
            version = 1
            plan = try Household(from: decoder)
        }
        guard (1 ... 99).contains(plan.people), (0 ... 99).contains(plan.pets) else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
}
