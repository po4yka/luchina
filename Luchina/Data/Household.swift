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
    enum Kind: String, Codable, CaseIterable { case primary, alternate, outOfTown }

    var id = UUID()
    var name: String
    /// Plans from earlier versions have no kind until the user selects one.
    var kind: Kind?
    var latitude: Double?
    var longitude: Double?
    var updated = Date.now
}

struct Household: Codable, Equatable {
    var city = ""
    var members: [Member] {
        didSet { requireRateReview(from: Set(oldValue.filter(\.sharesSupplies).map(\.id)), to: Set(members.filter(\.sharesSupplies).map(\.id))) }
    }
    var pets: [Pet] = [] {
        didSet { requireRateReview(from: Set(oldValue.map(\.id)), to: Set(pets.map(\.id))) }
    }
    var groups: [FamilyGroup] = []
    var contacts: [TrustedContact] = []
    var windows: [ContactWindow] = []
    /// Free text from earlier versions. The user converts it to a contact window.
    var windowNote = ""
    var rules: [MissedRule] = []
    /// After this time a report no longer describes the current state.
    var freshHours = 6
    var points: [MeetingPoint] = []
    var history: [CheckIn] = []
    var stocks: [Category: Stock] = [:]

    /// Only the selected balance contributes to the cash estimate. No exchange rates.
    var otherCash: [String: Stock]?
    var medicines: [Medicine] = []
    var inventory = Inventory()
    var outagePlan: StoredPowerPlan?
    var privateBook: CommunicationBook?

    var devices: [Device]
    var thisDevice: UUID
    /// When a backup replaced the plan on this iPhone. Later reports can be missing.
    var restoredDate: Date?
    var revision = PlanRevision()
    var confirmations: [PlanConfirmation] = []
    /// Keys, trusted iPhones and messages. No value before the first use.
    var exchange: Exchange?
    /// Scans and PDF files. No value before the first use.
    var documents: [FamilyDocument]?
    /// Rooms and valuable things for an insurer. No value before the first use.
    var belongings: BelongingsRecord?
    /// No value before the first use.
    var recovery: FamilyRecovery?
    /// Rooms from a scan or a drawing. No value before the first use.
    var rooms: [ScannedRoom]?
    /// Rooms of the earthquake check without a scan. No value before the first use.
    var quakeRooms: [QuakeRoom]?
    /// The places of the rooms, the ways out and the marks. No value before the first use.
    var home: HomePlan?
    /// Marks and own items. No value before the first use.
    var checklists: [ChecklistRecord]?

    init() {
        let member = Member()
        let device = Device(owner: member.id)
        members = [member]
        devices = [device]
        thisDevice = device.id
    }

    private mutating func requireRateReview(from old: Set<UUID>, to new: Set<UUID>) {
        guard old != new else { return }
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
        guard (1 ... 99).contains(people), pets.count <= 99, familyValid,
              medicines.allSatisfy(\.valid), Set(medicines.map(\.id)).count == medicines.count,
              privateBook?.valid != false, outagePlan?.valid != false, inventory.valid, documentsValid, belongings?.valid != false,
              recoveryValid, roomsValid, homeValid, quakeValid, checklistsValid, exchange?.relay?.valid != false,
              Set(points.map(\.id)).count == points.count, Set(history.map(\.id)).count == history.count,
              points.allSatisfy({ (-90 ... 90).contains($0.latitude ?? 0) && (-180 ... 180).contains($0.longitude ?? 0) }),
              inventory.individual.keys.allSatisfy({ stocks[$0] != nil }) else { return false }
        for (kind, entry) in stocks {
            guard entry.valid(for: kind) else { return false }
            if kind != .medicine, inventory.individual[kind] == nil, entry.person == 0, entry.legacyRateNeedsReview != true { return false }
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
                guard rates.needsReview != true, Set(rates.rates.map(\.id)) == consumers else { return nil }
                input.individual = rates.rates.map(\.value)
            } else if !pets.isEmpty, entry.pet == nil, kind != .medicine { return nil }
            input.lots = inventory.batches.compactMap { batch in
                guard batch.item.group.category == kind else { return nil }
                return Lot(amount: batch.amount, validDays: batch.expires?.inclusiveDays(from: date))
            }
            return input
        }
        return readiness(supplies: supplies, people: UInt32(people), pets: UInt32(pets.count), targetDays: UInt32(inventory.target))
    }
}

/// The envelope is inside the authenticated payload. A read never rewrites a plan.
struct PlanSnapshot: Codable {
    static let current = 12
    let version: Int
    let plan: Household
    /// Only a backup or a family copy has it.
    let created: Date?

    init(plan: Household, created: Date? = nil) {
        // Keep a plan without the newer data readable by an older app.
        version = plan.hasOwnLists ? Self.current : plan.hasCheckIntervals ? 11 : plan.checklists != nil ? 10 : plan.privateBook != nil ? 9 : 8
        self.created = created
        self.plan = plan
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        if fields.contains(.version) || fields.contains(.plan) {
            version = try fields.decode(Int.self, forKey: .version)
            created = try fields.decodeIfPresent(Date.self, forKey: .created)
            switch version {
            case 5 ... Self.current:
                plan = try fields.decode(Household.self, forKey: .plan)
                guard version > 5 || (plan.documents == nil && plan.recovery == nil), version > 6 || plan.exchange?.relay == nil,
                      version > 7 || (plan.rooms == nil && plan.home == nil && plan.quakeRooms == nil && plan.belongings == nil),
                      version != 9 || plan.privateBook != nil, version > 8 || plan.privateBook == nil,
                      (version > 9) == (plan.checklists != nil), (version == 12) == plan.hasOwnLists, version == 12 || (version == 11) == plan.hasCheckIntervals else { throw CocoaError(.fileReadCorruptFile) }
            case 2 ... 4: plan = try fields.decode(LegacyHousehold.self, forKey: .plan).upgraded(from: version)
            default: throw CocoaError(.fileReadUnsupportedScheme)
            }
        } else {
            version = 1
            created = nil
            plan = try LegacyHousehold(from: decoder).upgraded(from: 1)
        }
        guard plan.valid else { throw CocoaError(.fileReadCorruptFile) }
    }
}
